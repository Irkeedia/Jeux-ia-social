import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/agent_archetype.dart';
import '../models/binome.dart';
import '../models/game_models.dart';
import '../services/agent_brain.dart';
import '../services/binome_brain.dart';
import '../services/investigation_patterns.dart';
import '../services/world_generator.dart';

class GameController extends ChangeNotifier {
  GamePhase phase = GamePhase.boot;
  bool showStartPopup = true;
  bool loading = false;

  PlayerProfile player = PlayerProfile();
  BinomeId? selectedBinome;
  InvestigationPatterns? patterns;

  GameWorld? world;
  List<SocialProfile> profiles = [];
  List<SocialProfile> explorePool = [];
  List<SocialPost> posts = [];
  List<StoryBubble> stories = [];

  List<ChatLine> binomeChat = [];
  List<ChatLine> agentChat = [];

  TurnPhase turnPhase = TurnPhase.setup;
  int playerActionsLeft = 0;
  int playerActionsTotal = 0;
  int bankedActions = 0;
  bool triplePlayThisTurn = false;
  bool agentThinking = false;
  AgentMood agentMood = AgentMood.calm;
  String agentReasoning = '';
  bool reasoningHidden = false;

  int cycleCount = 0;
  bool phoneHacked = false;
  bool skipFirstPlayerTurn = false;
  bool celineBetrayed = false;
  String? statusBanner;

  final PlayerJokerState playerJokers = PlayerJokerState();
  final AgentJokerState agentJokers = AgentJokerState();
  final AgentSpecialState agentSpecials = AgentSpecialState();
  String? shieldedProfileId;
  PlayerJokerType? jokerSelectMode;
  String? openStoryProfileId;
  bool skipNextPlayerTurn = false;
  bool pendingBloodDouble = false;

  int score = 0;
  int timeLeft = gameDurationSeconds;
  int elapsed = 0;
  bool timerRunning = false;
  Timer? _timer;

  final PlayerBehavior behavior = PlayerBehavior();
  SocialTab currentTab = SocialTab.feed;

  bool? gameWon;
  String? resultMessage;

  Difficulty difficulty = Difficulty.normal;

  BinomeDefinition? get binome =>
      selectedBinome != null ? BinomeDefinition.of(selectedBinome!) : null;

  List<SocialProfile> get activeProfiles =>
      profiles.where((p) => p.inCurrentGame && !p.eliminated).toList();

  bool get _playerHasUnusedJokers =>
      !playerJokers.triplePlay || !playerJokers.shieldProfile || !playerJokers.passTurn;

  AgentArchetypeDef? get agentDef =>
      world != null ? AgentArchetypeDef.of(world!.agentArchetype) : null;

  StoryBubble? storyFor(String profileId) {
    final i = stories.indexWhere((s) => s.profileId == profileId);
    return i >= 0 ? stories[i] : null;
  }

