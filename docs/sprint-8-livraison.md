# Sprint 8 — Livraison

## Objectif

Le parcours livraison commence lorsqu’une commande avec livraison est prête en
boutique et se termine uniquement après validation du PIN client.

## Profil et offres

Un livreur doit être validé, disponible, en ligne et disposer de plus de 10 %
de batterie pour accepter une offre. Une seule mission active est autorisée
par défaut. Les offres comportent distance, rémunération et expiration.

## Mission

La mission suit les étapes :

```text
assigned → atPickup → pickedUp → delivering → delivered
```

Le code de récupération confirme la remise en boutique. Le PIN client confirme
la livraison. En démonstration, les codes sont respectivement `2468` et `1357`.
Ils sont hashés côté base dans le modèle connecté et ne doivent jamais être
stockés en clair dans l’application réelle.

## Position, batterie et réseau

La carte affiche la boutique, la destination et la position simulée. Pendant
une coupure réseau, les positions restent dans une file locale comptée par la
mission. Elles sont considérées synchronisées au retour du réseau.

À 20 % de batterie ou moins, l’interface indique un suivi GPS espacé. À 10 % ou
moins, le livreur devient indisponible pour de nouvelles offres. La confirmation
finale exige une connexion afin de préserver la cohérence serveur.

## Sécurité

Les politiques RLS limitent les missions et positions au livreur, au client de
la commande et à la boutique concernée. La position précise n’est insérable que
par le livreur affecté et tant que la mission est active.

## Fichiers importants

```text
lib/features/delivery/domain/
lib/features/delivery/data/
lib/features/delivery/application/
lib/features/delivery/presentation/courier_page.dart
supabase/migrations/202607300001_payments_merchant_delivery.sql
test/features/delivery/delivery_flow_test.dart
```

## Définition de terminé

- disponibilité, réseau et batterie filtrent l’acceptation ;
- une offre expirée est refusée ;
- la récupération exige le bon code ;
- la position est visible et tolère une coupure réseau ;
- la livraison hors ligne est bloquée ;
- le PIN correct termine la mission et la commande ;
- le parcours complet est vérifié de bout en bout.
