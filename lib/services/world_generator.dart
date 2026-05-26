import 'dart:math';

import '../models/agent_archetype.dart';
import '../models/game_models.dart';
import 'profile_pool.dart';
import 'story_themes.dart';

final _rng = Random();
final _themes = ['city', 'campus', 'gaming', 'work'];

class WorldGenerator {
  static GameWorld generate({Difficulty difficulty = Difficulty.normal}) {
    final theme = _themes[_rng.nextInt(_themes.length)];
    final pool = ProfilePool.allForTheme(theme);
    final shuffled = List<SocialProfile>.from(pool)..shuffle(_rng);

    final activeCount = switch (difficulty) {
      Difficulty.easy => 8 + _rng.nextInt(3),
      Difficulty.normal => 10 + _rng.nextInt(4),
      Difficulty.expert => 12 + _rng.nextInt(5),
    };

    final active = <SocialProfile>[];
    for (var i = 0; i < activeCount && i < shuffled.length; i++) {
      final p = shuffled[i];
      active.add(
        SocialProfile(
          id: 'u_$i',
          username: '@${p.username.replaceAll('@', '')}${_rng.nextInt(99)}',
          displayName: p.displayName,
          bio: p.bio,
          avatarEmoji: p.avatarEmoji,
          followers: p.followers,
          following: p.following,
          tags: List.from(p.tags),
          isVerified: p.isVerified,
          inCurrentGame: true,
        ),
      );
    }

    final agentIndex = _rng.nextInt(active.length);
    final agentProfileId = active[agentIndex].id;

    final agentArchetype = AgentArchetypeDef.random(_rng);
    final agentDef = AgentArchetypeDef.of(agentArchetype);

    _assignStoryThemes(active, agentProfileId);

    final allDisplay = <SocialProfile>[
      ...active,
      ...shuffled.skip(activeCount).take(15).map((p) => p.copyWith(inCurrentGame: false)),
    ]..shuffle(_rng);

    final posts = _posts(active, agentProfileId);
    final stories = StoryThemes.buildStories(active)..shuffle(_rng);

    return GameWorld(
      title: _appName(theme),
      agentProfileId: agentProfileId,
      activeProfiles: active,
      allProfiles: allDisplay,
      posts: posts,
      stories: stories,
      agent: AgentProfile(name: agentDef.name, emoji: agentDef.emoji),
      agentArchetype: agentArchetype,
      missionBrief:
          '${agentDef.name} s\'est infiltré sur ${_appName(theme)}. Trouve son profil et accuse-le.',
    );
  }

  static void _assignStoryThemes(List<SocialProfile> active, String agentId) {
    final agentTheme = StoryThemes.randomTheme();
    final agentIdx = active.indexWhere((p) => p.id == agentId);
    if (agentIdx < 0) return;

    active[agentIdx] = active[agentIdx].copyWith(
      storyThemeId: agentTheme.id,
      bio: _maybeAppendBioHint(active[agentIdx].bio, agentTheme),
    );

    final decoyCount = 2 + _rng.nextInt(3);
    final innocents = active.where((p) => p.id != agentId).toList()..shuffle(_rng);
    for (var i = 0; i < decoyCount && i < innocents.length; i++) {
      if (_rng.nextDouble() < 0.55) {
        final idx = active.indexWhere((p) => p.id == innocents[i].id);
        if (idx >= 0) {
          active[idx] = active[idx].copyWith(storyThemeId: agentTheme.id);
        }
      } else {
        final other = StoryThemes.randomTheme();
        final idx = active.indexWhere((p) => p.id == innocents[i].id);
        if (idx >= 0) {
          active[idx] = active[idx].copyWith(storyThemeId: other.id);
        }
      }
    }

    for (var i = 0; i < active.length; i++) {
      if (active[i].storyThemeId == null) {
        active[i] = active[i].copyWith(storyThemeId: StoryThemes.randomTheme().id);
      }
    }
  }

  static String _maybeAppendBioHint(String bio, StoryTheme theme) {
    if (_rng.nextDouble() < 0.45 && !bio.toLowerCase().contains(theme.bioHint.split(' ').first)) {
      return '$bio · ${theme.bioHint} ${theme.emoji}';
    }
    return bio;
  }

  static String _appName(String theme) => switch (theme) {
        'campus' => 'CampusConnect',
        'gaming' => 'GameZone',
        'work' => 'TeamLink',
        _ => 'CityPulse',
      };

  static List<SocialPost> _posts(List<SocialProfile> active, String agentId) {
    final captions = [
      'Quelle journée…',
      'Vous avez vu ça ? 👀',
      'Dispo ce soir?',
      'Trop bizarre ce truc',
      'Like si t\'es d\'accord',
      'No comment.',
      'Thread 🧵 demain',
      'Ça sent le fake profile',
    ];
    final posts = <SocialPost>[];
    for (var i = 0; i < active.length + _rng.nextInt(6); i++) {
      final author = active[_rng.nextInt(active.length)];
      posts.add(
        SocialPost(
          id: 'post_$i',
          authorId: author.id,
          authorName: author.displayName,
          authorEmoji: author.avatarEmoji,
          content: author.id == agentId && _rng.nextDouble() < 0.25
              ? 'Certains profils mentent. Fais gaffe.'
              : captions[_rng.nextInt(captions.length)],
          likes: 3 + _rng.nextInt(800),
          minutesAgo: _rng.nextInt(600),
        ),
      );
    }
    posts.sort((a, b) => a.minutesAgo.compareTo(b.minutesAgo));
    return posts;
  }
}
