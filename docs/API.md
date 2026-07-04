# Mnet — Référence API (v1)

Base : `/api/v1` · Auth : `Authorization: Bearer <access_token>` (JWT).
Voir la conception complète dans [CONCEPTION_TECHNIQUE.md](CONCEPTION_TECHNIQUE.md).

## Authentification
| Méthode | Chemin | Corps | Réponse |
|---|---|---|---|
| POST | `/auth/register` | `{ nom, telephone, password, role }` | `{ otp_envoye: true }` |
| POST | `/auth/verify-otp` | `{ telephone, code }` | `{ access_token, refresh_token, user }` |
| POST | `/auth/login` | `{ telephone, password }` | `{ access_token, refresh_token, user }` |
| POST | `/auth/refresh` | `{ refresh_token }` | `{ access_token }` |
| POST | `/auth/logout` | — | `204` |

## Utilisateurs
| Méthode | Chemin | Notes |
|---|---|---|
| GET | `/users/me` | Profil courant |
| PATCH | `/users/me` | Maj profil, localisation, cultures |
| GET | `/users/:id` | Profil public + note moyenne |
| GET | `/users/nearby?lat=&lng=&rayon=` | Producteurs proches (PostGIS) |

## Catalogue
| Méthode | Chemin | Notes |
|---|---|---|
| GET | `/products?type=&lat=&lng=&prix_max=&dispo=` | Recherche / filtres |
| POST | `/products` | (vendeur) créer une offre |
| PATCH | `/products/:id` | Maj prix / stock / disponibilité |
| DELETE | `/products/:id` | Retirer une offre |

## Fil d'actualité
| Méthode | Chemin | Notes |
|---|---|---|
| GET | `/feed?lat=&lng=` | Posts triés récents ; **lieu en tête** côté UI |
| POST | `/feed` | Publier |

## Commandes & paiement
| Méthode | Chemin | Notes |
|---|---|---|
| POST | `/orders` | Passer commande |
| GET | `/orders?role=acheteur\|vendeur` | Lister |
| PATCH | `/orders/:id/status` | Changer le statut |
| POST | `/payments/initiate` | Déclenche le paiement Mobile Money |
| POST | `/payments/webhook/:operateur` | Callback opérateur (signature vérifiée, non authentifié) |

## Avis
| Méthode | Chemin | Notes |
|---|---|---|
| POST | `/reviews` | Noter (1–5) + commentaire |
| GET | `/users/:id/reviews` | Avis d'un utilisateur |

## Temps réel — WebSocket (`/ws`)
| Événement | Sens | Charge utile |
|---|---|---|
| `chat:join` | client → serveur | `{ salon_id }` |
| `chat:message` | client → serveur | `{ salon_id, contenu }` |
| `feed:new` | serveur → clients | `Post` |
| `notification` | serveur → client | `AppNotification` |
