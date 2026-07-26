# Nexa — Dossier de conception avant développement

Version 1.1 — 26 juillet 2026  
Statut : cadrage validé, prêt pour la préparation du Sprint 1

## 1. Périmètre et hypothèses

Nexa est une marketplace locale qui met en relation quatre rôles :

- client ;
- commerçant ;
- livreur ;
- administrateur.

Le produit cible couvre le parcours complet d'une commande, depuis la découverte d'un produit jusqu'à sa livraison. Le MVP interne s'arrête à « prête pour récupération » et utilise un paiement simulé afin de valider correctement les états métier avant d'introduire la livraison complète et un prestataire financier réel.

Hypothèses de cadrage :

- une commande appartient à une seule boutique ;
- le panier est limité à une seule boutique dans le MVP ;
- la devise initiale est le franc CFA d'Afrique centrale (`XAF`) ;
- le stock est géré par variante de produit ;
- une adresse de livraison doit appartenir à la zone de service de la boutique ;
- le prix, les taxes et les frais sont figés dans la commande au moment de sa confirmation ;
- le client peut utiliser l'application sans compte pour consulter le catalogue, mais doit être connecté pour commander ;
- le français est la langue initiale et l'anglais est prévu dès la conception ;
- le paiement reste simulé jusqu'au jalon MVP interne ;
- le lancement priorise iOS, puis Android et enfin le Web adaptatif ;
- les quatre rôles restent réunis dans le produit Nexa, avec des espaces adaptés ;
- le MVP interne s'arrête à l'état « prête pour récupération » ; le parcours de livraison complet commence au Sprint 8 ;
- le commerçant et l'administrateur disposent d'interfaces adaptées aux grands écrans.

## 2. Personas

### P1 — Amina, cliente pressée

- Âge : 29 ans.
- Contexte : salariée, utilise principalement un téléphone Android et un réseau mobile irrégulier.
- Objectifs : trouver rapidement un produit disponible, connaître le prix total avant de payer, suivre la livraison.
- Frustrations : catalogue lent, frais cachés, statut de commande imprécis, perte du panier.
- Besoins : recherche rapide, panier persistant, mode réseau dégradé, notifications utiles, historique clair.
- Indicateur de réussite : terminer une commande courante en moins de trois minutes après avoir trouvé le produit.

### P2 — Serge, commerçant

- Âge : 41 ans.
- Contexte : gère une boutique et utilise une tablette à la caisse.
- Objectifs : publier son catalogue, éviter les ventes sans stock, traiter les commandes sans ralentir son activité.
- Frustrations : doubles saisies, alertes manquées, tableaux de bord compliqués.
- Besoins : gestion simple des variantes, alertes visibles, acceptation rapide des commandes, statistiques compréhensibles.
- Indicateur de réussite : traiter une nouvelle commande en moins de deux minutes.

### P3 — Junior, livreur

- Âge : 24 ans.
- Contexte : travaille en mobilité, batterie et connexion limitées.
- Objectifs : recevoir des missions cohérentes, trouver rapidement les adresses, prouver la livraison et suivre ses gains.
- Frustrations : positions GPS imprécises, missions trop éloignées, application énergivore.
- Besoins : carte lisible, reprise après coupure réseau, code PIN de livraison, historique des missions.
- Indicateur de réussite : accomplir une mission sans appeler le support pour connaître les étapes.

### P4 — Mireille, administratrice

- Âge : 35 ans.
- Contexte : supervise l'activité depuis un ordinateur.
- Objectifs : valider les professionnels, résoudre les litiges et détecter les anomalies.
- Frustrations : manque de traçabilité, actions irréversibles, recherche lente.
- Besoins : filtres, journal d'audit, rôles précis, historique des changements, actions sensibles confirmées.
- Indicateur de réussite : reconstituer l'historique d'une commande ou d'un litige en moins de cinq minutes.

## 3. Parcours utilisateurs

### 3.1 Visiteur vers première commande

1. Le visiteur ouvre l'application.
2. Il autorise ou refuse la localisation.
3. Il choisit une zone manuellement si nécessaire.
4. Il consulte les boutiques ouvertes et les produits disponibles.
5. Il recherche ou filtre un produit.
6. Il consulte le détail et sélectionne une variante.
7. Il ajoute le produit au panier.
8. Il se connecte ou crée un compte au moment de continuer.
9. Il choisit une adresse et un mode de réception.
10. Le système recalcule stock, prix et frais.
11. Il confirme le paiement simulé.
12. Il reçoit la confirmation et suit les changements d'état.
13. Après livraison, il peut laisser un avis.

### 3.2 Client récurrent

1. La session sécurisée est restaurée.
2. Le panier local est réconcilié avec le panier distant.
3. Le client retrouve ses favoris et commandes récentes.
4. Il peut recommander une ancienne commande.
5. Les produits indisponibles ou ayant changé de prix sont signalés avant validation.

### 3.3 Traitement par le commerçant

1. Une nouvelle commande confirmée apparaît en temps réel.
2. Le commerçant accepte ou refuse avant l'expiration du délai.
3. Le stock réservé devient stock consommé après acceptation.
4. Le commerçant passe la commande en préparation.
5. Il indique qu'elle est prête.
6. Le système recherche ou confirme un livreur.
7. Le commerçant remet la commande contre validation du code de récupération.

### 3.4 Mission du livreur

