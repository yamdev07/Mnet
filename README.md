# Mnet — Mise en relation Acheteurs & Vendeurs agricoles

**Mnet** est une application **mobile (Flutter)** et **web responsive** qui connecte
directement **producteurs, coopératives et acheteurs** (grossistes, transformateurs,
restaurateurs, particuliers) afin de fluidifier les chaînes de valeur agricoles.

> Phase 01 — Conception. La conception technique complète est dans
> [`docs/CONCEPTION_TECHNIQUE.md`](docs/CONCEPTION_TECHNIQUE.md).

---

## 🎯 Fonctionnalités

### Côté vendeur (producteur / entreprise)
- Profil producteur (localisation, cultures, saisonnalité)
- Mise en ligne des produits (prix, quantité, unité, disponibilité)
- Gestion de stock et de disponibilité
- Suivi des commandes reçues

### Côté acheteur
- Recherche par culture, localisation, prix, disponibilité
- Passage de commande directe
- Négociation via le chat public
- Paiement Mobile Money (MTN MoMo, Moov, Celtis) *(à venir)*

### Communes aux deux profils
- **Fil d'actualité** — le **lieu** est affiché en tête de chaque publication
- **Géolocalisation** — trouver les producteurs proches
- **Chat public temps réel** — ambiance marché, 24h
- **Avis & notation** — fiabilité des vendeurs et acheteurs
- **Notifications** — offres, commandes, livraisons

---

## 🛠 Stack

- **Flutter / Dart** — mobile (Android d'abord, iOS ensuite) + web responsive
- **Backend custom** avec authentification **JWT** — voir [`backend/`](backend/)
- **PostgreSQL + PostGIS** (géolocalisation), **Redis** (temps réel),
  **WebSocket** (chat / fil)
- **Mobile Money** via agrégateur (MTN MoMo, Moov, Celtis)

---

## 📂 Structure du code (Flutter)

```
lib/
├── main.dart            # Point d'entrée
├── core/                # config, thème, réseau, stockage token, utils
├── models/              # User, Product, Order, Post, ChatMessage, Review...
├── services/            # auth, produits, fil, commandes, chat, avis, géo
│   └── mock/            # données simulées (app fonctionnelle sans backend)
├── views/               # écrans (auth, feed, market, chat, orders, profile, seller)
└── widgets/             # composants réutilisables (cartes, badges, notes)
```

> `AppConfig.useMockData = true` permet de lancer l'app **sans backend** :
> les services renvoient des données en mémoire. Passer à `false` une fois
> l'API disponible.

---

## 🚀 Installation

```bash
git clone https://github.com/yamdev07/Mnet.git
cd Mnet
flutter pub get
flutter run
```

---

## 🗺️ Plan de construction

Voir le détail dans [`docs/CONCEPTION_TECHNIQUE.md`](docs/CONCEPTION_TECHNIQUE.md) (§10).

| Lot | Contenu |
|---|---|
| L0 | Fondations (setup backend + squelette Flutter) |
| L1 | Authentification (inscription tel + OTP, JWT) |
| L2 | Catalogue (produits, stock, recherche) |
| L3 | Fil d'actualité + géolocalisation |
| L4 | Commande + paiement Mobile Money |
| L5 | Chat public + avis + notifications |
| Phase 2 | Transporteurs, micro-crédit, dashboard analytique, requêtes |

---

## 👥 Équipe
- Développement : Yoann (yamd) & équipe
- Sécurité (auth, paiements, RGPD) : Yoann
