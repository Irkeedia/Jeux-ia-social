import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/game_controller.dart';
import '../models/binome.dart';
import '../models/game_models.dart';
import '../theme/app_theme.dart';
import '../widgets/social_widgets.dart';
import 'command_chat_sheet.dart';
import 'profile_screen.dart';
import 'story_viewer_sheet.dart';

class SocialShell extends StatefulWidget {
  const SocialShell({super.key});

  @override
  State<SocialShell> createState() => _SocialShellState();
}

class _SocialShellState extends State<SocialShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showStartSheet());
  }

  void _showStartSheet() {
    final game = context.read<GameController>();
    if (!game.showStartPopup || !mounted) return;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _StartMissionSheet(
        initialName: game.player.firstName,
        onLaunch: (name) {
          Navigator.pop(ctx);
          _showBinomeSheet(name);
        },
        loading: game.loading,
      ),
    );
  }

  void _showBinomeSheet(String firstName) {
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _BinomePickerSheet(
        onPick: (binomeId) {
          Navigator.pop(ctx);
          final def = BinomeDefinition.of(binomeId);
          if (def.canBeHacked) {
            _showJacquesHackSheet(firstName, binomeId);
          } else {
            context.read<GameController>().startGame(binomeId: binomeId, firstName: firstName);
          }
        },
      ),
    );
  }

  void _showJacquesHackSheet(String firstName, BinomeId binomeId) {
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _JacquesHackSheet(
        firstName: firstName,
        onChoice: (choice) {
          Navigator.pop(ctx);
          context.read<GameController>().startGame(
                binomeId: binomeId,
                firstName: firstName,
                hackChoice: choice,
              );
        },
      ),
    );
  }

  void _beginNewGame() {
    context.read<GameController>().restart();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
      _showStartSheet();
    });
  }

  String _formatTime(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final playing = game.phase == GamePhase.playing;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppTheme.surface,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _MobileHeader(
                  playing: playing,
                  timeLeft: game.timeLeft,
                  formatTime: _formatTime,
                  onLike: playing ? game.tapLike : null,
                  onCommand: () => _openCommandChat(context),
                ),
                if (playing) _TurnStrip(game: game),
                if (game.statusBanner != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    color: const Color(0xFFFFF3E0),
                    child: Text(
                      game.statusBanner!,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.orange.shade900),
                      textAlign: TextAlign.center,
                    ),
                  ),
                Expanded(
                  child: IndexedStack(
                    index: game.currentTab.index,
                    children: [
                      _FeedTab(game: game, playing: playing),
                      _ExploreTab(game: game, playing: playing),
                      _SearchTab(game: game, playing: playing),
                      _ProfileTab(game: game, playing: playing),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: BottomNavigationBar(
              currentIndex: game.currentTab.index,
              onTap: (i) {
                if (playing) {
                  game.tapTab(SocialTab.values[i]);
                } else {
                  game.navigateTabFree(SocialTab.values[i]);
                }
              },
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Accueil'),
                BottomNavigationBarItem(icon: Icon(Icons.explore_outlined), activeIcon: Icon(Icons.explore), label: 'Explorer'),
                BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Recherche'),
                BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profil'),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _openCommandChat(context),
            backgroundColor: AppTheme.agentDark,
            elevation: 4,
            child: const Icon(Icons.lock_outline, color: Colors.white, size: 22),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        ),
        if (game.jokerSelectMode == PlayerJokerType.shieldProfile)
          Positioned(
            bottom: 88,
            left: 12,
            right: 12,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(12),
              color: const Color(0xFFF3E5F5),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('🛡 Touche un profil dans Explorer', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                    TextButton(onPressed: game.cancelJokerSelect, child: const Text('Annuler')),
                  ],
                ),
              ),
            ),
          ),
        if (game.phase == GamePhase.ended) _ResultOverlay(onReplay: _beginNewGame),
        if (game.openStoryProfileId != null) _StoryOverlay(game: game),
        if (game.loading)
          const ColoredBox(
            color: Colors.black45,
            child: Center(child: CircularProgressIndicator(color: Colors.white)),
          ),
      ],
    );
  }

  void _openCommandChat(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CommandChatSheet(),
    );
  }
}