1. Le livreur active sa disponibilité.
2. Il reçoit une proposition avec distance, estimation et rémunération.
3. Il accepte avant la fin du compte à rebours.
4. Il rejoint la boutique et confirme la récupération.
5. Il lance l'itinéraire vers le client.
6. Sa position est transmise selon une fréquence adaptée à son état.
7. Il saisit le PIN du client ou fournit une preuve autorisée.
8. La commande passe à l'état livrée et le gain est enregistré.

### 3.5 Incident et reprise réseau

1. L'application détecte la perte de réseau.
2. Les données déjà consultées restent accessibles.
3. Les actions compatibles sont placées dans une file locale.
4. L'interface indique ce qui est local, en attente ou synchronisé.
5. Au retour du réseau, les actions sont rejouées dans l'ordre.
6. Les opérations idempotentes ne sont pas dupliquées.
7. Un conflit non résoluble automatiquement demande une décision explicite.

### 3.6 Litige administrateur

1. L'administratrice recherche la commande.
2. Elle consulte la chronologie, le paiement et les preuves.
3. Elle ajoute une note interne.
4. Elle applique une décision autorisée : clôture, remboursement ou escalade.
5. Chaque action est inscrite dans le journal d'audit.

## 4. Règles métier détaillées

### 4.1 Identité et rôles

- Un compte possède un profil principal et un ou plusieurs rôles autorisés.
- Le rôle `client` est accordé à l'inscription.
- Les rôles `merchant`, `courier` et `admin` nécessitent une attribution ou validation spécifique.
- Une suspension bloque les nouvelles actions sensibles mais ne supprime pas l'historique.
- Les autorisations sont vérifiées côté serveur ; masquer un bouton dans Flutter ne constitue jamais une protection.
- Une session révoquée doit devenir inutilisable au prochain échange avec le serveur.

### 4.2 Boutique

- Une boutique doit être validée avant de devenir visible publiquement.
- Une boutique fermée reste consultable mais ne peut recevoir de commande immédiate.
- Les horaires sont stockés avec le fuseau horaire de la boutique.
- Une boutique définit sa zone de service, son minimum de commande et ses modes de réception.
- Un commerçant ne peut modifier que les boutiques auxquelles il est affecté.

### 4.3 Catalogue et stock

- Un produit publiable doit avoir un nom, une catégorie, au moins une variante active et une image principale.
- Chaque variante possède son SKU, son prix et son stock.
- Le stock disponible est égal au stock physique moins le stock réservé.
- L'ajout au panier ne réserve pas le stock.
- La création de la tentative de commande réserve le stock pendant quinze minutes.
- Une réservation expirée libère automatiquement le stock.
- Un stock ne devient jamais négatif.
- Une modification de prix n'altère pas les commandes déjà confirmées.
- Un produit supprimé fonctionnellement est archivé afin de conserver l'historique.

### 4.4 Panier

- Un panier ne contient que des produits d'une seule boutique dans le MVP.
- Ajouter un produit d'une autre boutique demande de vider ou conserver le panier actuel.
- La quantité minimale est un et ne dépasse ni le stock disponible ni la limite par commande.
- Le serveur reste la source de vérité pour le prix et le stock.
- Le panier local permet la continuité hors ligne, mais doit être revalidé avant la commande.
- Un code promotionnel est recalculé à chaque changement influençant son éligibilité.

### 4.5 Prix

- Les montants monétaires sont stockés en unités mineures entières, jamais en nombres flottants.
- Le total suit la formule : sous-total − réductions + taxes + frais de livraison + frais de service.
- Chaque ligne de commande conserve un instantané du nom, SKU, prix unitaire et taxe.
- Tout changement entre le panier et la confirmation est présenté au client.
- Les calculs finaux sont effectués côté serveur.

### 4.6 Commande et machine à états

États principaux :

`draft → awaiting_payment → confirmed → accepted → preparing → ready_for_pickup → picked_up → delivering → delivered`

États terminaux alternatifs :

`cancelled`, `rejected`, `payment_failed`, `refunded`.

Transitions autorisées :

- `draft → awaiting_payment` : panier validé et stock réservé ;
- `awaiting_payment → confirmed` : paiement ou simulation confirmée ;
- `awaiting_payment → payment_failed` : paiement refusé ou expiré ;
- `confirmed → accepted|rejected` : décision du commerçant ;
- `accepted → preparing` : préparation commencée ;
- `preparing → ready_for_pickup` : commande emballée ;
- `ready_for_pickup → picked_up` : récupération validée ;
- `picked_up → delivering` : trajet client commencé ;
- `delivering → delivered` : PIN ou preuve validée ;
- transitions admissibles vers `cancelled` selon l'acteur, l'état et la politique ;
- `delivered|cancelled → refunded` uniquement via un processus autorisé.

Règles :

- Chaque transition est atomique, horodatée et attribuée à un acteur.
- Une transition invalide retourne un conflit métier et ne modifie rien.
- Une commande confirmée reçoit un numéro public non séquentiel.
- Une même clé d'idempotence ne crée jamais deux commandes.
- Le client ne peut annuler librement qu'avant l'acceptation par le commerçant.
- Après acceptation, une annulation suit une politique de compensation.

### 4.7 Paiement

- Le MVP utilise un prestataire simulé avec succès, refus, expiration et délai configurables.
- La confirmation client ne suffit pas : le serveur confirme l'état du paiement.
- La création de commande et la confirmation de paiement utilisent des clés d'idempotence.
- Un événement de paiement déjà traité est ignoré sans erreur.
- Aucun secret de prestataire n'est stocké dans l'application Flutter.
- Un remboursement ne dépasse jamais le montant capturé moins les remboursements précédents.