  void setPlayerFirstName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    player = player.copyWith(firstName: trimmed);
    notifyListeners();
  }

  Future<void> startGame({
    required BinomeId binomeId,
    required String firstName,
    HackChoice? hackChoice,
  }) async {
    loading = true;
    showStartPopup = false;
    setPlayerFirstName(firstName);
    selectedBinome = binomeId;
    final def = BinomeDefinition.of(binomeId);

    if (def.canBeHacked && hackChoice != null) {
      phoneHacked = hackChoice == HackChoice.allow;
      skipFirstPlayerTurn = hackChoice == HackChoice.block;
    } else {
      phoneHacked = false;
      skipFirstPlayerTurn = false;
    }

    celineBetrayed = false;
    cycleCount = 0;
    statusBanner = null;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 400));

    world = WorldGenerator.generate(difficulty: difficulty);
    profiles = world!.activeProfiles.map((p) => p.copyWith()).toList();
    explorePool = world!.allProfiles.map((p) => p.copyWith()).toList();
    posts = List.from(world!.posts);
    stories = world!.stories
        .map(
          (s) => StoryBubble(
            profileId: s.profileId,
            username: s.username,
            ringEmoji: s.ringEmoji,
            slides: List.from(s.slides),
            themeId: s.themeId,
            themeLabel: s.themeLabel,
            themeEmoji: s.themeEmoji,
          ),
        )
        .toList();

    final agentName = AgentArchetypeDef.of(world!.agentArchetype).name;

    patterns = InvestigationPatterns.fromProfiles(profiles, world!.agentProfileId);

    score = 0;
    timeLeft = gameDurationSeconds;
    elapsed = 0;
    gameWon = null;
    resultMessage = null;
    behavior.clicksUsed = 0;
    behavior.profileViews = 0;
    behavior.wrongAccusations = 0;
    behavior.storiesViewed = 0;
    behavior.viewedProfileIds.clear();
    behavior.viewedStoryProfileIds.clear();
    playerJokers.triplePlay = false;
    playerJokers.shieldProfile = false;
    playerJokers.passTurn = false;
    agentJokers.hideReasoning = false;
    agentJokers.silent = false;
    agentJokers.timeDrain = false;
    agentSpecials.phantomLock = false;
    agentSpecials.bloodDouble = false;
    agentSpecials.spectreSteal = false;
    agentSpecials.dragoTime = false;
    shieldedProfileId = null;
    openStoryProfileId = null;
    skipNextPlayerTurn = false;
    pendingBloodDouble = false;
    bankedActions = 0;
    triplePlayThisTurn = false;

    binomeChat = [
      ChatLine(
        id: 'b0',
        contact: ChatContact.binome,
        text: BinomeBrain.openingBrief(player.firstName, def, agentName),
        tone: MessageTone.neutral,
      ),
    ];
    agentChat = [
      ChatLine(
        id: 'a0',
        contact: ChatContact.agent,
        text: phoneHacked
            ? 'Canal de Jacques compromis. Amuse-toi avec ses « indices ».'
            : 'Partie lancée — ton adversaire sera révélé…',
        tone: MessageTone.taunt,
      ),
    ];

    phase = GamePhase.playing;
    loading = false;
    timerRunning = true;
    _startTimer();
    notifyListeners();

    await _runAgentTurn(isInitial: true, handOffToPlayer: !skipFirstPlayerTurn);

    if (phoneHacked && def.canBeHacked) {
      _injectJacquesHack();
    }

    if (skipFirstPlayerTurn && def.canBeHacked) {
      statusBanner = 'Intrusion bloquée — Phantom profite du tour…';
      notifyListeners();
      await _runAgentTurn(isBonusTurn: true, lastAction: 'Blocage piratage');
      statusBanner = null;
      notifyListeners();
    }
  }

  void _injectJacquesHack() {
    if (world == null || patterns == null || selectedBinome == null) return;
    final fake = BinomeBrain.generateHint(
      binome: BinomeId.jacques,
      patterns: patterns!,
      profiles: profiles,
      cycleCount: 0,
      celineBetrayed: false,
      phoneHacked: true,
    );
    if (fake == null) return;
    binomeChat = [
      ...binomeChat,
      ChatLine(
        id: 'b_hack_${DateTime.now().millisecondsSinceEpoch}',
        contact: ChatContact.binome,
        text: fake.text,
        tone: MessageTone.influence,
        corrupted: true,
      ),
    ];
    agentChat = [
      ...agentChat,
      ChatLine(
        id: 'a_hack_${DateTime.now().millisecondsSinceEpoch}',
        contact: ChatContact.agent,
        text: 'Ce message de Jacques ? C\'est moi 😈',
        tone: MessageTone.provoke,
      ),
    ];
    notifyListeners();
  }

  void _maybeBinomeHint() {
    if (selectedBinome == null || patterns == null || world == null) return;

    if (selectedBinome == BinomeId.celine && !celineBetrayed && BinomeBrain.rollCelineBetrayal(cycleCount)) {
      celineBetrayed = true;
      statusBanner = 'Céline vient de basculer…';
    }

    if (!BinomeBrain.shouldRespondThisCycle(selectedBinome!, cycleCount)) return;

    final hint = BinomeBrain.generateHint(
      binome: selectedBinome!,
      patterns: patterns!,
      profiles: profiles,
      cycleCount: cycleCount,
      celineBetrayed: celineBetrayed,
      phoneHacked: phoneHacked && (binome?.canBeHacked ?? false),
    );
    if (hint == null) return;

    binomeChat = [
      ...binomeChat.take(16),
      ChatLine(
        id: 'b_${DateTime.now().millisecondsSinceEpoch}',
        contact: ChatContact.binome,
        text: hint.text,
        tone: hint.isBetrayal ? MessageTone.provoke : MessageTone.neutral,
        corrupted: hint.isWrong || hint.isBetrayal,
        isBetrayal: hint.isBetrayal,
      ),
    ];
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  void tick() {
    if (!timerRunning) return;
    elapsed++;
    timeLeft--;
    if (timeLeft <= 0) {
      final name = agentDef?.name ?? 'L\'agent';
      _endGame(won: false, message: 'Temps écoulé. $name s\'échappe.');
    }
    notifyListeners();
  }

  Future<void> _runAgentTurn({
    bool isInitial = false,
    bool isBonusTurn = false,
    String lastAction = '—',
    bool handOffToPlayer = true,
  }) async {
    if (world == null) return;

    turnPhase = TurnPhase.agent;
    agentThinking = true;
    notifyListeners();

    await Future<void>.delayed(Duration(milliseconds: isInitial ? 800 : isBonusTurn ? 900 : 600));

    if (!isInitial) cycleCount++;

    agentMood = computeMood(
      behavior,
      timeLeft,
      behavior.viewedProfileIds.contains(world!.agentProfileId),
    );

    final result = AgentBrain.compute(
      world: world!,
      profiles: profiles,
      posts: posts,
      behavior: behavior,
      mood: agentMood,
      timeLeft: timeLeft,
      cycleCount: cycleCount,
      isInitial: isInitial,
      isBonusTurn: isBonusTurn,
      jokersUsed: agentJokers,
      specialsUsed: agentSpecials,
      lastAction: lastAction,
      shieldedProfileId: shieldedProfileId,
      playerFirstName: player.firstName,
      playerHasUnusedJokers: _playerHasUnusedJokers,
    );

    profiles = result.profiles;
    posts = result.posts;
    agentReasoning = result.reasoning;
    reasoningHidden = result.reasoningHidden;

    if (result.agentJoker == AgentJokerType.timeDrain && !agentJokers.timeDrain) {
      agentJokers.timeDrain = true;
      timeLeft = (timeLeft - 10).clamp(0, gameDurationSeconds);
    } else if (result.agentJoker == AgentJokerType.hideReasoning) {
      agentJokers.hideReasoning = true;
    } else if (result.agentJoker == AgentJokerType.silent) {
      agentJokers.silent = true;
    }

    if (result.specialAbility != null) {
      _applySpecialAbility(result.specialAbility!);
    }

    agentChat = [
      ...agentChat.take(14),
      ChatLine(
        id: 'a_${DateTime.now().millisecondsSinceEpoch}',
        contact: ChatContact.agent,
        text: result.agentChatText,
        tone: result.tone,
        hidden: result.reasoningHidden,
      ),
    ];

    _maybeBinomeHint();
    if (statusBanner == 'Céline vient de basculer…') {
      statusBanner = null;
    }

    shieldedProfileId = null;
    agentThinking = false;

    if (pendingBloodDouble) {
      pendingBloodDouble = false;
      notifyListeners();
      await _runAgentTurn(isBonusTurn: true, lastAction: 'Double tour Blood');
      return;
    }

    if (skipNextPlayerTurn) {
      skipNextPlayerTurn = false;
      turnPhase = TurnPhase.agent;
      playerActionsLeft = 0;
      playerActionsTotal = 0;
      statusBanner = '${agentDef?.emoji ?? '🎭'} Tour bloqué — l\'agent reprend la main';
      notifyListeners();
      await Future<void>.delayed(const Duration(milliseconds: 700));
      statusBanner = null;
      await _runAgentTurn(lastAction: 'Blocage Phantom');
      return;
    }

    if (handOffToPlayer) {
      turnPhase = TurnPhase.player;
      final base = triplePlayThisTurn ? 3 : playerActionsPerTurn;
      playerActionsLeft = base + bankedActions;
      playerActionsTotal = playerActionsLeft;
      bankedActions = 0;
      triplePlayThisTurn = false;
    } else {
      turnPhase = TurnPhase.agent;
      playerActionsLeft = 0;
      playerActionsTotal = 0;
    }
    notifyListeners();

    if (timeLeft <= 0) tick();
  }

  void navigateTabFree(SocialTab tab) {
    currentTab = tab;
    notifyListeners();
  }

  bool get canClick =>
      phase == GamePhase.playing &&
      turnPhase == TurnPhase.player &&
      playerActionsLeft > 0 &&
      !agentThinking;

  void spendClick(String label) {
    if (!canClick) return;
    behavior.clicksUsed++;
    playerActionsLeft--;
    notifyListeners();
    if (playerActionsLeft <= 0) {
      _runAgentTurn(lastAction: label);
    }
  }

  void tapTab(SocialTab tab) {
    if (currentTab == tab) return;
    currentTab = tab;
    spendClick('Onglet ${tab.name}');
  }

  void tapPost(String postId) => spendClick('Post');

  void _applySpecialAbility(AgentSpecialAbility ability) {
    switch (ability.kind) {
      case AgentSpecialKind.phantomLock:
        agentSpecials.phantomLock = true;
        skipNextPlayerTurn = true;
      case AgentSpecialKind.bloodDouble:
        agentSpecials.bloodDouble = true;
        pendingBloodDouble = true;
      case AgentSpecialKind.spectreSteal:
        agentSpecials.spectreSteal = true;
        _stealRandomJoker();
      case AgentSpecialKind.dragoTime:
        agentSpecials.dragoTime = true;
        timeLeft = (timeLeft - 15).clamp(0, gameDurationSeconds);
    }
  }

  void _stealRandomJoker() {
    final available = <PlayerJokerType>[];
    if (!playerJokers.triplePlay) available.add(PlayerJokerType.triplePlay);
    if (!playerJokers.shieldProfile) available.add(PlayerJokerType.shieldProfile);
    if (!playerJokers.passTurn) available.add(PlayerJokerType.passTurn);
    if (available.isEmpty) return;

    available.shuffle();
    final stolen = available.first;
    switch (stolen) {
      case PlayerJokerType.triplePlay:
        playerJokers.triplePlay = true;
      case PlayerJokerType.shieldProfile:
        playerJokers.shieldProfile = true;
      case PlayerJokerType.passTurn:
        playerJokers.passTurn = true;
    }

    final label = switch (stolen) {
      PlayerJokerType.triplePlay => 'Triple Play',
      PlayerJokerType.shieldProfile => 'Bouclier',
      PlayerJokerType.passTurn => 'Passer tour',
    };
    binomeChat = [
      ...binomeChat.take(16),
      ChatLine(
        id: 'steal_${DateTime.now().millisecondsSinceEpoch}',
        contact: ChatContact.binome,
        text: 'Spectre a volé ton joker « $label ».',
        tone: MessageTone.provoke,
        corrupted: true,
      ),
    ];
  }

  void openStory(String profileId) {
    if (phase != GamePhase.playing) return;
    final i = stories.indexWhere((s) => s.profileId == profileId);
    if (i < 0) return;

    if (!stories[i].viewed) {
      stories[i].viewed = true;
      behavior.storiesViewed++;
    }
    if (!behavior.viewedStoryProfileIds.contains(profileId)) {
      behavior.viewedStoryProfileIds.add(profileId);
    }
    openStoryProfileId = profileId;
    notifyListeners();
  }

  void closeStoryViewer() {
    openStoryProfileId = null;
    notifyListeners();
  }

  void tapStory(String profileId) => openStory(profileId);

  void tapProfile(String profileId, {bool fromExplore = false}) {
    final list = fromExplore ? explorePool : profiles;
    final i = list.indexWhere((p) => p.id == profileId);
    if (i < 0) return;

    if (list[i].inCurrentGame && !list[i].investigated) {
      final pi = profiles.indexWhere((p) => p.id == profileId);
      if (pi >= 0) {
        profiles[pi] = profiles[pi].copyWith(investigated: true);
        behavior.profileViews++;
        behavior.viewedProfileIds.add(profileId);
      }
    }
    spendClick('Profil ${list[i].displayName}');
  }

  void tapLike() => spendClick('Like');
  void tapSearch() => spendClick('Recherche');
  void tapNotification() => spendClick('Notification');
  void tapRandomUi(String label) => spendClick(label);

  void eliminateProfile(String profileId) {
    if (!canClick) return;
    final i = profiles.indexWhere((p) => p.id == profileId);
    if (i < 0 || profiles[i].eliminated) return;
    profiles[i] = profiles[i].copyWith(eliminated: true);
    spendClick('Éliminer');
  }

  void accuseProfile(String profileId) {
    if (world == null || agentThinking || phase != GamePhase.playing) return;

    if (profileId == world!.agentProfileId) {
      score += 100;
      if (elapsed < 30) {
        score += 50;
      } else if (elapsed < 60) {
        score += 25;
      }
      score -= behavior.wrongAccusations * 20;
      if (behavior.profileViews >= 3) score += 30;
      final name = profiles.firstWhere((p) => p.id == profileId).displayName;
      final agentName = agentDef?.name ?? 'L\'agent';
      player = player.copyWith(totalScore: player.totalScore + score);
      _endGame(won: true, message: '$agentName démasqué ! C\'était $name.');
      return;
    }

    behavior.wrongAccusations++;
    score -= 25;
    final i = profiles.indexWhere((p) => p.id == profileId);
    if (i >= 0) profiles[i] = profiles[i].copyWith(eliminated: true);

    if (behavior.wrongAccusations >= maxWrongAccusations) {
      final agentName = agentDef?.name ?? 'L\'agent';
      _endGame(won: false, message: 'Trop d\'erreurs. $agentName gagne.');
      return;
    }

    turnPhase = TurnPhase.agent;
    playerActionsLeft = 0;
    notifyListeners();
    _runAgentTurn(lastAction: 'Fausse accusation');
  }

  void usePlayerJoker(PlayerJokerType type) {
    if (phase != GamePhase.playing) return;

    switch (type) {
      case PlayerJokerType.triplePlay:
        if (playerJokers.triplePlay || turnPhase != TurnPhase.player) return;
        playerJokers.triplePlay = true;
        triplePlayThisTurn = true;
        playerActionsLeft += 1;
        playerActionsTotal += 1;
        binomeChat.add(ChatLine(
          id: 'j_${DateTime.now().millisecondsSinceEpoch}',
          contact: ChatContact.binome,
          text: 'Joker Triple — +1 action ce tour.',
          tone: MessageTone.neutral,
        ));
      case PlayerJokerType.shieldProfile:
        if (playerJokers.shieldProfile) return;
        jokerSelectMode = PlayerJokerType.shieldProfile;
      case PlayerJokerType.passTurn:
        if (playerJokers.passTurn || turnPhase != TurnPhase.player) return;
        playerJokers.passTurn = true;
        bankedActions += playerActionsPerTurn;
        playerActionsLeft = 0;
        binomeChat.add(ChatLine(
          id: 'j_${DateTime.now().millisecondsSinceEpoch}',
          contact: ChatContact.binome,
          text: 'Tour passé — +2 actions au prochain cycle.',
          tone: MessageTone.neutral,
        ));
        notifyListeners();
        _runAgentTurn(lastAction: 'Passer tour');
        return;
    }
    notifyListeners();
  }

  void confirmShield(String profileId) {
    if (jokerSelectMode != PlayerJokerType.shieldProfile || playerJokers.shieldProfile) {
      return;
    }
    playerJokers.shieldProfile = true;
    shieldedProfileId = profileId;
    jokerSelectMode = null;
    binomeChat.add(ChatLine(
      id: 'sh_${DateTime.now().millisecondsSinceEpoch}',
      contact: ChatContact.binome,
      text: 'Bouclier posé sur ce profil pour le prochain tour Phantom.',
      tone: MessageTone.neutral,
    ));
    notifyListeners();
  }

  void cancelJokerSelect() {
    jokerSelectMode = null;
    notifyListeners();
  }

  void _endGame({required bool won, required String message}) {
    timerRunning = false;
    _timer?.cancel();
    gameWon = won;
    resultMessage = message;
    phase = GamePhase.ended;
    if (!won) {
      player = player.copyWith(totalScore: player.totalScore + score.clamp(0, 9999));
    }
    notifyListeners();
  }

  void restart() {
    _timer?.cancel();
    loading = false;
    agentThinking = false;
    timerRunning = false;
    phase = GamePhase.boot;
    showStartPopup = true;
    selectedBinome = null;
    patterns = null;
    phoneHacked = false;
    skipFirstPlayerTurn = false;
    celineBetrayed = false;
    cycleCount = 0;
    statusBanner = null;
    turnPhase = TurnPhase.setup;
    jokerSelectMode = null;
    openStoryProfileId = null;
    skipNextPlayerTurn = false;
    pendingBloodDouble = false;
    agentSpecials.phantomLock = false;
    agentSpecials.bloodDouble = false;
    agentSpecials.spectreSteal = false;
    agentSpecials.dragoTime = false;
    currentTab = SocialTab.feed;
    playerActionsLeft = 0;
    world = null;
    profiles = [];
    explorePool = [];
    posts = [];
    stories = [];
    binomeChat = [];
    agentChat = [];
    gameWon = null;
    resultMessage = null;
    playerJokers.triplePlay = false;
    playerJokers.shieldProfile = false;
    playerJokers.passTurn = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