class _MobileHeader extends StatelessWidget implements PreferredSizeWidget {
  const _MobileHeader({
    required this.playing,
    required this.timeLeft,
    required this.formatTime,
    required this.onCommand,
    this.onLike,
  });

  final bool playing;
  final int timeLeft;
  final String Function(int) formatTime;
  final VoidCallback onCommand;
  final VoidCallback? onLike;

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.divider, width: 0.5)),
      ),
      child: Row(
        children: [
          const Text('PulseSocial', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
          const Spacer(),
          if (playing)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: timeLeft <= 30 ? const Color(0xFFFFEBEE) : const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                formatTime(timeLeft),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: timeLeft <= 30 ? Colors.red.shade700 : AppTheme.text,
                ),
              ),
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: const Icon(Icons.favorite_border, size: 24),
            onPressed: onLike,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: const Icon(Icons.mail_outline, size: 24),
            onPressed: onCommand,
          ),
        ],
      ),
    );
  }
}

class _StartMissionSheet extends StatefulWidget {
  const _StartMissionSheet({
    required this.initialName,
    required this.onLaunch,
    required this.loading,
  });

  final String initialName;
  final void Function(String firstName) onLaunch;
  final bool loading;

  @override
  State<_StartMissionSheet> createState() => _StartMissionSheetState();
}

class _StartMissionSheetState extends State<_StartMissionSheet> {
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Nouvelle mission', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text(
            'Phantom s\'est infiltré sur le réseau. 3 min chrono.',
            style: TextStyle(fontSize: 14, height: 1.5, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Ton prénom',
              hintText: 'Ex. Mathieu',
              filled: true,
              fillColor: const Color(0xFFF5F5F5),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Connexion compte = plus tard. Ton profil affiche tes points.',
            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: widget.loading
                ? null
                : () {
                    final name = _nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    widget.onLaunch(name);
                  },
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primary, minimumSize: const Size(double.infinity, 52)),
            child: widget.loading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('LANCER LA PARTIE'),
          ),
        ],
      ),
    );
  }
}

class _BinomePickerSheet extends StatelessWidget {
  const _BinomePickerSheet({required this.onPick});

  final void Function(BinomeId id) onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Choisis ton binôme', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text(
            'Chaque binôme a des forces et faiblesses. Les indices sont des patterns — pas la réponse directe.',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: BinomeDefinition.all.map((b) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: const Color(0xFFF8F8F8),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => onPick(b.id),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.emoji, style: const TextStyle(fontSize: 28)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                  Text(b.tagline, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                                  const SizedBox(height: 6),
                                  Text('✓ ${b.pro}', style: const TextStyle(fontSize: 11, height: 1.3)),
                                  Text('✗ ${b.con}', style: TextStyle(fontSize: 11, height: 1.3, color: Colors.red.shade400)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _JacquesHackSheet extends StatelessWidget {
  const _JacquesHackSheet({required this.firstName, required this.onChoice});

  final String firstName;
  final void Function(HackChoice choice) onChoice;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Intrusion — canal de Jacques',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Seul Jacques peut être piraté. $firstName, Phantom cible son téléphone.',
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 16),
          _HackOption(
            icon: '📱',
            title: 'Laisser pirater',
            subtitle: 'Faux messages dans le chat de Jacques. Tu joues tout de suite.',
            color: const Color(0xFFFFEBEE),
            onTap: () => onChoice(HackChoice.allow),
          ),
          const SizedBox(height: 10),
          _HackOption(
            icon: '🛡',
            title: 'Bloquer l\'intrusion',
            subtitle: 'Pas de tour joueur au début — Phantom modifie le réseau.',
            color: const Color(0xFFE8F5E9),
            onTap: () => onChoice(HackChoice.block),
          ),
        ],
      ),
    );
  }
}

