# Sprint 3 — Boutiques et catalogue

## Objectif

Ce sprint transforme l’accueil technique en premier parcours métier :

1. consulter les boutiques actives ;
2. ouvrir une boutique ;
3. filtrer son catalogue par catégorie ;
4. charger les produits page par page ;
5. consulter les variantes, prix et stocks ;
6. revoir les dernières données lorsque le réseau échoue.

Le panier reste volontairement hors périmètre. Il sera construit au Sprint 5,
après la recherche et les favoris.

## Cours 1 — Produit et variante ne sont pas la même chose

Un `Product` porte l’identité commerciale commune : nom, description, image,
catégorie et boutique. Une `ProductVariant` porte ce qui change lors du choix
du client : taille, couleur, format, SKU, prix et stock.

Exemple :

```text
Produit : Café du Moungo
├── Variante 250 g — 3 500 XAF — 18 en stock
└── Variante 500 g — 6 500 XAF — 7 en stock
```

Mettre le prix et le stock directement sur le produit fonctionnerait pour une
démonstration, mais casserait dès la deuxième variante. Le domaine expose donc
`minimumPriceMinor`, `availableVariants` et `isAvailable`.

Les montants sont stockés comme des entiers (`price_minor`). Pour XAF, qui n’a
pas de subdivision utilisée dans Nexa, `12 500` représente directement
12 500 XAF. Cette règle évite les imprécisions des nombres flottants.

## Cours 2 — Les couches et leurs responsabilités

```text
Interface Flutter
      ↓ observe
Contrôleurs Riverpod
      ↓ dépend de
Contrat CatalogRepository
      ↓ implémenté par
OfflineFirstCatalogRepository
      ├── source distante Supabase ou démonstration
      └── cache SQLite Drift
```

- Le domaine ignore Supabase, Drift et Flutter.
- La source distante sait convertir les lignes d’API en objets métier.
- le cache sait sérialiser et conserver des instantanés.
- le repository choisit la source et applique la politique hors-ligne.
- Riverpod traduit les opérations en états observables par l’interface.

Cette inversion de dépendances permet de remplacer Supabase ou SQLite sans
réécrire les règles métier et les écrans.

## Cours 3 — Pourquoi un cache d’instantanés

Le cache Drift contient une clé, une charge JSON et une date. Une clé décrit
exactement la requête :

```text
shops
categories:shop-saveurs
products:shop-saveurs:cat-frais:0:10
product:product-plantain
```

Cette approche mémorise la réponse d’une requête. Elle est simple, déterministe
et adaptée à un catalogue surtout lu. Un cache relationnel entièrement
normalisé serait préférable si l’application devait effectuer beaucoup de
recherches locales ou modifier le catalogue hors-ligne.

La stratégie actuelle :

- boutiques : cache frais pendant 30 minutes, puis actualisation ;
- catégories, pages et détails : tentative réseau, écriture du cache ;
- échec réseau : réponse locale marquée `isStale: true` ;
- absence simultanée de réseau et de cache : erreur visible avec nouvelle
  tentative.

Une application senior distingue donc trois notions :

- la source (`remote`, `cache`, `demo`) ;
- la fraîcheur ;
- la disponibilité.

## Cours 4 — Pagination et concurrence

Supabase applique une limite de résultats et expose `range(from, to)`. Nexa
envoie donc `offset` et `limit`, puis calcule `hasMore`.

Le contrôleur Riverpod conserve :

- les produits déjà affichés ;
- la catégorie choisie ;
- `hasMore` ;
- un chargement séparé pour la page suivante ;
- une erreur de pagination qui ne détruit pas la première page.

Cette dernière règle améliore fortement l’expérience : si la page 2 échoue, la
page 1 reste consultable.

La pagination par décalage est lisible et suffisante pour le MVP. Pour un très
grand catalogue fréquemment modifié, une pagination par curseur serait plus
stable : elle éviterait les doublons ou omissions lorsque des lignes sont
insérées entre deux requêtes.

## Cours 5 — RLS et confiance

L’application cliente n’est jamais une frontière de sécurité. Masquer un bouton
ne protège pas la base.

La migration Supabase applique donc :

- lecture publique uniquement pour les boutiques et produits actifs ;
- gestion réservée aux membres de la boutique ;
- vérification qu’une catégorie appartient à la même boutique que le produit ;
- prix positif, stock positif et SKU unique ;
- index alignés sur les filtres et tris du catalogue.

La fonction `is_shop_member` centralise le contrôle d’appartenance. Elle évite
de dupliquer une sous-requête complexe dans chaque politique.

## Cours 6 — États d’interface

Un catalogue robuste ne dessine pas seulement le cas heureux :

- chargement initial ;
- catalogue vide ;
- erreur et bouton de nouvelle tentative ;
- données hors-ligne ;
- catégorie vide ;
- chargement de la page suivante ;
- échec de la page suivante ;
- produit sans variante disponible ;
- image distante invalide avec illustration de repli.

Les écrans utilisent les mêmes composants d’état et les mêmes tokens que les
sprints précédents. Sur une largeur étendue, les cartes passent à trois
colonnes ; sur iPhone, elles restent en une colonne lisible.

## Choix de versions

Drift `2.32.1` est épinglé volontairement. Au moment de ce sprint, la dernière
version de `drift_dev` exige une version d’`analyzer` incompatible avec la
génération Riverpod déjà utilisée par Nexa. Une équipe senior préfère une chaîne
compatible et reproductible à une mise à jour forcée de tous les générateurs.

## Fichiers importants

```text
lib/features/catalog/domain/
lib/features/catalog/data/
lib/features/catalog/application/
lib/features/catalog/presentation/
supabase/migrations/202607290001_catalog.sql
supabase/tests/catalog_rls_contract.sql
test/features/catalog/
```

## Exercices

1. Ajouter une variante 500 g au café et vérifier le prix minimum.
2. Passer la taille de page de 10 à 1 pour observer la pagination.
3. Faire échouer la source distante après une première lecture et observer le
   badge hors-ligne.
4. Ajouter un champ `compareAtPriceMinor` pour afficher un prix barré sans
   utiliser de nombre flottant.
5. Remplacer la pagination par décalage par un curseur `(name, id)`.

## Définition de terminé

- les boutiques actives sont consultables ;
- les catégories filtrent correctement les produits ;
- le détail expose prix et stock par variante ;
- le catalogue fonctionne avec Supabase ou les données de démonstration ;
- les réponses réussies sont mises en cache ;
- le repli hors-ligne est explicite ;
- les politiques RLS séparent lecture publique et gestion marchande ;
- l’analyse statique, les tests et la compilation iOS passent.