### 4.8 Livraison

- Seuls les livreurs validés et disponibles reçoivent des propositions.
- Un livreur ne peut avoir qu'un nombre limité de missions actives.
- Une proposition expire si elle n'est pas acceptée à temps.
- La récupération nécessite un code lié à la mission.
- La livraison nécessite un PIN client par défaut ; photo ou signature sont des solutions contrôlées.
- La position précise n'est visible que durant la mission et uniquement par les acteurs autorisés.
- Les positions anciennes sont distinguées visuellement des positions récentes.
- L'application réduit la fréquence GPS lorsque le livreur est immobile ou hors mission.

### 4.9 Avis

- Seul un client associé à une commande livrée peut publier un avis.
- Une commande autorise un avis par cible prévue.
- L'avis peut être modifié pendant une période définie.
- Un avis signalé reste traçable même s'il est masqué.
- La note agrégée est recalculée côté serveur.

### 4.10 Hors ligne et synchronisation

- Les lectures utilisent une stratégie cache puis réseau.
- Le cache comporte une date de fraîcheur et une version de schéma.
- Les mutations locales reçoivent un identifiant UUID, une date et une clé d'idempotence.
- La file suit les états `pending`, `processing`, `synced`, `failed`, `conflict`.
- Les actions financières et transitions critiques exigent une confirmation serveur en ligne.
- Les préférences peuvent utiliser « dernière modification gagnante ».
- Les quantités de panier sont revalidées par le serveur.
- Les transitions de commande ne sont jamais fusionnées côté client.

### 4.11 Notifications

- Une notification n'est pas la source de vérité ; l'écran recharge l'état serveur.
- L'utilisateur choisit les catégories non essentielles.
- Les notifications transactionnelles nécessaires au service ne sont pas désactivées de la même manière que les promotions.
- Chaque notification profonde cible une route connue et gère le cas d'une ressource devenue indisponible.

### 4.12 Audit et suppression

- Les changements sensibles enregistrent acteur, action, ressource, date et métadonnées utiles.
- Les journaux ne contiennent ni jeton, ni mot de passe, ni donnée bancaire.
- Les suppressions métier sont logiques lorsque l'historique légal ou transactionnel doit être conservé.
- L'export du compte exclut les secrets internes et respecte les droits des autres utilisateurs.

## 5. Modèle de données

### 5.1 Entités principales

| Entité | Champs essentiels | Contraintes principales |
|---|---|---|
| `profiles` | id, display_name, phone, avatar_url, locale, status | id lié à l'identité Auth |
| `user_roles` | user_id, role, scope_id | couple rôle/périmètre unique |
| `addresses` | id, user_id, label, point, formatted_address, is_default | propriétaire obligatoire |
| `shops` | id, owner_id, name, slug, status, currency, timezone, service_area | slug unique |
| `shop_members` | shop_id, user_id, role | appartenance unique |
| `categories` | id, parent_id, name, slug, status | arbre sans cycle |
| `products` | id, shop_id, category_id, name, description, status | archivage logique |
| `product_variants` | id, product_id, sku, price_minor, stock_on_hand, stock_reserved | SKU unique par boutique |
| `product_media` | id, product_id, url, position, alt_text | position unique par produit |
| `carts` | id, user_id, shop_id, version, updated_at | un panier actif par utilisateur |
| `cart_items` | cart_id, variant_id, quantity, price_seen_minor | ligne unique par variante |
| `promotions` | id, shop_id, code, type, value, starts_at, ends_at, rules | code unique par boutique |
| `orders` | id, public_number, user_id, shop_id, status, totals, address_snapshot, version | public_number unique |
| `order_items` | id, order_id, variant_id, product_snapshot, quantity, unit_price_minor | instantané immuable |
| `order_status_events` | id, order_id, from_status, to_status, actor_id, created_at | append-only |
| `stock_reservations` | id, order_id, variant_id, quantity, expires_at, status | empêche le surstock |
| `payments` | id, order_id, provider, provider_ref, status, amount_minor, idempotency_key | clé idempotente unique |
| `refunds` | id, payment_id, amount_minor, reason, status | somme plafonnée |
| `delivery_jobs` | id, order_id, courier_id, status, pickup_code_hash, delivery_pin_hash | une mission active par commande |
| `courier_locations` | courier_id, job_id, point, accuracy_m, recorded_at | rétention limitée |
| `reviews` | id, order_id, author_id, target_type, target_id, rating, comment, status | cible unique par commande |
| `notifications` | id, user_id, type, payload, read_at, created_at | payload versionné |
| `device_tokens` | id, user_id, token, platform, last_seen_at | jeton unique |
| `sync_operations` | id, user_id, operation_type, payload, status, idempotency_key | déduplication |
| `audit_logs` | id, actor_id, action, resource_type, resource_id, metadata, created_at | append-only |

### 5.2 Relations