class _HackOption extends StatelessWidget {
  const _HackOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(fontSize: 12, height: 1.35, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TurnStrip extends StatelessWidget {
  const _TurnStrip({required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final agentLabel = game.agentDef?.name ?? 'Agent';
    final isPlayer = game.turnPhase == TurnPhase.player && !game.agentThinking;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      color: isPlayer ? const Color(0xFFE8F5E9) : AppTheme.agentDark,
      child: Row(
        children: [
          Icon(
            isPlayer ? Icons.touch_app : Icons.smart_toy_outlined,
            size: 15,
            color: isPlayer ? Colors.green.shade800 : Colors.white70,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              game.agentThinking
                  ? '${game.agentDef?.emoji ?? '🎭'} $agentLabel modifie le réseau…'
                  : isPlayer
                      ? '${game.playerActionsLeft} tap${game.playerActionsLeft > 1 ? 's' : ''} restant${game.playerActionsLeft > 1 ? 's' : ''}'
                      : 'Tour $agentLabel',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: isPlayer ? Colors.green.shade900 : Colors.white,
              ),
            ),
          ),
          Text(
            '${game.score} pts',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: isPlayer ? AppTheme.primary : Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _FeedTab extends StatelessWidget {
  const _FeedTab({required this.game, required this.playing});
  final GameController game;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        StoryRow(
          stories: game.stories,
          profiles: game.profiles,
          enabled: playing,
          onStoryTap: game.openStory,
        ),
        if (game.posts.isEmpty && !playing)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(
              child: Text(
                'Lance une mission\npour voir le feed',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14, height: 1.5),
              ),
            ),
          ),
        ...game.posts.map(
          (post) => PostCard(
            post: post,
            enabled: playing && game.canClick,
            onTap: () => game.tapPost(post.id),
            onProfileTap: () => _openProfile(context, game, post.authorId),
            onLike: playing ? game.tapLike : null,
          ),
        ),
        const SizedBox(height: 72),
      ],
    );
  }
}

class _ExploreTab extends StatelessWidget {
  const _ExploreTab({required this.game, required this.playing});
  final GameController game;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 72),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            '${game.activeProfiles.length} suspects actifs',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        ...game.explorePool.map((p) {
          final inGame = p.inCurrentGame;
          return Opacity(
            opacity: inGame ? 1 : 0.4,
            child: ProfileTile(
              profile: p,
              enabled: playing && (game.canClick || game.jokerSelectMode == PlayerJokerType.shieldProfile),
              showAccuse: inGame && !p.eliminated,
              subtitle: inGame ? 'Suspect actif' : 'Hors partie',
              onTap: () {
                if (game.jokerSelectMode == PlayerJokerType.shieldProfile && inGame) {
                  game.confirmShield(p.id);
                  return;
                }
                if (inGame) {
                  game.tapProfile(p.id, fromExplore: true);
                  _openProfile(context, game, p.id);
                } else if (playing) {
                  game.tapRandomUi('Profil hors partie');
                }
              },
              onAccuse: inGame ? () => _accuse(context, game, p) : null,
            ),
          );
        }),
      ],
    );
  }
}

