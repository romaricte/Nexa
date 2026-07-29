# Nexa

Nexa est une marketplace locale construite comme projet d'apprentissage Flutter
avancé. Le dépôt évolue sprint par sprint en privilégiant une architecture
maintenable, testable et multi-plateforme.

## État actuel

Les Sprints 1 à 8 fournissent :

- une architecture `app/core/design_system/features` ;
- Riverpod et sa génération de code ;
- `go_router` avec navigation adaptative ;
- les environnements développement, staging et production ;
- les thèmes clair, sombre et système ;
- les premiers composants du design system ;
- la journalisation et la capture d'erreurs ;
- les états chargement, vide et erreur ;
- des tests unitaires, widgets et golden.
- une authentification email/mot de passe ;
- des routes protégées ;
- un profil, une photo et plusieurs adresses ;
- un mode Supabase et un mode local de démonstration ;
- les migrations et politiques RLS initiales.
- une liste de boutiques et des catalogues par catégorie ;
- des produits séparés de leurs variantes, prix et stocks ;
- une pagination qui conserve les pages déjà chargées ;
- un cache SQLite Drift avec repli hors-ligne explicite ;
- les politiques RLS du catalogue et les index associés.
- une recherche anti-rebond protégée contre les réponses en retard ;
- des filtres, tris et une pagination infinie ;
- un historique local dédupliqué et effaçable ;
- des favoris persistants accessibles depuis la recherche et les produits.
- un panier mono-boutique persistant avec quantités et synchronisation ;
- des conflits de version, de prix et de stock rendus explicites ;
- un checkout avec retrait, livraison, adresses et devis serveur ;
- des commandes idempotentes avec réservation temporaire du stock ;
- un historique détaillé et une chronologie pilotée par machine à états.
- un paiement simulé avec succès, refus et expiration ;
- une file commerçant temps réel, la préparation et un stock ajustable ;
- un profil livreur, des offres expirantes et une mission guidée ;
- une carte de suivi, un PIN de livraison et les modes batterie/réseau dégradés.

Le détail pédagogique est dans
[`docs/sprint-1-fondation.md`](docs/sprint-1-fondation.md) et
[`docs/sprint-2-identite-profil.md`](docs/sprint-2-identite-profil.md), puis
[`docs/sprint-3-catalogue.md`](docs/sprint-3-catalogue.md) et
[`docs/sprint-4-recherche-favoris.md`](docs/sprint-4-recherche-favoris.md),
[`docs/sprint-5-panier.md`](docs/sprint-5-panier.md) et
[`docs/sprint-6-checkout-commandes.md`](docs/sprint-6-checkout-commandes.md),
[`docs/sprint-7-paiement-commercant.md`](docs/sprint-7-paiement-commercant.md)
et [`docs/sprint-8-livraison.md`](docs/sprint-8-livraison.md).

## Lancer Nexa

iOS est la plateforme prioritaire.

```sh
flutter run -t lib/main_development.dart -d ios
```

Sans clés Supabase, ce lancement active le mode local de démonstration.

Avec Supabase :

```sh
flutter run \
  -t lib/main_development.dart \
  --dart-define-from-file=config/development.local.json \
  -d ios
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
