import 'dart:math';

/// Les 4 agents adverses — tirés au sort au lancement, révélés ensuite.
enum AgentArchetype { phantom, blood, spectre, drago }

class AgentArchetypeDef {
  const AgentArchetypeDef({
    required this.id,
    required this.name,
    required this.emoji,
    required this.perk,
    required this.perkShort,
  });

  final AgentArchetype id;
  final String name;
  final String emoji;
  final String perk;
  final String perkShort;

  static const all = [
    AgentArchetypeDef(
      id: AgentArchetype.phantom,
      name: 'Phantom',
      emoji: '🎭',
      perk: 'Peut te bloquer 1 tour (0 action)',
      perkShort: 'Blocage 1 tour',
    ),
    AgentArchetypeDef(
      id: AgentArchetype.blood,
      name: 'Blood',
      emoji: '🩸',
      perk: 'Peut enchaîner 2 tours d\'affilée (1× par partie)',
      perkShort: 'Double tour',
    ),
    AgentArchetypeDef(
      id: AgentArchetype.spectre,
      name: 'Spectre',
      emoji: '👻',
      perk: 'Peut voler 1 joker au hasard (1× par partie)',
      perkShort: 'Vol de joker',
    ),
    AgentArchetypeDef(
      id: AgentArchetype.drago,
      name: 'Drago',
      emoji: '🐉',
      perk: 'Peut retirer 15 s au chrono (1× par partie)',
      perkShort: '−15 s',
    ),
  ];

  static AgentArchetypeDef of(AgentArchetype id) => all.firstWhere((a) => a.id == id);

  static AgentArchetype random([Random? rng]) {
    final r = rng ?? Random();
    final values = AgentArchetype.values;
    return values[r.nextInt(values.length)];
  }
}

enum AgentSpecialKind { phantomLock, bloodDouble, spectreSteal, dragoTime }

class AgentSpecialAbility {
  const AgentSpecialAbility({required this.kind, required this.message});

  final AgentSpecialKind kind;
  final String message;
}

class AgentSpecialState {
  bool phantomLock = false;
  bool bloodDouble = false;
  bool spectreSteal = false;
  bool dragoTime = false;
}