class _SearchTab extends StatelessWidget {
  const _SearchTab({required this.game, required this.playing});
  final GameController game;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final tags = game.activeProfiles.expand((p) => p.tags).toSet().take(10).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 72),
      children: [
        GestureDetector(
          onTap: playing ? game.tapSearch : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(Icons.search, color: AppTheme.textSecondary, size: 20),
                SizedBox(width: 8),
                Text('Rechercher…', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text('Tendances', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: tags.map((t) {
            return ActionChip(
              label: Text('#$t', style: const TextStyle(fontSize: 12)),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              onPressed: playing ? () => game.tapRandomUi('#$t') : null,
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        ...game.activeProfiles.take(6).map(
              (p) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(radius: 20, child: Text(p.avatarEmoji)),
                title: Text(p.displayName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: Text(p.username, style: const TextStyle(fontSize: 11)),
                onTap: playing
                    ? () {
                        game.tapSearch();
                        _openProfile(context, game, p.id);
                      }
                    : null,
              ),
            ),
      ],
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.game, required this.playing});
  final GameController game;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 72),
      children: [
        Row(
          children: [
            CircleAvatar(radius: 38, child: Text(game.player.avatarEmoji, style: const TextStyle(fontSize: 34))),
            const SizedBox(width: 24),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MiniStat('${game.score}', 'Partie'),
                  _MiniStat('${game.player.totalScore}', 'Total'),
                  _MiniStat('${game.behavior.clicksUsed}', 'Clics'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(game.player.firstName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        Text(game.player.username, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        if (game.binome != null) ...[
          const SizedBox(height: 6),
          Text(
            'Binôme : ${game.binome!.emoji} ${game.binome!.name}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          Text(game.binome!.tagline, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        ],
        if (game.celineBetrayed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('⚠ Céline t\'a trahi', style: TextStyle(fontSize: 11, color: Colors.red.shade400, fontWeight: FontWeight.w600)),
          )
        else if (game.phoneHacked)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('⚠ Canal Jacques piraté', style: TextStyle(fontSize: 11, color: Colors.red.shade400, fontWeight: FontWeight.w600)),
          ),
        const SizedBox(height: 16),
        _MobileOutlineBtn(label: 'Notifications', onTap: playing ? game.tapNotification : null),
        const SizedBox(height: 8),
        _MobileOutlineBtn(label: 'Paramètres', onTap: playing ? () => game.tapRandomUi('Paramètres') : null),
        const SizedBox(height: 8),
        _MobileOutlineBtn(label: 'Votre activité', onTap: playing ? () => game.tapRandomUi('Activité') : null),
        const SizedBox(height: 20),
        const Text('Suspects à examiner', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 4),
        ...game.activeProfiles.map(
          (p) => ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 20, child: Text(p.avatarEmoji)),
            title: Text(p.displayName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            trailing: p.investigated ? const Icon(Icons.check_circle, color: AppTheme.secondary, size: 18) : null,
            onTap: playing
                ? () {
                    game.tapProfile(p.id);
                    _openProfile(context, game, p.id);
                  }
                : null,
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ],
    );
  }
}

class _MobileOutlineBtn extends StatelessWidget {
  const _MobileOutlineBtn({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 40,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          side: const BorderSide(color: AppTheme.divider),
        ),
        child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text)),
      ),
    );
  }
}

void _openProfile(BuildContext context, GameController game, String id) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => ProfileScreen(profileId: id)),
  );
}

void _accuse(BuildContext context, GameController game, SocialProfile profile) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(ctx).padding.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Accuser ${profile.displayName} ?', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('C\'est Phantom déguisé ?', style: TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              game.accuseProfile(profile.id);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text('Accuser'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
        ],
      ),
    ),
  );
}

class _StoryOverlay extends StatelessWidget {
  const _StoryOverlay({required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final profileId = game.openStoryProfileId!;
    final story = game.storyFor(profileId);
    if (story == null) return const SizedBox.shrink();

    SocialProfile profile;
    try {
      profile = game.profiles.firstWhere((p) => p.id == profileId);
    } catch (_) {
      profile = game.explorePool.firstWhere((p) => p.id == profileId);
    }

    return Positioned.fill(
      child: StoryViewerSheet(
        story: story,
        displayName: profile.displayName,
        avatarEmoji: profile.avatarEmoji,
        onClose: game.closeStoryViewer,
      ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({required this.onReplay});
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final won = game.gameWon == true;
    return ColoredBox(
      color: Colors.black54,
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(won ? '🎭' : '⏱', style: const TextStyle(fontSize: 44)),
              const SizedBox(height: 12),
              Text(won ? 'Phantom démasqué !' : 'Échec', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(game.resultMessage ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              Text('${game.score} pts', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppTheme.primary)),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onReplay,
                child: const Text('Rejouer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
