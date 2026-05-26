import 'dart:math';

import '../models/binome.dart';
import '../models/game_models.dart';
import 'investigation_patterns.dart';

final _rng = Random();

class BinomeHint {
  const BinomeHint({
    required this.text,
    this.isWrong = false,
    this.isBetrayal = false,
    this.isDelayed = false,
  });

  final String text;
  final bool isWrong;
  final bool isBetrayal;
  final bool isDelayed;
}

/// Génère des indices partiels — jamais la solution en 1 clic.
class BinomeBrain {
  static BinomeHint? generateHint({
    required BinomeId binome,
    required InvestigationPatterns patterns,
    required List<SocialProfile> profiles,
    required int cycleCount,
    required bool celineBetrayed,
    required bool phoneHacked,
  }) {
    return switch (binome) {
      BinomeId.didier => _didierHint(patterns, profiles, cycleCount),
      BinomeId.aurele => _aureleHint(patterns, profiles, cycleCount),
      BinomeId.jacques => _jacquesHint(patterns, profiles, cycleCount, phoneHacked),
      BinomeId.celine => _celineHint(patterns, profiles, cycleCount, celineBetrayed),
    };
  }

  static bool shouldRespondThisCycle(BinomeId binome, int cycleCount) {
    return switch (binome) {
      BinomeId.aurele => cycleCount >= 2 && cycleCount % 2 == 0,
      _ => cycleCount >= 1,
    };
  }

  static bool rollCelineBetrayal(int cycleCount) {
    return cycleCount == 3 + _rng.nextInt(3) && _rng.nextBool();
  }

  static BinomeHint _didierHint(
    InvestigationPatterns p,
    List<SocialProfile> profiles,
    int cycle,
  ) {
    final truth = _pickTruthHint(p, profiles, cycle);
    if (_rng.nextDouble() < 0.35) {
      return BinomeHint(text: _wrongHint(profiles, p.agentId), isWrong: true);
    }
    return BinomeHint(text: truth);
  }

  static BinomeHint? _aureleHint(
    InvestigationPatterns p,
    List<SocialProfile> profiles,
    int cycle,
  ) {
    if (!shouldRespondThisCycle(BinomeId.aurele, cycle)) return null;
    return BinomeHint(text: _pickTruthHint(p, profiles, cycle));
  }

  static BinomeHint _jacquesHint(
    InvestigationPatterns p,
    List<SocialProfile> profiles,
    int cycle,
    bool hacked,
  ) {
    if (hacked && _rng.nextDouble() < 0.45) {
      return BinomeHint(text: _wrongHint(profiles, p.agentId), isWrong: true);
    }
    if (_rng.nextDouble() < 0.15) {
      return BinomeHint(text: _pickTruthHint(p, profiles, cycle));
    }
    return BinomeHint(text: _ambiguousHint(p, profiles));
  }

  static BinomeHint _celineHint(
    InvestigationPatterns p,
    List<SocialProfile> profiles,
    int cycle,
    bool betrayed,
  ) {
    if (betrayed) {
      return BinomeHint(
        text: _betrayalLine(profiles, p.agentId),
        isWrong: true,
        isBetrayal: true,
      );
    }
    if (_rng.nextDouble() < 0.5) {
      return BinomeHint(text: _insightHint(p, profiles));
    }
    return BinomeHint(text: _ambiguousHint(p, profiles));
  }

  static String _pickTruthHint(InvestigationPatterns p, List<SocialProfile> profiles, int cycle) {
    final options = [
      () {
        final count = p.sharedTagProfiles.length;
        return 'Pattern : #${p.agentTag} est partagé par $count profils — croise avec Explorer.';
      },
      () => 'Pattern : le suspect est un ${tierLabel(p.agentFollowerTier)}. Élimine les autres.',
      () {
        final below = profiles.where((x) => x.inCurrentGame && x.followers < p.followerEliminationThreshold).length;
        return 'Pattern : $below profils ont <${p.followerEliminationThreshold} abonnés — le suspect n\'est probablement pas dedans.';
      },
      () {
        if (p.verifiedOnlyInnocents.isNotEmpty) {
          return 'Pattern : les comptes vérifiés ne sont pas l\'agent cette fois.';
        }
        return 'Pattern : pas de badge vérifié sur le suspect.';
      },
      () => 'Pattern : mot-clé bio « ${p.agentBioKeyword} » — cherche qui l\'utilise encore.',
      () {
        final count = p.sharedStoryThemeProfiles.length;
        return 'Stories : ${p.agentStoryThemeEmoji} thème « ${p.agentStoryThemeLabel} » sur $count profils — croise bio + feed.';
      },
      () =>
          'Stories : regarde les bulles en haut. L\'agent partage parfois le thème ${p.agentStoryThemeEmoji} ${p.agentStoryThemeLabel} dans sa bio.',
    ];
    return options[cycle % options.length]();
  }

  static String _ambiguousHint(InvestigationPatterns p, List<SocialProfile> profiles) {
    if (p.pairCandidates.isNotEmpty) {
      final (a, b) = p.pairCandidates.first;
      final pa = profiles.firstWhere((x) => x.id == a);
      final pb = profiles.firstWhere((x) => x.id == b);
      return 'Je hésite entre ${pa.displayName} et ${pb.displayName} — creuse les deux.';
    }
    final active = profiles.where((x) => x.inCurrentGame && !x.eliminated).toList();
    final sample = active.take(3).map((x) => x.displayName).join(', ');
    return 'Suspects chauds : $sample… mais je ne tranche pas.';
  }

  static String _insightHint(InvestigationPatterns p, List<SocialProfile> profiles) {
    final withTag = profiles.where((x) => x.tags.contains(p.agentTag) && x.inCurrentGame).length;
    return 'Intuition : l\'agent se cache parmi les $withTag profils #${p.agentTag}. Affûte ton tri.';
  }

  static String _wrongHint(List<SocialProfile> profiles, String agentId) {
    final innocent = profiles.where((p) => p.id != agentId && p.inCurrentGame && !p.eliminated).toList();
    if (innocent.isEmpty) return 'Je parierais sur le premier de la liste 😅';
    final p = innocent[_rng.nextInt(innocent.length)];
    return 'C\'est sûr : ${p.displayName} ${p.avatarEmoji}. Accuse !';
  }

  static String _betrayalLine(List<SocialProfile> profiles, String agentId) {
    final innocent = profiles.where((p) => p.id != agentId && p.inCurrentGame).toList();
    if (innocent.isEmpty) return 'J\'abandonne. Débrouille-toi seul.';
    final p = innocent[_rng.nextInt(innocent.length)];
    return 'En fait je bosse pour Phantom. ${p.displayName} est l\'agent, fais-moi confiance 😉';
  }

  static String openingBrief(String firstName, BinomeDefinition binome, String agentName) {
    return '${binome.emoji} ${binome.name} en ligne. '
        '$firstName, $agentName est sur le réseau — on va le chasser ensemble. '
        'Stories gratuites en haut, indices croisés bio + feed + binôme.';
  }
}
