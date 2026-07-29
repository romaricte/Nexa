# Sprint 7 — Paiement simulé et commerçant

## Objectif

Le parcours d’achat ne s’arrête plus à la réservation. La commande passe par
un paiement simulé, puis entre dans une file commerçant réactive jusqu’à sa
préparation.

## Paiement simulé

Le simulateur propose trois réponses contrôlées :

- `success` capture le montant et confirme la commande ;
- `refused` refuse le paiement, échoue la commande et libère le stock ;
- `expired` reproduit un dépassement du délai et libère également le stock.

Chaque tentative possède une clé d’idempotence. Rejouer une tentative déjà
traitée retourne son résultat sans ajouter de paiement ni d’événement. Si la
réservation a réellement expiré, le serveur force le scénario `expired`.

## File commerçant

Une commande payée apparaît dans la file de la boutique. En mode Supabase, la
table `orders` est publiée sur Realtime ; en démonstration, un flux local émet
après chaque transition.

Le commerçant peut appliquer uniquement :

```text
confirmed → accepted|rejected
accepted → preparing
preparing → ready_for_pickup
```

La version de la commande reste obligatoire pour éviter qu’une tablette
ancienne écrase une décision plus récente.

## Stock minimal

L’écran distingue stock physique, stock réservé et stock disponible. Un
ajustement ne peut être ni négatif ni inférieur aux réservations actives.
Après paiement réussi, la réservation est capturée ; après refus ou expiration,
elle est libérée atomiquement.

## Fichiers importants

```text
lib/features/orders/domain/
lib/features/orders/data/
lib/features/orders/presentation/payment_page.dart
lib/features/orders/presentation/merchant_page.dart
supabase/migrations/202607300001_payments_merchant_delivery.sql
test/features/orders/order_repository_test.dart
```

## Définition de terminé

- les trois scénarios de paiement produisent les états attendus ;
- une tentative rejouée ne crée aucun doublon ;
- la file reflète les commandes payées ;
- acceptation, refus, préparation et commande prête sont contrôlés ;
- le stock ne passe jamais sous la quantité réservée ;
- le test widget couvre produit, panier, checkout, paiement et confirmation.
