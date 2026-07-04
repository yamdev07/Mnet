# Mnet — Document de conception technique

> Phase 01 — Conception. Mise en relation directe **producteurs / coopératives ↔ acheteurs** pour fluidifier les chaînes de valeur agricoles.
> Ce document traduit le cahier de charge en architecture concrète : stack, modèles de données, API, arborescence des écrans et plan de construction par lots.

**Statut** : brouillon de conception — à valider en réunion d'équipe.
**Dernière mise à jour** : 2026-07-04.

---

## 1. Décisions structurantes (à valider ensemble)

| Sujet | Décision retenue | Raison |
|---|---|---|
| Client | **Flutter** (Android d'abord, iOS ensuite) + **Web responsive** via la même base Flutter | Un seul code pour mobile + web ; correspond au projet existant |
| Backend | **API custom** (serveur séparé) avec **auth JWT** | Choix validé. Contrôle total sur paiements Mobile Money locaux, chat, géo |
| Base de données | **PostgreSQL + PostGIS** | La géolocalisation (« producteurs proches ») exige des requêtes spatiales natives |
| Temps réel (chat, fil, notifs) | **WebSocket** + **Redis** (pub/sub) | Le chat public « 24h » et le fil d'actualité doivent être en temps réel |
| Stockage médias (photos produits) | **Object storage** (S3-compatible : MinIO auto-hébergé ou AWS S3/Cloudflare R2) | Ne jamais stocker les images en base ; servir via CDN |
| Paiement | Agrégateur Mobile Money **ou** intégrations directes MTN MoMo / Moov / Celtis | À trancher — voir §8 |

> ⚠️ **À décider avant de coder le backend** : langage/framework serveur. Voir §3 pour la recommandation et les alternatives.

---

## 2. Vue d'ensemble de l'architecture

```
┌─────────────────────────┐     ┌─────────────────────────┐
│   App Flutter (mobile)  │     │   Web responsive         │
│   Android / iOS         │     │   (même base Flutter)    │
└───────────┬─────────────┘     └───────────┬─────────────┘
            │                                │
            │        HTTPS (REST) + WSS (WebSocket)
            └───────────────┬────────────────┘
                            ▼
              ┌──────────────────────────────┐
              │        API Gateway            │
              │   Auth JWT · rate-limiting    │
              └───────────────┬───────────────┘
                              ▼
   ┌──────────────┬───────────────┬───────────────┬──────────────┐
   │  Service     │  Service       │  Service      │  Service     │
   │  Auth/Users  │  Catalogue     │  Commandes    │  Chat/Feed   │
   │              │  & Stock       │  & Paiement   │  (WebSocket) │
   └──────┬───────┴───────┬────────┴──────┬────────┴──────┬───────┘
          ▼               ▼               ▼               ▼
   ┌──────────────────────────────────────────────────────────┐
   │  PostgreSQL + PostGIS   │   Redis   │   Object Storage     │
   └──────────────────────────────────────────────────────────┘
                              │
                              ▼
          ┌───────────────────────────────────────┐
          │  Intégrations externes                 │
          │  Mobile Money (MTN/Moov/Celtis) ·      │
          │  Push (FCM) · SMS (OTP)                │
          └───────────────────────────────────────┘
```

**Note sur les « services »** : au démarrage, on construit un **monolithe modulaire** (un seul serveur, modules bien séparés). On ne découpe en microservices que si la charge l'exige. Ne pas sur-architecturer en Phase 01.

---

## 3. Stack recommandée

### Client (existant)
- **Flutter** / Dart
- Gestion d'état : **Riverpod** (ou Bloc) — à standardiser dès maintenant
- Réseau : `dio` (HTTP) + `web_socket_channel` (temps réel)
- Cartes/géo : `google_maps_flutter` ou `flutter_map` (OpenStreetMap, sans coût de licence)
- Stockage sécurisé du token : `flutter_secure_storage`

### Backend — recommandation
**NestJS (Node.js + TypeScript)** — recommandé pour ce projet :
- WebSocket de première classe (chat/feed temps réel) via `@nestjs/websockets`
- Écosystème JWT/Passport mûr, structure modulaire imposée (bon pour une équipe)
- ORM **Prisma** avec support PostGIS

**Alternatives valables** selon les compétences de l'équipe :
- **Django + DRF + Channels** (Python) — excellent si l'équipe est à l'aise en Python ; admin intégré très utile pour la Phase 02 (enregistrement des vendeurs)
- **Spring Boot** (Java) — si compétence Java forte

> **Action** : choisir en fonction de ce que l'équipe maîtrise le mieux. La reco par défaut est NestJS pour l'homogénéité TypeScript avec le front.

### Infra
- PostgreSQL 16 + PostGIS · Redis · MinIO (ou R2/S3) · Docker Compose en dev

---

## 4. Modèle de données

Entités principales (PostgreSQL). Les `id` sont des UUID.

### `users`
Un seul modèle utilisateur avec un **rôle**, plutôt que des tables séparées — un même compte peut évoluer.

| Champ | Type | Notes |
|---|---|---|
| id | uuid | PK |
| role | enum | `producteur`, `acheteur`, `admin` (transporteur en Phase 2) |
| nom / raison_sociale | text | |
| telephone | text | **identifiant principal** (Mobile Money = téléphone) ; unique |
| email | text | optionnel, unique si présent |
| password_hash | text | argon2/bcrypt |
| localisation | geography(Point) | PostGIS — pour « producteurs proches » |
| adresse_texte | text | libellé lisible du lieu |
| type_profil_producteur | jsonb | cultures, saisonnalité, produits (si role = producteur) |
| note_moyenne | numeric | dérivée des avis |
| verifie | bool | badge de confiance (Phase 02) |
| created_at / updated_at | timestamptz | |

### `products`
| Champ | Type | Notes |
|---|---|---|
| id | uuid | PK |
| vendeur_id | uuid | FK users |
| titre | text | |
| type_culture | text | (indexé pour la recherche) |
| description | text | |
| prix | numeric | |
| unite | enum | kg, sac, unité, régime… |
| quantite_disponible | numeric | = gestion de stock |
| disponibilite | enum | `disponible`, `sur_commande`, `epuise` |
| saisonnalite | text | |
| localisation | geography(Point) | hérite du vendeur mais surchargeable |
| photos | text[] | URLs object storage |
| actif | bool | |

### `posts` (fil d'actualité)
> ⭐ **Règle métier clé du cahier de charge** : dans le fil, **le LIEU est affiché en tête**, avant le nom de la boutique/personne. Le modèle doit donc rendre la localisation aussi visible que l'auteur.

| Champ | Type | Notes |
|---|---|---|
| id | uuid | PK |
| auteur_id | uuid | FK users |
| lieu_libelle | text | **mis en avant en premier dans l'UI** |
| localisation | geography(Point) | |
| contenu | text | |
| product_id | uuid? | post lié à un produit (optionnel) |
| photos | text[] | |
| created_at | timestamptz | tri du fil |

### `orders` (commandes)
| Champ | Type | Notes |
|---|---|---|
| id | uuid | PK |
| acheteur_id / vendeur_id | uuid | FK users |
| lignes | jsonb ou table `order_items` | produit, quantité, prix figé |
| montant_total | numeric | |
| statut | enum | `en_attente`, `confirmee`, `payee`, `en_livraison`, `livree`, `annulee` |
| paiement_id | uuid? | FK payments |
| livraison | jsonb | adresse, transporteur (Phase 2) |
| created_at | timestamptz | |

### `payments`
| Champ | Type | Notes |
|---|---|---|
| id | uuid | PK |
| order_id | uuid | FK |
| operateur | enum | `mtn_momo`, `moov`, `celtis`, `carte` |
| montant | numeric | |
| statut | enum | `initie`, `en_cours`, `reussi`, `echoue`, `rembourse` |
| ref_externe | text | ID transaction opérateur |
| callback_payload | jsonb | trace du webhook opérateur |

### `chat_messages` (chat public)
Le cahier précise un **chat public** (ambiance marché), pas des DM privés au départ.

| Champ | Type | Notes |
|---|---|---|
| id | uuid | PK |
| salon_id | uuid | FK chat_rooms (ex : par lieu/marché ou global) |
| auteur_id | uuid | FK users |
| contenu | text | |
| created_at | timestamptz | |

### `reviews` (avis & notation)
| Champ | Type | Notes |
|---|---|---|
| id | uuid | PK |
| auteur_id | uuid | qui note |
| cible_id | uuid | user noté (vendeur ou acheteur) |
| order_id | uuid? | avis rattaché à une transaction |
| note | int | 1–5 |
| commentaire | text | |

### `notifications`
| Champ | Type | Notes |
|---|---|---|
| id, user_id, type, payload jsonb, lu bool, created_at | | types : nouvelle_offre, commande_confirmee, rappel_livraison… |

### Entités Phase 2 (à modéliser plus tard)
`transporteurs`, `deliveries`, `micro_credits`, `requetes` (demandes clients, durée de vie 3 jours).

---

## 5. API — endpoints principaux (REST)

Base : `/api/v1`. Auth : `Authorization: Bearer <access_token>`.

### Auth
```
POST   /auth/register           # tel + mot de passe + rôle
POST   /auth/verify-otp         # vérification SMS du téléphone
POST   /auth/login              # → access_token (court) + refresh_token
POST   /auth/refresh            # renouvellement
POST   /auth/logout
```

### Utilisateurs / profils
```
GET    /users/me
PATCH  /users/me                # localisation, profil producteur…
GET    /users/:id               # profil public + note moyenne
GET    /users/nearby?lat=&lng=&rayon=   # producteurs proches (PostGIS)
```

### Catalogue & stock
```
GET    /products?type=&lat=&lng=&prix_max=&dispo=   # recherche/filtre
POST   /products                # (vendeur) créer une offre
PATCH  /products/:id            # maj prix/stock/dispo
DELETE /products/:id
```

### Fil d'actualité
```
GET    /feed?lat=&lng=          # posts triés, lieu en tête
POST   /feed                    # publier
```

### Commandes & paiement
```
POST   /orders                  # passer commande
GET    /orders?role=acheteur|vendeur
PATCH  /orders/:id/status
POST   /payments/initiate       # déclenche paiement Mobile Money
POST   /payments/webhook/:operateur   # callback opérateur (non authentifié, signature vérifiée)
```

### Avis
```
POST   /reviews
GET    /users/:id/reviews
```

### Temps réel (WebSocket, namespace `/ws`)
```
event: chat:join        { salon_id }
event: chat:message     { salon_id, contenu }
event: feed:new         (push serveur → clients)
event: notification     (push serveur → client ciblé)
```

---

## 6. Arborescence des écrans (Flutter)

Navigation par **onglets** communs aux 3 profils, avec des actions supplémentaires selon le rôle.

```
Splash → Auth (inscription / connexion / OTP)
   │
   └── Coquille principale (bottom nav)
        ├── 🏠 Fil d'actualité      → LIEU en tête, puis auteur, contenu, produit lié
        ├── 🔎 Recherche/Marché     → filtres (culture, localisation, prix, dispo) + carte
        ├── 💬 Chat public          → salons (par marché/lieu), temps réel 24h
        ├── 🛒 Commandes            → acheteur: mes achats · vendeur: ventes reçues
        └── 👤 Profil               → infos, avis/notes, réglages
                                       + (vendeur) : Mes produits, Ajouter, Stock
```

Écrans additionnels : détail produit, détail profil vendeur, passer commande, paiement Mobile Money, notifications.

### Alignement avec le code existant
- `lib/main.dart` → garder, mais brancher sur un `AuthGate` (token présent ?).
- `lib/views/auth/login_page.dart` → à refaire : inscription réelle, OTP, rôle inclut `producteur`/`acheteur` (renommer `fournisseur`→`producteur` pour coller au domaine agricole).
- `lib/views/client/home_client.dart` → ⚠️ contient des **produits placeholder tech** (laptop, casque, caméra) : à remplacer par de vrais produits agricoles issus de l'API.
- `lib/views/fournisseur/home_fournisseur.dart` → base réutilisable pour l'onglet « Mes produits ».

### Arborescence de code cible
```
lib/
├── main.dart
├── core/            # config, thème, réseau (dio), routes, storage token
├── models/          # User, Product, Order, Post, ChatMessage, Review...
├── services/        # api_client, auth_service, ws_service, geo_service, payment_service
├── providers/       # état (Riverpod)
├── views/
│   ├── auth/
│   ├── feed/
│   ├── market/      # recherche + carte
│   ├── chat/
│   ├── orders/
│   ├── profile/
│   └── seller/      # produits, stock (ex-fournisseur)
└── widgets/         # composants réutilisables (carte produit, post, note…)
```

---

## 7. Traçabilité des fonctionnalités (cahier → conception)

| Fonctionnalité (cahier) | Où c'est traité |
|---|---|
| Profil producteur (cultures, saisonnalité) | `users.type_profil_producteur`, écran Profil |
| Mise en ligne produits (photo, prix, quantité, dispo) | `products`, écran Ajouter/Stock |
| Gestion stock & disponibilité | `products.quantite_disponible`, `disponibilite` |
| Suivi commandes & paiements | `orders`, `payments`, onglet Commandes |
| Recherche par culture/localisation/prix/dispo | `GET /products` filtré, onglet Marché |
| Passer commande directement | `POST /orders` |
| Négociation / chat public | `chat_messages`, WebSocket, onglet Chat |
| Suivi livraison | `orders.livraison` (complet en Phase 2 avec transporteurs) |
| Paiement Mobile Money (MTN/Moov/Celtis) | `payments`, §8 |
| Fil d'actualité **lieu en tête** | `posts.lieu_libelle` mis en avant, onglet Fil |
| Géolocalisation producteurs proches | PostGIS, `GET /users/nearby` |
| Chat temps réel 24h | WebSocket, salons publics |
| Avis & notation | `reviews`, `users.note_moyenne` |
| Notifications | `notifications` + FCM push |
| **Phase 2** : transporteurs, micro-crédit, dashboard analytique, requêtes (3 j) | modèles esquissés §4, hors périmètre Phase 01 |

---

## 8. Paiement Mobile Money — à trancher

Le cahier cite **MTN MoMo, Moov Money, Celtis** (opérateurs Bénin) + PayPal/cartes.

**Deux options :**
1. **Agrégateur** (recommandé pour démarrer) : un seul prestataire qui expose MTN + Moov + Celtis via une API unique (ex. type FedaPay, KkiaPay, très répandus au Bénin). → intégration unique, un seul webhook, réconciliation simplifiée.
2. **Intégrations directes** opérateur par opérateur : plus de contrôle et de meilleures marges, mais 3× le travail (3 API, 3 jeux de credentials, 3 webhooks) et négociation commerciale avec chaque opérateur.

**Reco Phase 01** : partir sur un **agrégateur** pour valider le flux de bout en bout, garder l'abstraction `payment_service` côté serveur pour pouvoir basculer en direct plus tard sans toucher au reste.

**Principe technique invariant** : le paiement est **asynchrone**. On `initiate` → l'utilisateur valide sur son téléphone → l'opérateur appelle notre `webhook` → on met à jour `payments.statut` et `orders.statut`. Ne jamais considérer une commande payée sans confirmation du webhook (signature vérifiée).

---

## 9. Sécurité (périmètre de Yoann)

- **Auth JWT** : `access_token` court (~15 min) + `refresh_token` long en rotation. Stockage client via `flutter_secure_storage`, jamais en clair.
- **Vérification du téléphone par OTP SMS** à l'inscription (le téléphone est l'identité + le canal de paiement).
- **Hachage mots de passe** : argon2id (ou bcrypt).
- **Webhooks paiement** : vérifier la **signature** de l'opérateur, idempotence (rejouer un webhook ne double pas la commande).
- **Rate-limiting** sur auth et OTP (anti-abus/anti-spam).
- **RGPD/GDPR** : consentement, droit à l'export et à la suppression du compte, minimisation des données de géolocalisation (ne stocker que ce qui est nécessaire).
- **Autorisation** : un vendeur ne modifie que ses produits ; un utilisateur ne voit que ses commandes. Contrôles au niveau service, pas seulement à l'UI.
- **HTTPS/WSS** partout.