```mermaid
erDiagram
    PROFILES ||--o{ USER_ROLES : possède
    PROFILES ||--o{ ADDRESSES : enregistre
    PROFILES ||--o{ SHOPS : détient
    SHOPS ||--o{ SHOP_MEMBERS : emploie
    SHOPS ||--o{ PRODUCTS : propose
    CATEGORIES ||--o{ PRODUCTS : classe
    PRODUCTS ||--|{ PRODUCT_VARIANTS : décline
    PRODUCTS ||--o{ PRODUCT_MEDIA : illustre
    PROFILES ||--o| CARTS : utilise
    CARTS ||--|{ CART_ITEMS : contient
    PRODUCT_VARIANTS ||--o{ CART_ITEMS : référence
    PROFILES ||--o{ ORDERS : passe
    SHOPS ||--o{ ORDERS : reçoit
    ORDERS ||--|{ ORDER_ITEMS : contient
    ORDERS ||--o{ ORDER_STATUS_EVENTS : historise
    ORDERS ||--o{ STOCK_RESERVATIONS : réserve
    ORDERS ||--o{ PAYMENTS : règle
    PAYMENTS ||--o{ REFUNDS : rembourse
    ORDERS ||--o| DELIVERY_JOBS : déclenche
    PROFILES ||--o{ DELIVERY_JOBS : livre
    DELIVERY_JOBS ||--o{ COURIER_LOCATIONS : trace
    ORDERS ||--o{ REVIEWS : autorise
```

### 5.3 Conventions

- Identifiants internes : UUID.
- Dates : UTC en base, conversion à l'affichage.
- Argent : entier en unité mineure + code ISO de devise.
- Géographie : type PostGIS lorsque disponible.
- Concurrence : champ `version` pour les écritures optimistes.
- Suppression logique : `archived_at` ou état métier.
- Métadonnées extensibles : JSON versionné uniquement lorsque le schéma relationnel serait artificiel.

## 6. Contrats d'API

### 6.1 Principes

- Base : `/api/v1`.
- Authentification : `Authorization: Bearer <access-token>`.
- Corps : JSON UTF-8.
- Dates : ISO 8601 UTC.
- Pagination : curseur opaque.
- Mutations critiques : en-tête `Idempotency-Key`.
- Concurrence : champ `version` ou en-tête `If-Match`.
- Corrélation : `X-Request-Id` renvoyé dans chaque réponse.

Enveloppe de succès :

```json
{
  "data": {},
  "meta": {
    "requestId": "uuid"
  }
}
```

Enveloppe d'erreur :

```json
{
  "error": {
    "code": "ORDER_INVALID_TRANSITION",
    "message": "La transition demandée n'est pas autorisée.",
    "details": {},
    "requestId": "uuid"
  }
}
```

Codes métier stables :

- `AUTH_REQUIRED`
- `FORBIDDEN`
- `VALIDATION_ERROR`
- `RESOURCE_NOT_FOUND`
- `VERSION_CONFLICT`
- `OUT_OF_STOCK`
- `CART_SHOP_CONFLICT`
- `PROMOTION_NOT_APPLICABLE`
- `ORDER_INVALID_TRANSITION`
- `PAYMENT_FAILED`
- `IDEMPOTENCY_CONFLICT`
- `DELIVERY_OUTSIDE_AREA`
- `RATE_LIMITED`

### 6.2 Endpoints MVP

| Méthode | Route | Rôle | Objet |
|---|---|---|---|
| `GET` | `/shops` | public | boutiques paginées par zone |
| `GET` | `/shops/{shopId}` | public | détail d'une boutique |
| `GET` | `/shops/{shopId}/products` | public | catalogue filtré et paginé |
| `GET` | `/products/{productId}` | public | produit, variantes et médias |
| `GET` | `/search/products` | public | recherche, filtres et curseur |
| `GET` | `/me` | connecté | profil courant |
| `PATCH` | `/me` | connecté | modifier le profil |
| `GET` | `/me/addresses` | client | adresses |
| `POST` | `/me/addresses` | client | créer une adresse |
| `PATCH` | `/me/addresses/{id}` | client | modifier une adresse |
| `DELETE` | `/me/addresses/{id}` | client | archiver une adresse |
| `GET` | `/cart` | client | panier actif recalculé |
| `PUT` | `/cart/items/{variantId}` | client | fixer une quantité |
| `DELETE` | `/cart/items/{variantId}` | client | retirer une ligne |
| `POST` | `/cart/promotion` | client | appliquer un code |
| `POST` | `/checkout/quote` | client | devis final sans créer la commande |
| `POST` | `/orders` | client | créer la commande idempotente |
| `GET` | `/orders` | connecté | historique selon rôle |
| `GET` | `/orders/{orderId}` | participant | détail et chronologie |
| `POST` | `/orders/{orderId}/transitions` | acteur autorisé | appliquer une transition |
| `POST` | `/orders/{orderId}/cancel` | acteur autorisé | demander l'annulation |
| `POST` | `/payments/simulations` | client | simuler un résultat de paiement |
| `GET` | `/merchant/orders` | commerçant | file de commandes |
| `POST` | `/merchant/orders/{id}/decision` | commerçant | accepter ou refuser |
| `PATCH` | `/merchant/variants/{id}/stock` | commerçant | ajuster le stock |
| `GET` | `/courier/jobs/offers` | livreur | propositions actives |
| `POST` | `/courier/jobs/{id}/accept` | livreur | accepter une mission |
| `POST` | `/courier/jobs/{id}/location` | livreur | transmettre une position |
| `POST` | `/courier/jobs/{id}/pickup` | livreur | confirmer la récupération |
| `POST` | `/courier/jobs/{id}/deliver` | livreur | confirmer la livraison |
| `POST` | `/orders/{id}/reviews` | client | créer un avis |
| `GET` | `/notifications` | connecté | boîte de notifications |
| `POST` | `/devices` | connecté | enregistrer un appareil |
| `DELETE` | `/devices/{id}` | connecté | retirer un appareil |
| `POST` | `/sync/batch` | connecté | rejouer un lot d'actions locales |

