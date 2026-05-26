import 'dart:math';

import '../models/game_models.dart';
import '../services/story_themes.dart';

final _rng = Random();

class InvestigationPatterns {
  InvestigationPatterns({
    required this.agentId,
    required this.agentTag,
    required this.agentFollowerTier,
    required this.sharedTagProfiles,
    required this.followerEliminationThreshold,
    required this.verifiedOnlyInnocents,
    required this.agentBioKeyword,
    required this.pairCandidates,
    required this.agentStoryThemeId,
    required this.agentStoryThemeLabel,
    required this.agentStoryThemeEmoji,
    required this.sharedStoryThemeProfiles,
  });

  final String agentId;
  final String agentTag;
  final FollowerTier agentFollowerTier;
  final List<String> sharedTagProfiles;
  final int followerEliminationThreshold;
  final List<String> verifiedOnlyInnocents;
  final String agentBioKeyword;
  final List<(String, String)> pairCandidates;
  final String agentStoryThemeId;
  final String agentStoryThemeLabel;
  final String agentStoryThemeEmoji;
  final List<String> sharedStoryThemeProfiles;

  static InvestigationPatterns fromProfiles(List<SocialProfile> active, String agentId) {
    final agent = active.firstWhere((p) => p.id == agentId);
    final tag = agent.tags.isNotEmpty ? agent.tags.first : 'social';

    final withTag = active.where((p) => p.tags.contains(tag)).map((p) => p.id).toList();
    if (!withTag.contains(agentId)) withTag.add(agentId);

    final tier = _followerTier(agent.followers);
    final threshold = switch (tier) {
      FollowerTier.low => 300,
      FollowerTier.mid => 800,
      FollowerTier.high => 2000,
    };

    final verifiedInnocents = active
        .where((p) => p.id != agentId && p.isVerified)
        .map((p) => p.id)
        .toList();

    final bioWords = agent.bio.split(RegExp(r'\s+')).where((w) => w.length > 3).toList();
    final keyword = bioWords.isNotEmpty ? bioWords[_rng.nextInt(bioWords.length)] : 'vibes';

    final innocents = active.where((p) => p.id != agentId && !p.eliminated).toList();
    final pairList = <(String, String)>[];
    if (innocents.isNotEmpty) {
      final a = innocents[_rng.nextInt(innocents.length)];
      pairList.add((a.id, agentId));
    }

    final storyThemeId = agent.storyThemeId ?? StoryThemes.all.first.id;
    final storyTheme = StoryThemes.byId(storyThemeId);
    final withStoryTheme =
        active.where((p) => p.storyThemeId == storyThemeId).map((p) => p.id).toList();

    return InvestigationPatterns(
      agentId: agentId,
      agentTag: tag,
      agentFollowerTier: tier,
      sharedTagProfiles: withTag,
      followerEliminationThreshold: threshold,
      verifiedOnlyInnocents: verifiedInnocents,
      agentBioKeyword: keyword.replaceAll(RegExp(r'[^\w]'), ''),
      pairCandidates: pairList,
      agentStoryThemeId: storyThemeId,
      agentStoryThemeLabel: storyTheme.label,
      agentStoryThemeEmoji: storyTheme.emoji,
      sharedStoryThemeProfiles: withStoryTheme,
    );
  }
}

enum FollowerTier { low, mid, high }

FollowerTier _followerTier(int followers) {
  if (followers < 400) return FollowerTier.low;
  if (followers < 1200) return FollowerTier.mid;
  return FollowerTier.high;
}

String tierLabel(FollowerTier t) => switch (t) {
      FollowerTier.low => 'petit compte (<400 abonnés)',
      FollowerTier.mid => 'compte moyen (400–1200 abonnés)',
      FollowerTier.high => 'gros compte (>1200 abonnés)',
    };
