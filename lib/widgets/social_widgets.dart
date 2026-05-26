import 'package:flutter/material.dart';

import '../models/game_models.dart';
import '../theme/app_theme.dart';

class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.onTap,
    required this.onProfileTap,
    this.onLike,
    this.enabled = true,
  });

  final SocialPost post;
  final VoidCallback onTap;
  final VoidCallback onProfileTap;
  final VoidCallback? onLike;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                GestureDetector(
                  onTap: enabled ? onProfileTap : null,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppTheme.divider,
                    child: Text(post.authorEmoji, style: const TextStyle(fontSize: 18)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: enabled ? onProfileTap : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        Text('il y a ${post.minutesAgo} min', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
                if (post.isNew)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE7F6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('NEW', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppTheme.primary)),
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: const Icon(Icons.more_horiz, size: 20),
                  onPressed: enabled ? onTap : null,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(post.content, style: const TextStyle(fontSize: 14, height: 1.4)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
          child: Row(
            children: [
              _ActionIcon(
                icon: Icons.favorite_border,
                label: '${post.likes}',
                enabled: enabled,
                onTap: onLike ?? onTap,
              ),
              _ActionIcon(icon: Icons.chat_bubble_outline, enabled: enabled, onTap: onTap),
              _ActionIcon(icon: Icons.send_outlined, enabled: enabled, onTap: onTap),
              const Spacer(),
              _ActionIcon(icon: Icons.bookmark_border, enabled: enabled, onTap: onTap),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1, thickness: 0.5, color: AppTheme.divider),
      ],
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({required this.icon, required this.onTap, this.label, this.enabled = true});
  final IconData icon;
  final VoidCallback onTap;
  final String? label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: enabled ? AppTheme.text : AppTheme.textSecondary),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(label!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ],
        ),
      ),
    );
  }
}

class ProfileTile extends StatelessWidget {
  const ProfileTile({
    super.key,
    required this.profile,
    required this.onTap,
    this.enabled = true,
    this.showAccuse = false,
    this.subtitle,
    this.onAccuse,
  });

  final SocialProfile profile;
  final VoidCallback onTap;
  final bool enabled;
  final bool showAccuse;
  final String? subtitle;
  final VoidCallback? onAccuse;

  @override
  Widget build(BuildContext context) {
    if (profile.eliminated) {
      return ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: Opacity(opacity: 0.35, child: CircleAvatar(radius: 22, child: Text(profile.avatarEmoji))),
        title: Text(profile.displayName, style: const TextStyle(decoration: TextDecoration.lineThrough, color: AppTheme.textSecondary, fontSize: 14)),
        subtitle: const Text('Éliminé', style: TextStyle(fontSize: 11)),
      );
    }

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      onTap: enabled ? onTap : null,
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: profile.investigated ? const Color(0xFFE3F2FD) : AppTheme.divider,
        child: Text(profile.avatarEmoji, style: const TextStyle(fontSize: 22)),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              profile.displayName,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (profile.isVerified) ...[
            const SizedBox(width: 4),
            Icon(Icons.verified, size: 14, color: Colors.blue.shade400),
          ],
        ],
      ),
      subtitle: Text(
        subtitle ?? '${profile.username} · ${profile.followers} abonnés',
        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: showAccuse
          ? SizedBox(
              width: 40,
              height: 40,
              child: IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.gpp_bad, color: Colors.red.shade400, size: 22),
                onPressed: onAccuse,
              ),
            )
          : profile.suspicionLevel > 0
              ? Icon(Icons.warning_amber_rounded, color: Colors.orange.shade400, size: 20)
              : null,
    );
  }
}

class StoryRow extends StatelessWidget {
  const StoryRow({
    super.key,
    required this.stories,
    required this.profiles,
    required this.onStoryTap,
    this.enabled = true,
  });

  final List<StoryBubble> stories;
  final List<SocialProfile> profiles;
  final void Function(String profileId) onStoryTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (stories.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        itemCount: stories.length,
        separatorBuilder: (_, index) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final s = stories[i];
          if (profiles.any((p) => p.id == s.profileId && p.eliminated)) {
            return const SizedBox.shrink();
          }
          return GestureDetector(
            onTap: enabled ? () => onStoryTap(s.profileId) : null,
            child: SizedBox(
              width: 68,
              child: Column(
                children: [
                  SizedBox(
                    width: 62,
                    height: 62,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: s.viewed
                                ? null
                                : const LinearGradient(
                                    colors: [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCAF45)],
                                  ),
                            border: s.viewed ? Border.all(color: AppTheme.textSecondary, width: 1.5) : null,
                          ),
                          padding: const EdgeInsets.all(2.5),
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            child: Text(s.ringEmoji, style: const TextStyle(fontSize: 22)),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.surface, width: 1),
                            ),
                            child: Text(s.themeEmoji, style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.username.replaceAll('@', ''),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 10, color: AppTheme.text),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