### 6.3 Exemples critiques

Créer une commande :

```http
POST /api/v1/orders
Authorization: Bearer <token>
Idempotency-Key: 715c3bf9-3ef0-4a23-905c-303435a28012
Content-Type: application/json
```

```json
{
  "cartId": "uuid",
  "cartVersion": 7,
  "addressId": "uuid",
  "fulfillmentType": "delivery",
  "paymentMethod": "simulation"
}
```

Réponse `201` :

```json
{
  "data": {
    "id": "uuid",
    "publicNumber": "NX-7K4P2M",
    "status": "awaiting_payment",
    "currency": "XAF",
    "totalMinor": 12500,
    "expiresAt": "2026-07-26T15:15:00Z",
    "version": 1
  },
  "meta": {
    "requestId": "uuid"
  }
}
```

Appliquer une transition :

```http
POST /api/v1/orders/{orderId}/transitions
Authorization: Bearer <token>
Idempotency-Key: 7e85ac46-b008-4540-9995-6dfd3859f377
Content-Type: application/json
```

```json
{
  "expectedVersion": 4,
  "transition": "mark_preparing",
  "reason": null
}
```

Erreur de concurrence `409` :

```json
{
  "error": {
    "code": "VERSION_CONFLICT",
    "message": "La commande a changé. Rechargez son état.",
    "details": {
      "currentVersion": 5
    },
    "requestId": "uuid"
  }
}
```

Événement temps réel :

```json
{
  "eventId": "uuid",
  "eventType": "order.status.changed",
  "aggregateId": "order-uuid",
  "aggregateVersion": 5,
  "occurredAt": "2026-07-26T15:03:18Z",
  "payload": {
    "from": "accepted",
    "to": "preparing"
  }
}
```

Règles temps réel :

- le client conserve le dernier numéro de version appliqué ;
- un `eventId` déjà vu est ignoré ;
- un saut de version déclenche un rechargement de la ressource ;
- la reconnexion relance la souscription et recharge l'état canonique.

## 7. Architecture cible

### 7.1 Vue système

```mermaid
flowchart LR
    subgraph Flutter["Clients Flutter"]
        C["Application client"]
        M["Espace commerçant"]
        L["Application livreur"]
        A["Administration"]
    end

    subgraph Local["Sur chaque appareil"]
        DB["Base locale"]
        Q["File de synchronisation"]
        SS["Stockage sécurisé"]
    end

    subgraph Backend["Backend Supabase"]
        AUTH["Auth"]
        API["Data API + fonctions métier"]
        PG["PostgreSQL + PostGIS"]
        RT["Realtime"]
        ST["Storage"]
        EDGE["Edge Functions"]
    end

    EXT["Paiement, cartes, push, observabilité"]

    C --> API
    M --> API
    L --> API
    A --> API
    C <--> Local
    M <--> Local
    L <--> Local
    API --> PG
    AUTH --> PG
    RT --> PG
    ST --> PG
    EDGE --> PG
    EDGE --> EXT
    RT --> C
    RT --> M
    RT --> L
```

### 7.2 Architecture Flutter

```mermaid
flowchart TB
    VIEW["Views et widgets"]
    VM["Controllers / AsyncNotifiers"]
    UC["Cas d'utilisation métier"]
    REPO["Interfaces de repositories"]
    RIMPL["Implémentations des repositories"]
    REMOTE["Source distante Supabase"]
    LOCAL["Source locale Drift"]
    SYNC["Moteur de synchronisation"]
    PLATFORM["Services plateforme"]

    VIEW --> VM
    VM --> UC
    UC --> REPO
    RIMPL -. implémente .-> REPO
    RIMPL --> REMOTE
    RIMPL --> LOCAL
    RIMPL --> SYNC
    VM --> PLATFORM
```

Règles de dépendance :

- la présentation dépend du domaine ;
- le domaine ne dépend ni de Flutter, ni de Supabase, ni de Drift ;
- la couche données implémente les interfaces du domaine ;
- les DTO distants et modèles locaux ne traversent pas les frontières ;
- Riverpod assemble les dépendances et gère l'état de présentation ;
- une fonctionnalité ne lit pas directement les détails internes d'une autre.

### 7.3 Structure du futur monorepo

```text
apps/
  nexa_customer/
  nexa_courier/
  nexa_merchant/
  nexa_admin/
packages/
  app_core/
  design_system/
  domain/
  data/
  auth_feature/
  catalog_feature/
  cart_feature/
  order_feature/
  delivery_feature/
  notification_feature/
  testing_support/
supabase/
  migrations/
  functions/
docs/
```

Cette structure est une cible. Le MVP peut démarrer avec l'application client et l'espace commerçant dans un même shell, puis extraire les applications quand les parcours divergent réellement.

## 8. Wireframes fonctionnels

Les wireframes décrivent la hiérarchie, pas le style final.

### 8.1 Accueil client

```text
┌──────────────────────────────┐
│ Nexa        Adresse ▼   🔔   │
│ [ Rechercher un produit... ] │
│ Catégories →                 │
│ [Épicerie] [Repas] [Maison]  │
│ Boutiques proches            │
│ ┌──────────┐ ┌──────────┐    │
│ │ Boutique │ │ Boutique │    │
│ └──────────┘ └──────────┘    │
│ Populaires                   │
│ [Produit] [Produit]           │
│ Accueil Recherche Panier Moi │
└──────────────────────────────┘
```