---

## 10. Plan de construction (lots)

Chaque lot est une **tranche verticale livrable** (backend + front + testable de bout en bout).

| Lot | Contenu | Résultat |
|---|---|---|
| **L0 — Fondations** | Setup backend (NestJS/…), PostgreSQL+PostGIS, Docker, CI ; côté Flutter : `core/`, réseau, thème, routing, state management | Squelette qui compile des 2 côtés |
| **L1 — Auth** | Inscription tel + OTP, login JWT, refresh, profils (producteur/acheteur), `AuthGate` | Un utilisateur s'inscrit et se connecte pour de vrai |
| **L2 — Catalogue** | CRUD produits + upload photos + stock ; recherche/filtres ; remplacer les placeholders tech par du vrai | Un producteur publie, un acheteur cherche |
| **L3 — Fil + Géo** | Fil d'actualité (lieu en tête), géoloc « producteurs proches », carte | Le cœur social/local du produit |
| **L4 — Commande + Paiement** | Passer commande, statuts, intégration Mobile Money (agrégateur), webhook | Transaction complète bout en bout |
| **L5 — Chat + Avis + Notifs** | Chat public temps réel (WebSocket), avis/notes, notifications push (FCM) | Ambiance marché + confiance |
| **Phase 2** | Transporteurs, micro-crédit, dashboard analytique, onglet requêtes (3 j) | Extensions |

**Recommandation d'ordre** : L0 → L1 → L2 en priorité (ce sont les fondations sans lesquelles rien d'autre ne tient), puis L3/L4 en parallèle si l'équipe le permet.

---

## 11. Actions immédiates proposées

1. **Valider ce document** en réunion (notamment : framework backend, agrégateur vs direct pour le paiement).
2. Corriger le `README.md` (il décrit encore « O'TO », l'app de garage, pas Mnet).
3. Renommer le rôle `fournisseur` → `producteur` et retirer les produits placeholder tech.
4. Démarrer **L0 (Fondations)**.

> Une fois le doc validé, je peux enchaîner sur : mettre à jour le README, réorganiser l'arborescence `lib/`, ou générer le schéma SQL / les migrations du backend. Dites-moi par où commencer.
