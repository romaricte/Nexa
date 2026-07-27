# Sprint 1 — Fondation et design system

Statut : implémenté  
Plateforme prioritaire : iOS

## Objectif

Créer un socle assez stable pour que les fonctionnalités métier des sprints
suivants puissent être ajoutées sans reconstruire l'application à chaque fois.

Le Sprint 1 ne connecte encore ni authentification, ni catalogue, ni backend.
Les écrans actuels servent de shell produit et de banc de vérification du design
system.

## Architecture obtenue

```text
lib/
  app/
    config/        configuration de l'application
    router/        routes et navigation
    theme/         thèmes et état d'apparence
  core/
    error/         erreurs et rapport d'incident
    logging/       journalisation structurée
    presentation/  états et structures d'écran transversaux
    usecases/      abstractions de domaine existantes
  design_system/
    components/    composants réutilisables
    theme/         couleurs sémantiques
    tokens/        espacements, rayons et breakpoints
  features/
    home/
    search/
    orders/
    profile/
```

### Règle de dépendance

Une fonctionnalité peut utiliser `core` et `design_system`. Elle ne doit pas
accéder aux fichiers internes d'une autre fonctionnalité. Les éléments partagés
ne remontent dans `core` ou `design_system` que lorsqu'ils ont réellement
plusieurs consommateurs.

Cette règle évite deux excès :

- un dossier global rempli de composants spécifiques à une seule feature ;
- des features tellement isolées qu'elles dupliquent toutes les mêmes outils.

## Environnements

Trois configurations existent :

| Environnement | Entrée | Logs détaillés |
|---|---|---|
| développement | `lib/main_development.dart` | oui |
| staging | `lib/main_staging.dart` | oui |
| production | `lib/main_production.dart` | non |

`lib/main.dart` choisit aussi l'environnement grâce à `APP_ENV`.

Les URL utilisent volontairement le domaine réservé `.invalid` tant que le
backend du projet n'existe pas. Aucun écran ne doit essayer de s'y connecter
pendant le Sprint 1.

## Démarrage contrôlé

`bootstrap.dart` est responsable des opérations qui doivent exister avant
l'interface :

1. initialisation Flutter ;
2. création du logger ;
3. interception des erreurs Flutter ;
4. interception des erreurs plateforme ;
5. interception des erreurs asynchrones ;
6. injection de la configuration et du logger dans Riverpod ;
7. démarrage de `NexaApp`.

Le fichier `main.dart` reste volontairement minuscule. Cette séparation facilite
les tests et permet aux différentes entrées d'utiliser exactement la même
séquence de démarrage.

## Gestion d'état

Riverpod est utilisé comme graphe de dépendances et gestionnaire d'état.

- `Provider` expose les dépendances stables comme `AppConfig` et `AppLogger`.
- `Notifier` généré gère un état synchrone modifiable, comme `ThemeMode`.
- `AsyncNotifier` sera utilisé lorsque l'état dépendra d'une initialisation ou
  d'une mutation distante.
- `StreamProvider` sera réservé aux flux temps réel.
- l'état purement visuel et local reste dans le widget.

Le premier provider généré est `themeControllerProvider`. Le fichier
`theme_controller.g.dart` est généré et ne doit pas être édité manuellement.

## Navigation

`go_router` utilise un `StatefulShellRoute.indexedStack`.

Cette structure conserve l'état de chaque branche principale :

- accueil ;
- recherche ;
- commandes ;
- profil.

Sous 720 px, l'application affiche une barre inférieure. À partir de 720 px,
elle utilise un rail. Le rail devient étendu à partir de 1 200 px.

Les breakpoints appartiennent au design system. Les features ne doivent pas
inventer leurs propres valeurs sans justification.

## Design system

### Tokens

- espacements ;
- rayons de bordure ;
- breakpoints.

### Couleurs

`ColorScheme.fromSeed` produit les palettes Material 3. Une extension de thème
ajoute les couleurs sémantiques :

- succès ;
- avertissement ;
- information.

Le terme sémantique est important : une feature demande une couleur de succès,
elle ne demande pas « du vert ». Le thème reste donc libre de choisir une
couleur accessible.

### Composants initiaux

- `NexaButton` ;
- `NexaCard` ;
- `NexaStatusBadge` ;
- `NexaPageScaffold` ;
- `NexaLoadingView` ;
- `NexaEmptyView` ;
- `NexaErrorView` ;
- `AsyncValueView`.

Un composant n'est ajouté au design system que s'il porte une règle visuelle ou
comportementale partagée. Un simple alias sans valeur ajoutée est évité.

## Erreurs et observabilité

`AppException` représente les erreurs techniques ou métier attendues.

Les erreurs non gérées sont capturées aux frontières de Flutter, de la
plateforme et des zones asynchrones. `ErrorReporter` fournit un point
d'extension pour brancher ultérieurement un service comme Sentry sans modifier
les features.

Les journaux acceptent un contexte structuré. Ils ne devront jamais recevoir de
mot de passe, jeton, PIN, donnée bancaire ou position précise.

## Qualité

L'analyse active les casts, l'inférence et les types bruts stricts.

La suite de tests couvre :

- la résolution des environnements ;
- le changement de thème ;
- le comportement des boutons ;
- les états chargement, vide et erreur ;
- la navigation compacte ;
- la navigation sur grand écran ;
- les références visuelles clair et sombre.

## Definition of Done du Sprint 1

- [x] structure feature-first ;
- [x] trois environnements ;
- [x] Riverpod et génération de code ;
- [x] navigation déclarative ;
- [x] navigation adaptative ;
- [x] thème clair, sombre et système ;
- [x] tokens et composants fondamentaux ;
- [x] états chargement, vide et erreur ;
- [x] journalisation et capture d'erreurs ;
- [x] analyse stricte sans erreur ;
- [x] tests unitaires et widgets ;
- [x] tests golden clair et sombre ;
- [x] compilation de l'application de développement pour simulateur iOS.
- [ ] validation visuelle et interactive dans un simulateur iOS ouvert.

La compilation iOS produit correctement `Runner.app`. La dernière case demande
encore une session interactive dans le simulateur afin de contrôler les gestes,
les tailles de texte et les rotations. L'identifiant Apple reste temporairement
`com.example.test` jusqu'au choix du domaine d'organisation utilisé pour la
signature et la distribution.

## Exercices senior à faire sur ce socle

1. Expliquer pourquoi `AppConfig` est injecté au lieu d'être lu partout comme
   une variable globale.
2. Ajouter un quatrième environnement sans modifier `NexaApp`.
3. Écrire un test prouvant que le logger de production ignore `debug`.
4. Expliquer pourquoi une notification temps réel future ne devra jamais être
   considérée comme l'unique source de vérité.
5. Mesurer quels widgets se reconstruisent lors du changement de thème.