### 8.2 Résultats et filtres

```text
┌──────────────────────────────┐
│ ← [ riz                    ]  │
│ [Filtres] [Distance] [Prix]  │
│ 24 résultats                 │
│ ┌──────┐ Riz parfumé         │
│ │image │ 5 000 XAF  ★ 4,7    │
│ └──────┘ Boutique A          │
│ ┌──────┐ Riz local           │
│ │image │ 3 800 XAF  ★ 4,4    │
│ └──────┘ Boutique B          │
└──────────────────────────────┘
```

### 8.3 Produit

```text
┌──────────────────────────────┐
│ ←                         ♡  │
│ [        Galerie          ]  │
│ Riz parfumé                   │
│ 5 000 XAF · Disponible       │
│ Variante                     │
│ (•) 5 kg   ( ) 10 kg         │
│ Quantité      [−] 1 [+]      │
│ Description                  │
│ [ Ajouter au panier       ]  │
└──────────────────────────────┘
```

### 8.4 Panier et validation

```text
┌──────────────────────────────┐
│ ← Panier — Boutique A        │
│ Riz 5 kg       [−] 1 [+]     │
│ Huile 1 L      [−] 2 [+]     │
│ Code promo [________] [OK]   │
│ Sous-total       9 000 XAF   │
│ Livraison        1 500 XAF   │
│ Total            10 500 XAF  │
│ [ Continuer                  ]│
└──────────────────────────────┘
```

### 8.5 Suivi de commande

```text
┌──────────────────────────────┐
│ ← Commande NX-7K4P2M        │
│ [          Carte           ] │
│ ● Confirmée                  │
│ ● En préparation             │
│ ◉ En livraison               │
│ ○ Livrée                     │
│ Junior arrive dans ~12 min   │
│ [Contacter] [Aide]           │
└──────────────────────────────┘
```

### 8.6 Tableau commerçant

```text
┌─────────────────────────────────────────────┐
│ Nexa Pro   Commandes Produits Stock Rapports│
├─────────────────────────────────────────────┤
│ Nouvelles (3)  En préparation (5)  Prêtes(2)│
│ ┌─────────────────────────────────────────┐ │
│ │ NX-7K4P2M · 10 500 XAF · il y a 2 min │ │
│ │ 3 articles       [Refuser] [Accepter]   │ │
│ └─────────────────────────────────────────┘ │
└─────────────────────────────────────────────┘
```

### 8.7 Mission livreur

```text
┌──────────────────────────────┐
│ Disponible ●                 │
│ [          Carte           ] │
│ Boutique A → Quartier B      │
│ 4,2 km · ~28 min             │
│ Gain estimé : 1 200 XAF      │
│ Expire dans 00:24            │
│ [Refuser] [Accepter]         │
└──────────────────────────────┘
```

### 8.8 Administration

```text
┌─────────────────────────────────────────────┐
│ Nexa Admin  Vue globale Utilisateurs Litiges│
├─────────────────────────────────────────────┤
│ Recherche [________________] [Filtres]       │
│ Commandes actives 128  Litiges ouverts 7    │
│ Activité récente                            │
│ 15:03 Commande NX-... → preparing           │
│ 14:58 Boutique B validée par Mireille       │
└─────────────────────────────────────────────┘
```

## 9. Choix techniques argumentés

### 9.1 Backend retenu : Supabase

Décision : Supabase avec PostgreSQL, Auth, Storage, Realtime, Edge Functions et PostGIS.

Pourquoi :

- le domaine commerce/commande est fortement relationnel ;
- PostgreSQL apporte contraintes, transactions, index et requêtes analytiques ;
- Row Level Security permet une autorisation fine par ligne, à condition d'être systématiquement testée ;
- Realtime couvre les changements de commande, la présence et la messagerie ;
- Storage couvre les images de produits et preuves contrôlées ;
- Edge Functions protège les secrets, reçoit les webhooks et orchestre les opérations sensibles ;
- PostGIS convient aux zones de livraison et recherches par distance ;
- l'intégration Flutter officielle permet de se concentrer sur l'architecture cliente.

Limites assumées :

- la logique complexe ne doit pas être dispersée entre le client, les politiques RLS, les triggers et les fonctions ;
- les opérations financières et transitions critiques passent par des fonctions serveur explicites ;
- les tâches longues devront évoluer vers des workers dédiés ;
- RLS nécessite une matrice d'autorisation et des tests automatisés ;
- une couche repository protège Flutter d'un couplage direct à Supabase.

Alternatives non retenues au départ :

- Firebase : excellent écosystème mobile, mais le modèle de commandes et de stock bénéficie ici des transactions et relations SQL ;
- backend NestJS sur mesure : contrôle maximal, mais charge backend trop importante pour un parcours centré sur Flutter ;
- Appwrite : cohérent pour un BaaS, mais PostgreSQL/PostGIS et l'écosystème Supabase correspondent mieux à ce modèle.

Références officielles :

- Supabase Flutter : https://supabase.com/docs/reference/dart/introduction
- Sécurité RLS : https://supabase.com/docs/guides/database/postgres/row-level-security
- Realtime : https://supabase.com/docs/guides/realtime
- Edge Functions : https://supabase.com/docs/guides/functions

### 9.2 Gestion d'état retenue : Riverpod avec génération de code

