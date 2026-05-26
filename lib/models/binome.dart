/// Binômes disponibles — chaque partie en choisit un au démarrage.
enum BinomeId { didier, aurele, jacques, celine }

class BinomeDefinition {
  const BinomeDefinition({
    required this.id,
    required this.name,
    required this.emoji,
    required this.tagline,
    required this.pro,
    required this.con,
    required this.canBeHacked,
  });

  final BinomeId id;
  final String name;
  final String emoji;
  final String tagline;
  final String pro;
  final String con;
  final bool canBeHacked;

  static const all = [
    BinomeDefinition(
      id: BinomeId.didier,
      name: 'Didier',
      emoji: '⚡',
      tagline: 'Réactif, tire vite',
      pro: 'Répond à chaque cycle',
      con: 'Se trompe souvent (~35 %)',
      canBeHacked: false,
    ),
    BinomeDefinition(
      id: BinomeId.aurele,
      name: 'Aurèle',
      emoji: '🎯',
      tagline: 'Analytique, précise',
      pro: 'Ne se trompe jamais',
      con: 'Répond lentement (1 msg / 2 cycles)',
      canBeHacked: false,
    ),
    BinomeDefinition(
      id: BinomeId.jacques,
      name: 'Jacques',
      emoji: '⚖️',
      tagline: 'Équilibré, polyvalent',
      pro: 'Bon compromis vitesse / précision',
      con: 'Son canal peut être piraté',
      canBeHacked: true,
    ),
    BinomeDefinition(
      id: BinomeId.celine,
      name: 'Céline',
      emoji: '🦊',
      tagline: 'Intuitive, imprévisible',
      pro: 'Indices parfois très perspicaces',
      con: '50 % de chance de te trahir en cours de partie',
      canBeHacked: false,
    ),
  ];

  static BinomeDefinition of(BinomeId id) => all.firstWhere((b) => b.id == id);
}
