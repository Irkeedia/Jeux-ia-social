import 'dart:math';

import '../models/agent_archetype.dart';
import '../models/game_models.dart';

final _rng = Random();

class AgentBrain {
  static AgentTurnResult compute({
    required GameWorld world,
    required List<SocialProfile> profiles,
    required List<SocialPost> posts,
    required PlayerBehavior behavior,
    required AgentMood mood,
    required int timeLeft,
    required int cycleCount,
    required bool isInitial,
    required bool isBonusTurn,
    required AgentJokerState jokersUsed,
    required AgentSpecialState specialsUsed,
    required String lastAction,
    String? shieldedProfileId,
    required String playerFirstName,
    required bool playerHasUnusedJokers,
  }) {
    final nextProfiles = profiles.map((p) => p.copyWith()).toList();
    final nextPosts = posts
        .map(
          (p) => SocialPost(
            id: p.id,
            authorId: p.authorId,
            authorName: p.authorName,
            authorEmoji: p.authorEmoji,
            content: p.content,
            likes: p.likes,
            minutesAgo: p.minutesAgo,
            isNew: p.isNew,
          ),
        )
        .toList();

    final agentDef = AgentArchetypeDef.of(world.agentArchetype);
    final agentName = agentDef.name;

    AgentJokerType? jokerUsed;
    AgentSpecialAbility? specialAbility;
    var reasoningHidden = false;
    var reasoning =
        'Humeur $mood. Action joueur: $lastAction. Vues: ${behavior.profileViews}.';

    var agentText = '';
    var tone = MessageTone.neutral;

    if (isInitial) {
      _shuffleAgentBio(nextProfiles, world.agentProfileId);
      agentText =
          '$playerFirstName… c\'est ${agentDef.emoji} $agentName. ${agentDef.perk}. Bonne chasse.';
      tone = MessageTone.taunt;
    } else if (isBonusTurn) {
      _shuffleAgentBio(nextProfiles, world.agentProfileId);
      _boostInnocent(nextProfiles, world.agentProfileId);
      _misleadingPost(nextPosts, nextProfiles, world.agentProfileId);
      agentText = 'Double frappe. J\'ai retouché le réseau.';
      tone = MessageTone.provoke;
    } else if (behavior.wrongAccusations > 0) {
      tone = MessageTone.provoke;
      agentText = _wrongAccuseLine(behavior.wrongAccusations, agentName);
    } else if (_playerClose(behavior, world.agentProfileId)) {
      tone = MessageTone.nervous;
      _misleadingPost(nextPosts, nextProfiles, world.agentProfileId);
      agentText = 'Tu chauffes… j\'ai bougé mon camouflage.';
    } else {
      tone = _rng.nextDouble() < 0.5 ? MessageTone.provoke : MessageTone.influence;
      _shuffleAgentBio(nextProfiles, world.agentProfileId);
      _boostInnocent(nextProfiles, world.agentProfileId);
      agentText = _provoke(behavior, timeLeft, agentName);
    }

    if (!isInitial && !isBonusTurn) {
      specialAbility = _maybeSpecial(
        archetype: world.agentArchetype,
        specialsUsed: specialsUsed,
        behavior: behavior,
        agentProfileId: world.agentProfileId,
        cycleCount: cycleCount,
        timeLeft: timeLeft,
        playerHasUnusedJokers: playerHasUnusedJokers,
        agentName: agentName,
      );
      if (specialAbility != null) {
        agentText = '${specialAbility.message} $agentText';
        tone = MessageTone.provoke;
      }
    }

    if (!jokersUsed.timeDrain && timeLeft < 120 && _rng.nextDouble() < 0.15) {
      jokerUsed = AgentJokerType.timeDrain;
      agentText = '$agentText (−10s)';
    } else if (!jokersUsed.hideReasoning &&
        !jokersUsed.silent &&
        _rng.nextDouble() < 0.2) {
      jokerUsed = _rng.nextBool() ? AgentJokerType.hideReasoning : AgentJokerType.silent;
      if (jokerUsed == AgentJokerType.hideReasoning) {
        reasoningHidden = true;
        reasoning = '██ Masqué ██';
      }
      if (jokerUsed == AgentJokerType.silent) {
        agentText = '…';
      }
    }

    if (shieldedProfileId != null) {
      reasoning += ' Bouclier sur $shieldedProfileId.';
    }

    return AgentTurnResult(
      agentChatText: agentText,
      tone: tone,
      reasoning: reasoning,
      profiles: nextProfiles,
      posts: nextPosts,
      agentJoker: jokerUsed,
      reasoningHidden: reasoningHidden,
      specialAbility: specialAbility,
    );
  }
}

