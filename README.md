# Nexa

Nexa est une marketplace locale construite comme projet d'apprentissage Flutter
avancé. Le dépôt évolue sprint par sprint en privilégiant une architecture
maintenable, testable et multi-plateforme.

## État actuel

Le Sprint 1 fournit :

- une architecture `app/core/design_system/features` ;
- Riverpod et sa génération de code ;
- `go_router` avec navigation adaptative ;
- les environnements développement, staging et production ;
- les thèmes clair, sombre et système ;
- les premiers composants du design system ;
- la journalisation et la capture d'erreurs ;
- les états chargement, vide et erreur ;
- des tests unitaires, widgets et golden.

Le détail pédagogique est dans
[`docs/sprint-1-fondation.md`](docs/sprint-1-fondation.md).

## Lancer Nexa

iOS est la plateforme prioritaire.

```sh
flutter run -t lib/main_development.dart -d ios
```

Autres environnements :

```sh
flutter run -t lib/main_staging.dart
flutter run -t lib/main_production.dart
```

L'entrée générique accepte aussi une constante de compilation :

```sh
flutter run -t lib/main.dart --dart-define=APP_ENV=development
```

## Qualité

```sh
flutter analyze
flutter test
flutter pub run build_runner build
```

Pour régénérer volontairement les références visuelles :

```sh
flutter test --update-goldens test/design_system/design_system_golden_test.dart
```
