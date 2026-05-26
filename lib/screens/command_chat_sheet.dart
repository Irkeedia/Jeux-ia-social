import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/agent_archetype.dart';
import '../controllers/game_controller.dart';
import '../models/game_models.dart';
import '../theme/app_theme.dart';

class CommandChatSheet extends StatefulWidget {
  const CommandChatSheet({super.key});

  @override
  State<CommandChatSheet> createState() => _CommandChatSheetState();
}

class _CommandChatSheetState extends State<CommandChatSheet> with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final binome = game.binome;
    final agentDef = game.agentDef ?? AgentArchetypeDef.of(AgentArchetype.phantom);
    final height = MediaQuery.of(context).size.height * 0.88;

    return Container(
      height: height,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
            child: Row(
              children: [
                const Icon(Icons.lock, size: 16, color: AppTheme.agentDark),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Commande', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 22),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tab,
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.textSecondary,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            indicatorSize: TabBarIndicatorSize.label,
            tabs: [
              Tab(text: '${binome?.emoji ?? '👥'} ${binome?.name ?? 'Binôme'}'),
              Tab(text: '${agentDef.emoji} ${agentDef.name}'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _ChatList(
                  lines: game.binomeChat,
                  emptyText: 'Ton binôme t\'envoie des patterns ici.',
                ),
                _ChatList(
                  lines: game.agentChat,
                  emptyText: '${agentDef.name} te provoque ici.',
                  agentPerk: game.phase == GamePhase.playing ? agentDef.perkShort : null,
                  showReasoning: !game.reasoningHidden ? game.agentReasoning : null,
                ),
              ],
            ),
          ),
          _JokerBar(game: game),
        ],
      ),
    );
  }
}

class _ChatList extends StatelessWidget {
  const _ChatList({required this.lines, required this.emptyText, this.showReasoning, this.agentPerk});

  final List<ChatLine> lines;
  final String emptyText;
  final String? showReasoning;
  final String? agentPerk;

  Color _bubbleColor(MessageTone tone, bool corrupted) {
    if (corrupted) return const Color(0xFFFFEBEE);
    return switch (tone) {
      MessageTone.provoke => const Color(0xFFFFEBEE),
      MessageTone.influence => const Color(0xFFF3E5F5),
      MessageTone.taunt => const Color(0xFFE3F2FD),
      MessageTone.nervous => const Color(0xFFFFF8E1),
      _ => const Color(0xFFF5F5F5),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) {
      return Center(child: Text(emptyText, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: lines.length +
          (agentPerk != null ? 1 : 0) +
          (showReasoning != null && showReasoning!.isNotEmpty ? 1 : 0),
      itemBuilder: (_, i) {
        var offset = 0;
        if (agentPerk != null) {
          if (i == 0) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.agentDark.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Atout : $agentPerk', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            );
          }
          offset = 1;
        }
        final reasoningIndex = lines.length + offset;
        if (showReasoning != null && showReasoning!.isNotEmpty && i == reasoningIndex) {
          return Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Text('Réflexion : $showReasoning', style: const TextStyle(fontSize: 11)),
          );
        }
        final line = lines[i - offset];
        final corrupted = line.corrupted;
        return Align(
          alignment: Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _bubbleColor(line.tone, corrupted),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(14),
                bottomLeft: Radius.circular(4),
              ),
              border: corrupted ? Border.all(color: Colors.red.shade300, width: 1) : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (corrupted)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Icon(
                          line.isBetrayal ? Icons.warning_amber_rounded : Icons.error_outline,
                          size: 14,
                          color: Colors.red.shade400,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          line.isBetrayal ? 'Trahison' : 'Message douteux',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.red.shade400),
                        ),
                      ],
                    ),
                  ),
                Text(line.text, style: const TextStyle(fontSize: 13, height: 1.35)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _JokerBar extends StatelessWidget {
  const _JokerBar({required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: const BoxDecoration(
          color: Color(0xFFFAFAFA),
          border: Border(top: BorderSide(color: AppTheme.divider)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Tes jokers', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11)),
            const SizedBox(height: 8),
            Row(
              children: [
                _JokerBtn(
                  label: '⚡ Triple',
                  used: game.playerJokers.triplePlay,
                  onTap: () => game.usePlayerJoker(PlayerJokerType.triplePlay),
                ),
                const SizedBox(width: 6),
                _JokerBtn(
                  label: '🛡 Bouclier',
                  used: game.playerJokers.shieldProfile,
                  onTap: () {
                    game.usePlayerJoker(PlayerJokerType.shieldProfile);
                    Navigator.pop(context);
                  },
                ),
                const SizedBox(width: 6),
                _JokerBtn(
                  label: '⏭ Passer',
                  used: game.playerJokers.passTurn,
                  onTap: () => game.usePlayerJoker(PlayerJokerType.passTurn),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _JokerBtn extends StatelessWidget {
  const _JokerBtn({required this.label, required this.used, required this.onTap});
  final String label;
  final bool used;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SizedBox(
        height: 40,
        child: OutlinedButton(
          onPressed: used ? null : onTap,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: used ? AppTheme.textSecondary : AppTheme.primary,
            side: BorderSide(color: used ? AppTheme.divider : AppTheme.primary.withValues(alpha: 0.4)),
          ),
          child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}