Décision :

- `Provider` pour les dépendances stables ;
- providers fonctionnels pour les lectures dérivées ;
- `AsyncNotifier` pour les états modifiables et asynchrones ;
- `StreamProvider` pour les flux temps réel ;
- état local de widget pour les détails purement visuels ;
- aucun objet Supabase exposé directement à l'interface.

Pourquoi :

- gestion naturelle des états asynchrones `loading/data/error` ;
- dépendances déclaratives et remplaçables dans les tests ;
- paramètres avec familles pour les détails et recherches ;
- annulation, invalidation, cache et rafraîchissement adaptés au catalogue ;
- indépendance vis-à-vis du `BuildContext` ;
- code généré utile pour réduire les erreurs de déclaration.

Règles d'usage :

- Riverpod gère l'état d'application, pas les règles métier fondamentales ;
- un controller dépend de cas d'utilisation ou repositories, jamais d'un écran ;
- les providers restent proches de leur fonctionnalité ;
- pas de `ref.read` caché dans les repositories ;
- pas de provider global mutable servant de fourre-tout ;
- chaque état complexe utilise une classe immuable explicite.

Alternative :

- BLoC serait un bon choix pour une équipe déjà standardisée sur les événements/états. Riverpod est retenu ici pour explorer les graphes de dépendances, l'asynchrone et le cache avec moins de cérémonial.

Référence officielle :

- Riverpod : https://riverpod.dev/docs/concepts/about_code_generation

### 9.3 Autres décisions

| Besoin | Choix initial | Justification |
|---|---|---|
| Navigation | `go_router` avec routes typées | deep links, redirections, Web, shells imbriqués |
| Modèles immuables | `freezed` + `json_serializable` | unions scellées, copie et sérialisation |
| Base locale | Drift/SQLite | schéma relationnel, migrations, requêtes et tests |
| Réseau additionnel | client Supabase derrière repositories | isolation du fournisseur |
| Cartographie | abstraction + fournisseur choisi au sprint dédié | éviter le verrouillage précoce |
| Secrets locaux | stockage sécurisé plateforme | sessions et informations sensibles |
| Journalisation | interface structurée + adaptateurs | console en dev, service distant en production |
| Tests | unitaires, widgets, golden, intégration | pyramide de tests proportionnée au risque |

L'architecture suit la séparation Views/ViewModels, repositories/services et domaine optionnel recommandée par Flutter pour les applications complexes : https://docs.flutter.dev/app-architecture/guide

## 10. Backlog découpé en sprints

Cadence proposée : sprints de deux semaines. Chaque sprint inclut documentation, tests, revue d'architecture et rétrospective.

### Sprint 0 — Cadrage et décisions

Objectif : obtenir une base commune avant le code produit.

- valider personas, parcours, règles et périmètre MVP ;
- valider modèle de données et matrice des permissions ;
- formaliser les décisions d'architecture ;
- définir conventions Git, revue et Definition of Done ;
- préparer le tableau de risques ;
- créer les prototypes techniques minimaux nécessaires.

Livrable : dossier de conception approuvé.

### Sprint 1 — Fondation et design system

- structure par fonctionnalités ;
- environnements développement/test/production ;
- thème clair/sombre ;
- composants de base et états transversaux ;
- navigation principale adaptative ;
- journalisation et gestion d'erreurs ;
- premiers tests widget et golden.

### Sprint 2 — Identité et profil

- inscription, connexion, déconnexion ;
- restauration et expiration de session ;
- routes protégées ;
- profil et photo ;
- gestion des adresses ;
- règles RLS et tests de permissions.

### Sprint 3 — Boutiques et catalogue

- liste des boutiques ;
- boutique détaillée ;
- catégories, produits et variantes ;
- pagination ;
- cache local ;
- états vide, erreur, retry et réseau lent.

### Sprint 4 — Recherche et favoris

- recherche avec anti-rebond ;
- filtres et tri ;
- historique local ;
- favoris ;
- pagination infinie ;
- tests de concurrence entre recherches.

### Sprint 5 — Panier

- panier mono-boutique ;
- quantités et variantes ;
- calcul prévisionnel ;
- persistance locale ;
- synchronisation local/distant ;
- conflits de prix et de stock.

### Sprint 6 — Checkout et commandes

- adresses et mode de réception ;
- devis serveur ;
- réservation du stock ;
- création idempotente ;
- historique et détail ;
- machine à états et chronologie.

### Sprint 7 — Paiement simulé et commerçant

- scénarios succès/refus/expiration ;
- file commerçant temps réel ;
- acceptation/refus ;
- préparation et commande prête ;
- gestion minimale du stock ;
- tests end-to-end achat.

Jalon : MVP fonctionnel interne.

### Sprint 8 — Livraison

- profil et disponibilité du livreur ;
- offres et acceptation ;
- récupération ;
- carte et suivi de position ;
- PIN de livraison ;
- gestion batterie/réseau.

### Sprint 9 — Notifications et temps réel robuste

- notifications push/locales ;
- deep links ;
- reconnexion ;
- déduplication et versions ;
- reprise des événements manqués ;
- préférences utilisateur.

### Sprint 10 — Offline-first

- file de mutations ;
- indicateurs de synchronisation ;
- stratégies de conflit ;
- migrations locales ;
- scénarios avion/reconnexion ;
- tests de résilience.

### Sprint 11 — Administration, avis et support

