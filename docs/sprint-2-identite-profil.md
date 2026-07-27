# Sprint 2 — Identité et profil

Statut : implémentation terminée, validation backend distante à effectuer  
Plateforme prioritaire : iOS

## Objectif

Permettre à un utilisateur de créer et restaurer une session, protéger les
écrans privés, gérer son profil, choisir une photo et enregistrer ses adresses.

## Architecture

Le Sprint 2 applique une frontière de repository :

```text
Présentation
    ↓
Controllers Riverpod
    ↓
Interfaces du domaine
    ↓
Demo repositories | Supabase repositories
```

La présentation ne connaît pas Supabase. Cette séparation rend possibles :

- les tests sans réseau ;
- le mode de démonstration local ;
- un changement de backend limité à la couche données ;
- la traduction des erreurs techniques en messages produit.

## Mode local de démonstration

Sans configuration Supabase, Nexa utilise automatiquement les repositories
locaux.

Pour se connecter :

- utiliser une adresse ayant une forme valide ;
- utiliser un mot de passe d'au moins huit caractères.

Le mode local ne persiste pas la session après l'arrêt complet de
l'application. La persistance réelle est fournie par le client Supabase.

## Configuration Supabase

Copier le modèle sans le placer directement dans le dépôt :

```sh
cp config/app_env.example.json config/development.local.json
```

Renseigner :

```json
{
  "APP_ENV": "development",
  "SUPABASE_URL": "https://your-project.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "your-publishable-key"
}
```

Lancer iOS :

```sh
flutter run \
  -t lib/main_development.dart \
  --dart-define-from-file=config/development.local.json \
  -d ios
```

La clé publiable peut être distribuée dans l'application. Les clés secrètes ou
`service_role` ne doivent jamais être intégrées au client Flutter.

## Authentification

Fonctionnalités implémentées :

- création de compte email/mot de passe ;
- prise en charge de la confirmation d'email ;
- connexion et déconnexion ;
- restauration de session par Supabase ;
- réinitialisation du mot de passe ;
- affichage/masquage du mot de passe ;
- validation des formulaires ;
- messages d'erreur utilisateur ;
- autofill iOS ;
- redirection vers la destination demandée.

## Routes protégées

Les routes publiques sont :

- accueil ;
- recherche ;
- connexion ;
- inscription ;
- mot de passe oublié.

Les routes protégées du Sprint 2 sont :

- commandes ;
- profil.

Quand un visiteur ouvre une route protégée, le routeur conserve la destination
dans le paramètre `from`. Après connexion, il revient sur cette destination.

Le contrôle du routeur améliore l'expérience, mais la vraie sécurité reste
obligatoirement côté serveur avec RLS.

## Profil

Le profil permet :

- d'afficher le nom, l'email et le téléphone ;
- de modifier le nom et le téléphone ;
- de choisir une photo depuis la photothèque ;
- de prendre une photo ;
- de limiter l'image à 5 Mo ;
- d'utiliser JPEG ou PNG ;
- de gérer plusieurs adresses ;
- de choisir une adresse par défaut ;
- de supprimer une adresse ;
- de choisir le thème.

## Sécurité Supabase

La migration
`supabase/migrations/202607270001_profiles_addresses.sql` crée :

- `profiles` ;
- `addresses` ;
- le profil automatique après inscription ;
- la fonction transactionnelle `create_user_address` ;
- le bucket public `avatars` ;
- les politiques RLS pour les profils et adresses ;
- les politiques d'écriture des avatars dans le dossier de l'utilisateur.

Règles principales :

- un utilisateur ne lit et ne modifie que son profil ;
- un utilisateur ne lit et ne modifie que ses adresses ;
- une seule adresse par défaut est autorisée ;
- un avatar ne peut être écrit que sous `{userId}/...` ;
- l'application ne possède jamais de clé `service_role`.

Le fichier `supabase/tests/rls_contract.sql` vérifie que RLS, les politiques et
la fonction métier existent après migration.

## Tests

La suite couvre maintenant :

- validation de la configuration Supabase ;
- inscription, session observable et déconnexion locales ;
- refus d'un mot de passe faible ;
- mise à jour du profil local ;
- création, unicité et suppression des adresses ;
- redirection d'une route protégée ;
- connexion par l'interface ;
- déconnexion et retour à l'écran de connexion ;
- tous les tests du Sprint 1.

## Definition of Done

- [x] domaine d'authentification indépendant du fournisseur ;
- [x] repository Supabase ;
- [x] repository local de démonstration ;
- [x] inscription, connexion et déconnexion ;
- [x] réinitialisation du mot de passe ;
- [x] session Supabase restaurable ;
- [x] routes protégées ;
- [x] profil modifiable ;
- [x] photo caméra ou galerie ;
- [x] adresses multiples ;
- [x] migration et politiques RLS ;
- [x] contrat automatisable de sécurité SQL ;
- [x] analyse statique sans problème ;
- [x] tests Flutter automatisés ;
- [ ] migration exécutée sur un projet Supabase réel ;
- [ ] tests RLS exécutés contre la base locale ou distante ;
- [ ] validation interactive sur simulateur iOS.

Les trois dernières cases dépendent d'un projet Supabase configuré et d'une
session de simulateur interactive.

## Notions senior à retenir

1. Une redirection Flutter n'est pas une autorisation.
2. Le serveur reste responsable des permissions et de la validation finale.
3. Une clé publiable n'est pas une clé secrète, mais elle ne remplace pas RLS.
4. Les DTO Supabase ne doivent pas traverser la couche données.
5. Un repository de démonstration est utile uniquement s'il respecte le même
   contrat et les mêmes invariants essentiels que la version distante.
