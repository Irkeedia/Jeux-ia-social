import 'dart:math';

import '../models/game_models.dart';

final _rng = Random();

class StoryTheme {
  const StoryTheme({
    required this.id,
    required this.label,
    required this.emoji,
    required this.slidePool,
    required this.bioHint,
  });

  final String id;
  final String label;
  final String emoji;
  final List<String> slidePool;
  final String bioHint;

  List<String> randomSlides() {
    final pool = List<String>.from(slidePool)..shuffle(_rng);
    final count = 3 + _rng.nextInt(3);
    return pool.take(count).toList();
  }
}

class StoryThemes {
  static const all = [
    StoryTheme(
      id: 'chats',
      label: 'chats',
      emoji: '🐱',
      slidePool: ['🐱', '🐈', '😺', '🐾', '💤', '🥛'],
      bioHint: 'team chats',
    ),
    StoryTheme(
      id: 'chiens',
      label: 'chiens',
      emoji: '🐶',
      slidePool: ['🐶', '🐕', '🦴', '🎾', '🏃', '🐾'],
      bioHint: 'dog lover',
    ),
    StoryTheme(
      id: 'arbres',
      label: 'nature',
      emoji: '🌳',
      slidePool: ['🌳', '🌲', '🍃', '🌿', '🌸', '☀️'],
      bioHint: 'outdoor vibes',
    ),
    StoryTheme(
      id: 'cafe',
      label: 'café',
      emoji: '☕',
      slidePool: ['☕', '🥤', '🫖', '🥐', '📖', '☁️'],
      bioHint: 'coffee addict',
    ),
    StoryTheme(
      id: 'voyage',
      label: 'voyage',
      emoji: '✈️',
      slidePool: ['✈️', '🗺️', '🏖️', '🧳', '📸', '🌅'],
      bioHint: 'always traveling',
    ),
    StoryTheme(
      id: 'musique',
      label: 'musique',
      emoji: '🎵',
      slidePool: ['🎵', '🎸', '🎧', '🎤', '💿', '🎹'],
      bioHint: 'music 24/7',
    ),
    StoryTheme(
      id: 'sport',
      label: 'sport',
      emoji: '⚽',
      slidePool: ['⚽', '🏀', '🏃', '💪', '🏆', '🔥'],
      bioHint: 'gym rat',
    ),
    StoryTheme(
      id: 'food',
      label: 'food',
      emoji: '🍕',
      slidePool: ['🍕', '🍔', '🌮', '🍣', '🧁', '😋'],
      bioHint: 'foodie life',
    ),
  ];

  static StoryTheme byId(String id) => all.firstWhere((t) => t.id == id);

  static StoryTheme randomTheme() => all[_rng.nextInt(all.length)];

  static List<StoryBubble> buildStories(List<SocialProfile> active) {
    return active.map((p) {
      final theme = p.storyThemeId != null ? byId(p.storyThemeId!) : randomTheme();
      return StoryBubble(
        profileId: p.id,
        username: p.username,
        ringEmoji: p.avatarEmoji,
        slides: theme.randomSlides(),
        themeId: theme.id,
        themeLabel: theme.label,
        themeEmoji: theme.emoji,
      );
    }).toList();
  }
}
