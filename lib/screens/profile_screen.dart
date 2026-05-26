import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/game_controller.dart';
import '../models/game_models.dart';
import '../theme/app_theme.dart';
import '../widgets/social_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final profile = game.explorePool.firstWhere((p) => p.id == profileId);
    final inGame = profile.inCurrentGame;
    final userPosts = game.posts.where((p) => p.authorId == profileId).toList();

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Text(profile.username, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        actions: [
          if (inGame && !profile.eliminated)
            IconButton(
              icon: Icon(Icons.gpp_bad, color: Colors.red.shade400, size: 22),
              onPressed: () => _accuse(context, game, profile.id, profile.displayName),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              CircleAvatar(radius: 40, child: Text(profile.avatarEmoji, style: const TextStyle(fontSize: 36))),
              const SizedBox(width: 28),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _Stat('${profile.followers}', 'Abonnés'),
                    _Stat('${profile.following}', 'Suivis'),
                    _Stat('${userPosts.length}', 'Posts'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(profile.displayName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 2),
          Text(profile.bio, style: const TextStyle(fontSize: 13, height: 1.35)),
          if (!inGame)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Profil hors partie', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: profile.tags.map((t) => Chip(
              label: Text('#$t', style: const TextStyle(fontSize: 10)),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
            )).toList(),
          ),
          if (inGame && profile.investigated) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(10)),
              child: const Text('Profil examiné — compare avec les indices Commande.', style: TextStyle(fontSize: 12)),
            ),
          ],
          if (inGame && !profile.eliminated) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: OutlinedButton(
                      onPressed: game.canClick ? () => game.eliminateProfile(profile.id) : null,
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Éliminer', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: FilledButton(
                      onPressed: () => _accuse(context, game, profile.id, profile.displayName),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Accuser', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (game.phase == GamePhase.playing) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _ChipBtn(label: 'Suivre', onTap: game.canClick ? game.tapLike : null)),
                const SizedBox(width: 6),
                Expanded(child: _ChipBtn(label: 'Message', onTap: game.canClick ? () => game.tapRandomUi('Message') : null)),
                const SizedBox(width: 6),
                Expanded(child: _ChipBtn(label: 'Partager', onTap: game.canClick ? () => game.tapRandomUi('Partager') : null)),
              ],
            ),
          ],
          if (userPosts.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Divider(),
            ...userPosts.map(
              (post) => PostCard(
                post: post,
                enabled: game.canClick,
                onTap: () => game.tapPost(post.id),
                onProfileTap: () {},
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _accuse(BuildContext context, GameController game, String id, String name) {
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
            Text('Accuser $name ?', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('C\'est Phantom déguisé ?', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
                game.accuseProfile(id);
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
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ],
    );
  }
}

class _ChipBtn extends StatelessWidget {
  const _ChipBtn({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          side: const BorderSide(color: AppTheme.divider),
        ),
        child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