AgentSpecialAbility? _maybeSpecial({
  required AgentArchetype archetype,
  required AgentSpecialState specialsUsed,
  required PlayerBehavior behavior,
  required String agentProfileId,
  required int cycleCount,
  required int timeLeft,
  required bool playerHasUnusedJokers,
  required String agentName,
}) {
  if (cycleCount < 2 || _rng.nextDouble() > 0.42) return null;

  switch (archetype) {
    case AgentArchetype.phantom:
      if (specialsUsed.phantomLock) return null;
      if (!_playerClose(behavior, agentProfileId) && behavior.profileViews < 3) return null;
      return AgentSpecialAbility(
        kind: AgentSpecialKind.phantomLock,
        message: '🎭 $agentName te fige — tour joueur annulé.',
      );
    case AgentArchetype.blood:
      if (specialsUsed.bloodDouble) return null;
      return AgentSpecialAbility(
        kind: AgentSpecialKind.bloodDouble,
        message: '🩸 $agentName enchaîne un 2e tour…',
      );
    case AgentArchetype.spectre:
      if (specialsUsed.spectreSteal || !playerHasUnusedJokers) return null;
      return AgentSpecialAbility(
        kind: AgentSpecialKind.spectreSteal,
        message: '👻 $agentName vole un de tes jokers…',
      );
    case AgentArchetype.drago:
      if (specialsUsed.dragoTime || timeLeft > 150) return null;
      return AgentSpecialAbility(
        kind: AgentSpecialKind.dragoTime,
        message: '🐉 $agentName grignote 15 s au chrono.',
      );
  }
}

bool _playerClose(PlayerBehavior b, String agentId) =>
    b.viewedProfileIds.contains(agentId) || b.profileViews >= 4;

void _shuffleAgentBio(List<SocialProfile> profiles, String agentId) {
  final i = profiles.indexWhere((p) => p.id == agentId);
  if (i < 0) return;
  final bios = [
    profiles[i].bio,
    'Just vibing ✨',
    'Compte perso',
    'New here 👋',
    'Ne pas DM',
  ];
  profiles[i].bio = bios[_rng.nextInt(bios.length)];
}

void _boostInnocent(List<SocialProfile> profiles, String agentId) {
  final innocent = profiles.where((p) => p.id != agentId && !p.eliminated).toList();
  if (innocent.isEmpty) return;
  innocent[_rng.nextInt(innocent.length)].suspicionLevel += 2;
}

void _misleadingPost(
  List<SocialPost> posts,
  List<SocialProfile> profiles,
  String agentId,
) {
  final innocent = profiles.where((p) => p.id != agentId).toList();
  if (innocent.isEmpty) return;
  final p = innocent[_rng.nextInt(innocent.length)];
  posts.insert(
    0,
    SocialPost(
      id: 'trap_${DateTime.now().millisecondsSinceEpoch}',
      authorId: p.id,
      authorName: p.displayName,
      authorEmoji: p.avatarEmoji,
      content: 'Pourquoi tout le monde me fixe? 👀',
      likes: 8,
      minutesAgo: 0,
      isNew: true,
    ),
  );
}

String _provoke(PlayerBehavior b, int timeLeft, String agentName) {
  final lines = [
    'Tu scrolles beaucoup pour quelqu\'un qui sait pas chercher.',
    '${timeLeft}s… j\'adore ton stress.',
    '${b.clicksUsed} clics gaspillés. Impressionnant.',
    '$agentName n\'est pas celui que tu crois.',
    'Chaque clic te rapproche… du mauvais profil.',
    'Regarde les stories — ou pas, comme tu veux.',
  ];
  return lines[_rng.nextInt(lines.length)];
}

String _wrongAccuseLine(int count, String agentName) => switch (count) {
      1 => 'Raté 😂 Ce n\'était pas moi.',
      2 => 'Encore faux. Tu paniques.',
      _ => '3 erreurs. $agentName gagne.',
    };

AgentMood computeMood(PlayerBehavior b, int timeLeft, bool agentViewed) {
  if (timeLeft < 30) return agentViewed ? AgentMood.panicked : AgentMood.smug;
  if (agentViewed) return AgentMood.annoyed;
  if (b.profileViews >= 4) return AgentMood.interested;
  return AgentMood.calm;
}
