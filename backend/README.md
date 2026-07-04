# Mnet — Backend (API custom)

API custom pour Mnet, avec authentification **JWT**. Ce dossier contient la
conception du backend décrit dans [`../docs/CONCEPTION_TECHNIQUE.md`](../docs/CONCEPTION_TECHNIQUE.md).

## Stack cible
- **NestJS** (Node.js + TypeScript) — recommandation par défaut (voir §3 du doc)
- **PostgreSQL 16 + PostGIS** — données + géolocalisation
- **Redis** — pub/sub temps réel (chat, fil) + cache
- **Object storage** (MinIO / S3 / R2) — photos produits
- **WebSocket** (`/ws`) — chat public, fil temps réel, notifications

## Contenu de ce dossier
| Fichier | Rôle |
|---|---|
| `schema.sql` | Schéma PostgreSQL de référence (tables + index + PostGIS) |
| `prisma/schema.prisma` | Modèle Prisma équivalent (si ORM Prisma retenu) |

## Points d'attention sécurité (périmètre Yoann)
- JWT access (~15 min) + refresh en rotation, hachage argon2id des mots de passe.
- Webhooks paiement Mobile Money : **signature vérifiée** + idempotence.
- Autorisations au niveau service (un vendeur ne modifie que ses produits).
- RGPD : export et suppression de compte.

> Ce dossier est de la **conception** (Phase 01). L'implémentation démarre au
> lot L0 « Fondations » du plan de construction.
