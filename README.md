# Phantom Social

**Qui est l'agent ?** — Jeu mobile Flutter natif, 100 % local, sans IA cloud.

Tu navigues dans une fausse app social (feed, explore, DMs). Un profil est l'agent IA. Enquête, élimine des suspects, accuse — comme « Qui est-ce ? » en interactif.

## Stack

- **Flutter** (Android, iOS, Web)
- **Provider** — état du jeu
- **Algo local** — génération réseau + agent adversarial

## Lancer

```bash
cd phantom_social
flutter pub get
flutter run
```

## Gameplay

1. Choisis un réseau (Campus, Ville, Gaming, Pro)
2. Explore Feed / Explorer / DMs
3. Chaque action consomme 1 coup (2 par tour, puis l'agent réagit)
4. L'agent : change des bios, poste des leurres, envoie des DMs, provoque
5. **Accuser** le bon profil = victoire | 3 erreurs ou timer = défaite

## Publication App Store

- Aucune clé API
- Offline
- Pas de backend requis

## Structure

```
lib/
├── controllers/game_controller.dart
├── models/game_models.dart
├── services/world_generator.dart
├── services/agent_brain.dart
├── screens/
└── widgets/
```