- validation des professionnels ;
- journal d'audit ;
- avis ;
- tickets ;
- litiges simples ;
- règles de modération.

### Sprint 12 — Durcissement et livraison

- accessibilité ;
- internationalisation ;
- profils de performance ;
- sécurité et dépendances ;
- couverture des parcours critiques ;
- CI/CD ;
- distribution de test et rapport de qualité.

## 11. Critères d'acceptation du MVP

### 11.1 Fondation

- L'application démarre dans les environnements développement et test.
- Une erreur non gérée présente un état récupérable et produit un identifiant de diagnostic.
- Les vues principales sont utilisables sur téléphone et tablette.
- Le thème clair et sombre conserve un contraste lisible.
- L'analyse statique et les tests bloquent une intégration défectueuse.

### 11.2 Authentification

- Un visiteur peut consulter le catalogue sans compte.
- Un utilisateur peut s'inscrire, se connecter, se déconnecter et réinitialiser son mot de passe.
- Une session valide est restaurée au redémarrage.
- Une session expirée ramène vers la connexion sans perdre le contexte sûr.
- Un client ne peut pas accéder aux actions commerçant.

### 11.3 Catalogue

- Les boutiques et produits sont paginés.
- La recherche n'envoie pas une requête à chaque caractère sans délai.
- Les variantes indisponibles ne peuvent pas être ajoutées.
- Le dernier catalogue consulté reste lisible hors connexion avec son état de fraîcheur.
- Les écrans gèrent chargement, absence de résultat, erreur et nouvelle tentative.

### 11.4 Panier

- Le panier persiste après fermeture.
- Il refuse silencieusement aucune incompatibilité de boutique : une décision est demandée.
- Toute quantité est revalidée côté serveur.
- Un changement de prix ou stock est affiché avant confirmation.
- Le total utilise des unités monétaires entières et reste identique entre serveur et interface.

### 11.5 Commande et paiement simulé

- Une clé d'idempotence rejouée retourne la même commande.
- Deux validations rapides ne créent pas deux commandes.
- Le stock est réservé durant le checkout puis libéré à expiration.
- Les scénarios succès, refus et expiration sont testables.
- Une transition invalide retourne `409` sans altérer la commande.
- La chronologie affiche chaque transition avec heure et acteur.

### 11.6 Commerçant

- Une commande confirmée apparaît dans la file commerçant.
- Le commerçant peut accepter ou refuser une commande autorisée.
- Il peut progresser jusqu'à « prête pour récupération ».
- Deux appareils modifiant la même commande reçoivent un conflit de version explicite.
- Un commerçant ne peut lire ou modifier les commandes d'une autre boutique.

### 11.7 Expérience et qualité

- Le parcours achat principal possède un test end-to-end.
- Les règles de total, stock et transitions possèdent des tests unitaires.
- Les écrans critiques possèdent des tests widget.
- Les données sensibles ne figurent pas dans les journaux.
- L'application reste fonctionnelle après perte et retour du réseau pendant la consultation.
- Les composants principaux ont des libellés accessibles et sont utilisables avec une taille de texte agrandie.

## 12. Matrice de traçabilité MVP

| Besoin | Epic | Sprint | Validation principale |
|---|---|---|---|
| Découvrir les produits | Catalogue | 3–4 | test widget + intégration |
| Conserver son panier | Panier | 5 | test repository + redémarrage |
| Éviter le surstock | Stock/commande | 6 | test concurrence |
| Créer une seule commande | Commande | 6 | test idempotence |
| Simuler le paiement | Paiement | 7 | scénarios automatisés |
| Traiter une commande | Commerçant | 7 | test end-to-end |
| Protéger les données | Auth/RLS | 2–7 | matrice d'autorisation |
| Comprendre les erreurs | Core | 1–7 | tests d'états et request ID |

## 13. Risques à surveiller

| Risque | Impact | Réponse |
|---|---|---|
| périmètre trop large | retard et apprentissage dispersé | figer le MVP et utiliser les jalons |
| logique métier dans l'interface | tests difficiles | cas d'utilisation et machine à états |
| sur-ingénierie de Clean Architecture | lenteur | couche domaine seulement là où la complexité le justifie |
| politiques RLS incorrectes | fuite de données | matrice et tests d'autorisation automatisés |
| divergence cache/serveur | incohérences | serveur source de vérité, versions et idempotence |
| GPS trop énergivore | mauvaise expérience livreur | fréquence adaptative et mesures |
| temps réel traité comme vérité unique | événements perdus | rechargement canonique et rattrapage |
| dépendance forte au BaaS | migration coûteuse | repositories, DTO isolés et fonctions explicites |

## 14. Décisions de cadrage validées

| Décision | Choix validé | Conséquence |
|---|---|---|
| Panier | une seule boutique par panier dans le MVP | règles de panier et checkout simplifiées |
| Devise | `XAF` | montants stockés en unités mineures et formatés en franc CFA |
| Paiement | simulation jusqu'au MVP interne | aucun prestataire financier réel dans les Sprints 1 à 7 |
| Plateforme prioritaire | iOS, puis Android, puis Web | QA, automatisation et distribution iOS traitées en premier |
| Organisation du produit | quatre rôles conservés dans Nexa | socle partagé avec espaces et permissions propres |
| Limite du MVP interne | commande arrêtée à « prête pour récupération » | livraison complète, GPS et PIN à partir du Sprint 8 |

Ces décisions lèvent les ambiguïtés de cadrage nécessaires à la préparation du Sprint 1.
