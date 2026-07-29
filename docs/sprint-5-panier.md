# Sprint 5 — Panier

## Objectif

Le panier relie désormais le catalogue au parcours d’achat :

1. choisir une variante et une quantité depuis le produit ;
2. conserver un seul magasin par panier ;
3. modifier ou retirer les lignes ;
4. calculer un total prévisionnel en entiers XAF ;
5. retrouver le panier après un redémarrage ;
6. synchroniser les mutations locales avec Supabase ;
7. rendre visibles les conflits de version, prix et stock.

## Panier mono-boutique

Le domaine refuse l’ajout d’un produit d’une deuxième boutique. L’interface
présente alors deux décisions explicites :

- conserver le panier actuel ;
- le vider puis ajouter le nouveau produit.

Le changement n’est jamais appliqué silencieusement.

## Persistance et synchronisation

Le panier complet est sérialisé dans la base Drift sous la clé
`cart:current:v1`. Les lignes conservent le produit, la variante, la quantité
et le prix observé lors de l’ajout.

Lorsque l’utilisateur est connecté avec Supabase :

```text
mutation
  → écriture locale immédiate
  → statut « à synchroniser »
  → fonction SQL sync_cart
  → panier canonique et version serveur
```

Une coupure réseau ne détruit pas le panier. La mutation reste locale avec un
statut visible et sera rejouée lors d’une synchronisation ultérieure.

`sync_cart` verrouille le panier distant, contrôle sa version, vérifie que
toutes les variantes appartiennent à la même boutique, puis remplace les lignes
dans une transaction.

## Calcul prévisionnel

Tous les montants utilisent des entiers :

```text
sous-total = somme(prix unitaire × quantité)
frais de service estimés = 5 % du sous-total
total prévisionnel = sous-total − réduction + frais de service
```

Les frais de livraison sont ajoutés au checkout, une fois le mode de réception
connu. Le calcul du panier reste une estimation ; le serveur recalcule les
montants finaux.

## Conflits

La revalidation compare chaque ligne au catalogue actuel :

- prix différent du prix observé ;
- quantité supérieure au stock disponible ;
- variante ou produit devenu indisponible ;
- version distante plus récente.

Un conflit bloque le checkout et conserve les données visibles afin que
l’utilisateur comprenne le changement.

## Fichiers importants

```text
lib/features/cart/domain/
lib/features/cart/data/
lib/features/cart/application/
lib/features/cart/presentation/
test/features/cart/
```

## Définition de terminé

- le panier ne mélange jamais deux boutiques sans décision explicite ;
- les quantités respectent le stock connu ;
- les totaux n’utilisent aucun nombre flottant ;
- le panier survit au redémarrage ;
- la synchronisation expose ses états local, en attente, synchronisé et conflit ;
- le checkout est bloqué tant qu’un conflit subsiste.
