# Sprint 6 — Checkout et commandes

## Objectif

Le parcours client va maintenant du panier à une commande traçable :

1. choisir le retrait ou la livraison ;
2. sélectionner une adresse appartenant au compte ;
3. obtenir un devis serveur à durée limitée ;
4. réserver atomiquement le stock ;
5. créer une seule commande malgré les doubles validations ;
6. consulter l’historique, le détail et la chronologie ;
7. appliquer uniquement les transitions autorisées.

## Devis serveur

Le client envoie la version du panier, le mode de réception et éventuellement
l’adresse. `quote_checkout` recalcule :

```text
total = sous-total − réductions
        + frais de service
        + frais de livraison
```

Le devis contient les changements de prix ou de stock et expire après cinq
minutes. Il ne réserve encore aucun stock.

Le retrait ne demande pas d’adresse et ne facture pas la livraison. La
livraison exige une adresse appartenant à l’utilisateur connecté.

## Création idempotente et réservation

Lors de la confirmation, le contrôleur génère une clé d’idempotence et la
conserve pendant toutes les tentatives de la même validation.

La fonction `create_order_from_cart` :

1. retourne immédiatement la commande existante si la clé a déjà été utilisée ;
2. verrouille le devis, le panier et les variantes ;
3. refuse un devis expiré ou une version différente ;
4. vérifie une dernière fois prix et stock ;
5. crée la commande et ses instantanés de lignes ;
6. réserve le stock pendant quinze minutes ;
7. ajoute le premier événement de chronologie ;
8. marque le panier comme converti.

Les réservations expirées sont libérées par
`release_expired_stock_reservations`. Une transaction concurrente ne peut donc
pas faire passer le stock sous zéro.

## Instantanés de commande

Une ligne de commande conserve le nom du produit, la variante, le SKU, le prix
unitaire et la quantité. L’adresse est également copiée dans la commande.

Une modification ultérieure du catalogue ou du profil ne réécrit donc jamais
l’historique commercial.

## Machine à états

Le domaine et PostgreSQL partagent les transitions :

```text
draft
  → awaiting_payment
  → confirmed
  → accepted
  → preparing
  → ready_for_pickup
  → picked_up
  → delivering
  → delivered
```

Les sorties alternatives sont `cancelled`, `rejected`, `payment_failed` et
`refunded`.

Chaque transition exige la version attendue, vérifie l’acteur, incrémente la
version et ajoute un événement horodaté. Une transition invalide ou une version
périmée ne modifie pas la commande.

## Sécurité

Les politiques RLS limitent :

- paniers et devis à leur propriétaire ;
- commandes, lignes et chronologie au client ou aux membres de la boutique ;
- mutations critiques aux fonctions transactionnelles autorisées.

Le client ne peut annuler directement qu’avant l’acceptation. Les autres
transitions restent réservées à la boutique ou aux prochains parcours métier.

## Fichiers importants

```text
lib/features/orders/domain/
lib/features/orders/data/
lib/features/orders/application/
lib/features/orders/presentation/
supabase/migrations/202607290002_cart_orders.sql
supabase/tests/cart_orders_rls_contract.sql
test/features/orders/
```

## Définition de terminé

- retrait et livraison produisent des devis distincts ;
- la livraison impose une adresse valide ;
- deux confirmations rapides produisent une commande unique ;
- la réservation empêche le surstock et expire après quinze minutes ;
- l’historique et le détail restent consultables ;
- chaque changement d’état apparaît dans la chronologie ;
- version et transition invalides sont refusées sans mutation ;
- le parcours produit → panier → connexion → checkout → commande est testé.
