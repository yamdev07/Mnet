-- Mnet — Schéma PostgreSQL de référence (Phase 01, conception).
-- Voir docs/CONCEPTION_TECHNIQUE.md §4. Nécessite l'extension PostGIS.

CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Types énumérés -----------------------------------------------------------
CREATE TYPE user_role       AS ENUM ('producteur', 'acheteur', 'admin');
CREATE TYPE product_unit    AS ENUM ('kg', 'sac', 'unite', 'regime', 'litre');
CREATE TYPE availability     AS ENUM ('disponible', 'sur_commande', 'epuise');
CREATE TYPE order_status     AS ENUM ('en_attente', 'confirmee', 'payee',
                                      'en_livraison', 'livree', 'annulee');
CREATE TYPE payment_operator AS ENUM ('mtn_momo', 'moov', 'celtis', 'carte');
CREATE TYPE payment_status   AS ENUM ('initie', 'en_cours', 'reussi',
                                      'echoue', 'rembourse');

-- Utilisateurs -------------------------------------------------------------
CREATE TABLE users (
  id                     uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  role                   user_role NOT NULL,
  nom                    text NOT NULL,
  telephone              text NOT NULL UNIQUE,   -- identifiant principal
  email                  text UNIQUE,
  password_hash          text NOT NULL,
  localisation           geography(Point, 4326),
  adresse_texte          text,
  type_profil_producteur jsonb,                  -- cultures, saisonnalité...
  note_moyenne           numeric(2,1) NOT NULL DEFAULT 0,
  verifie                boolean NOT NULL DEFAULT false,
  created_at             timestamptz NOT NULL DEFAULT now(),
  updated_at             timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_users_localisation ON users USING gist (localisation);

-- Produits -----------------------------------------------------------------
CREATE TABLE products (
  id                   uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  vendeur_id           uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  titre                text NOT NULL,
  type_culture         text NOT NULL,
  description          text,
  prix                 numeric(12,2) NOT NULL,
  unite                product_unit NOT NULL,
  quantite_disponible  numeric(12,2) NOT NULL DEFAULT 0,
  disponibilite        availability NOT NULL DEFAULT 'disponible',
  saisonnalite         text,
  localisation         geography(Point, 4326),
  photos               text[] NOT NULL DEFAULT '{}',
  actif                boolean NOT NULL DEFAULT true,
  created_at           timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_products_type_culture ON products (type_culture);
CREATE INDEX idx_products_localisation ON products USING gist (localisation);

-- Fil d'actualité ----------------------------------------------------------
CREATE TABLE posts (
  id           uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  auteur_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  lieu_libelle text NOT NULL,                    -- mis en tête côté UI
  localisation geography(Point, 4326),
  contenu      text NOT NULL,
  product_id   uuid REFERENCES products(id) ON DELETE SET NULL,
  photos       text[] NOT NULL DEFAULT '{}',
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_posts_created_at ON posts (created_at DESC);

-- Commandes ----------------------------------------------------------------
CREATE TABLE orders (
  id            uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  acheteur_id   uuid NOT NULL REFERENCES users(id),
  vendeur_id    uuid NOT NULL REFERENCES users(id),
  montant_total numeric(12,2) NOT NULL DEFAULT 0,
  statut        order_status NOT NULL DEFAULT 'en_attente',
  livraison     jsonb,
  created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE order_items (
  id            uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id      uuid NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id    uuid NOT NULL REFERENCES products(id),
  titre         text NOT NULL,
  quantite      numeric(12,2) NOT NULL,
  unite         product_unit NOT NULL,
  prix_unitaire numeric(12,2) NOT NULL           -- prix figé à l'achat
);

-- Paiements ----------------------------------------------------------------
CREATE TABLE payments (
  id               uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id         uuid NOT NULL REFERENCES orders(id),
  operateur        payment_operator NOT NULL,
  montant          numeric(12,2) NOT NULL,
  statut           payment_status NOT NULL DEFAULT 'initie',
  ref_externe      text,
  callback_payload jsonb,
  created_at       timestamptz NOT NULL DEFAULT now()
);

-- Chat public --------------------------------------------------------------
CREATE TABLE chat_rooms (
  id     uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  nom    text NOT NULL,
  lieu   text
);

CREATE TABLE chat_messages (
  id         uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  salon_id   uuid NOT NULL REFERENCES chat_rooms(id) ON DELETE CASCADE,
  auteur_id  uuid NOT NULL REFERENCES users(id),
  contenu    text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_chat_messages_salon ON chat_messages (salon_id, created_at);

-- Avis & notation ----------------------------------------------------------
CREATE TABLE reviews (
  id          uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  auteur_id   uuid NOT NULL REFERENCES users(id),
  cible_id    uuid NOT NULL REFERENCES users(id),
  order_id    uuid REFERENCES orders(id),
  note        int NOT NULL CHECK (note BETWEEN 1 AND 5),
  commentaire text,
  created_at  timestamptz NOT NULL DEFAULT now()
);

-- Notifications ------------------------------------------------------------
CREATE TABLE notifications (
  id         uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type       text NOT NULL,
  titre      text NOT NULL,
  message    text NOT NULL,
  lu         boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);
