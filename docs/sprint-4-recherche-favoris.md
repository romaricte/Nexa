# Sprint 4 — Recherche et favoris

## Objectif

Ce sprint rend le catalogue directement explorable :

1. rechercher un produit ou une boutique sans déclencher une requête à chaque
   caractère ;
2. filtrer par boutique et disponibilité ;
3. trier par pertinence, prix ou note ;
4. charger automatiquement la suite des résultats ;
5. retrouver les recherches récentes ;
6. ajouter ou retirer un produit des favoris depuis la recherche ou sa fiche.

L’historique et les favoris sont locaux. Ils fonctionnent donc sans compte et
restent lisibles hors connexion.

## Cours 1 — L’anti-rebond réduit le bruit

Le contrôleur attend 350 ms après la dernière frappe avant de lancer la
recherche. Trois caractères saisis rapidement produisent une seule opération,
portant la requête finale.

La validation exige au moins deux caractères. Cette règle évite les recherches
très larges et laisse l’écran d’accueil afficher l’historique et les favoris.

## Cours 2 — Une réponse tardive ne doit pas gagner

L’anti-rebond ne suffit pas à garantir l’ordre des réponses :

```text
« café » démarre ──────────────── termine
« chargeur » démarre ── termine
```

Sans protection, le résultat de « café » remplacerait « chargeur ». Le
contrôleur attribue donc une version croissante à chaque opération. Une réponse
n’est appliquée que si sa version, sa requête, ses filtres et son tri sont
toujours courants.

Les tests reproduisent volontairement ce désordre en terminant la seconde
recherche avant la première.

## Cours 3 — Un index construit depuis le catalogue

`CatalogSearchRepository` construit un index de produits avec leur boutique en
s’appuyant sur le contrat `CatalogRepository`. Ce choix apporte trois bénéfices
au MVP :

- le mode Supabase et le mode démonstration suivent exactement le même contrat ;
- le cache hors-ligne du Sprint 3 reste la source de repli ;
- la recherche ne dépend pas de Flutter, des widgets ou de Riverpod.

L’index est adapté au volume de démonstration de Nexa. À plus grande échelle,
le contrat pourra être conservé et son implémentation remplacée par une
recherche serveur paginée ou un moteur dédié, sans modifier l’interface.

## Cours 4 — Filtres, tri et pagination composables

`ProductSearchFilters` regroupe la boutique choisie et la disponibilité.
`ProductSearchSort` expose les tris autorisés. Ces valeurs font partie de la
requête logique et sont contrôlées avant d’accepter une réponse.

La première page contient dix éléments. Lorsque la liste approche de sa fin,
le contrôleur demande la page suivante. Il bloque les appels concurrents et
conserve les éléments déjà visibles si cette page échoue.

## Cours 5 — Historique et favoris persistants

Les préférences de recherche sont sérialisées dans la base Drift existante :

```text
search:preferences:v1
├── history: huit recherches maximum
└── favoriteProductIds: ensemble sans doublon
```

Une recherche déjà présente remonte en tête au lieu d’être dupliquée. Un
favori est identifié par l’identifiant stable du produit, puis résolu depuis
le catalogue au moment de l’affichage.

Le suffixe `v1` permet de faire évoluer la représentation plus tard sans
confondre les formats.

## États d’interface

L’écran couvre :

- aucune recherche ;
- requête trop courte ;
- chargement initial ;
- absence de résultat ;
- erreur avec nouvelle tentative ;
- résultats et nombre total ;
- chargement ou échec de la page suivante ;
- historique vide ou renseigné ;
- favoris vides, chargés ou indisponibles.

## Fichiers importants

```text
lib/features/search/domain/
lib/features/search/data/
lib/features/search/application/
lib/features/search/presentation/
test/features/search/
```

## Définition de terminé

- une saisie rapide déclenche une seule recherche après 350 ms ;
- une ancienne réponse ne remplace jamais une recherche plus récente ;
- les produits sont filtrables et triables ;
- la suite se charge à l’approche du bas de la liste ;
- l’historique local est limité, dédupliqué et effaçable ;
- un favori peut être modifié depuis la recherche et le détail produit ;
- les favoris sont retrouvés au prochain lancement ;
- l’analyse statique et tous les tests Flutter passent.
