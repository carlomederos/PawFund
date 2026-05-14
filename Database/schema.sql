-- PawFund — Supabase Schema
-- Ejecutar en el SQL Editor de Supabase en este orden

-- ─────────────────────────────────────────
-- EXTENSIONES
-- ─────────────────────────────────────────
create extension if not exists "uuid-ossp";
create extension if not exists postgis; -- para geolocalización del mapa

-- ─────────────────────────────────────────
-- TIPOS ENUMERADOS
-- ─────────────────────────────────────────
create type donation_type as enum ('money', 'food', 'wishlist', 'vet');
create type campaign_status as enum ('draft', 'active', 'paused', 'completed', 'cancelled');
create type donation_status as enum ('pending', 'confirmed', 'failed', 'refunded');
create type wishlist_status as enum ('open', 'reserved', 'fulfilled');
create type dog_status as enum ('available', 'adopted', 'fostered', 'medical_hold');

-- ─────────────────────────────────────────
-- TABLA: shelters
-- ─────────────────────────────────────────
create table shelters (
    id                 uuid primary key default uuid_generate_v4(),
    name               text not null,
    description        text,
    city               text not null default 'Guadalajara',
    state              text not null default 'Jalisco',
    address            text,
    location           geography(point, 4326),   -- lat/lng para MapKit
    phone              text,
    email              text,
    website            text,
    logo_url           text,
    cover_photo_url    text,
    verified           boolean not null default false,
    verified_at        timestamptz,
    stripe_account_id  text,                      -- Stripe Connect cuenta del albergue
    created_at         timestamptz not null default now(),
    updated_at         timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: users (extiende auth.users de Supabase)
-- ─────────────────────────────────────────
create table users (
    id             uuid primary key references auth.users(id) on delete cascade,
    email          text not null,
    name           text,
    avatar_url     text,
    city           text,
    total_donated  numeric(12, 2) not null default 0,
    badges         text[] not null default '{}',   -- ej: ['first_donation', 'streak_7']
    created_at     timestamptz not null default now(),
    updated_at     timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: campaigns
-- ─────────────────────────────────────────
create table campaigns (
    id              uuid primary key default uuid_generate_v4(),
    shelter_id      uuid not null references shelters(id) on delete cascade,
    type            donation_type not null,
    title           text not null,
    description     text,
    goal_amount     numeric(12, 2),                -- null para campañas de objetos
    current_amount  numeric(12, 2) not null default 0,
    cover_photo_url text,
    deadline        date,
    urgent          boolean not null default false,
    status          campaign_status not null default 'draft',
    created_at      timestamptz not null default now(),
    updated_at      timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: donations
-- ─────────────────────────────────────────
create table donations (
    id                  uuid primary key default uuid_generate_v4(),
    campaign_id         uuid not null references campaigns(id) on delete restrict,
    user_id             uuid not null references users(id) on delete restrict,
    amount              numeric(12, 2) not null check (amount > 0),
    type                donation_type not null,
    status              donation_status not null default 'pending',
    stripe_payment_id   text unique,               -- pi_... de Stripe
    oxxo_reference      text,                      -- referencia OXXO Pay
    message             text,
    anonymous           boolean not null default false,
    created_at          timestamptz not null default now(),
    updated_at          timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: updates (diario del albergue con foto obligatoria)
-- ─────────────────────────────────────────
create table updates (
    id           uuid primary key default uuid_generate_v4(),
    campaign_id  uuid not null references campaigns(id) on delete cascade,
    shelter_id   uuid not null references shelters(id) on delete cascade,
    content      text not null,
    photo_url    text,                             -- requerida para liberar fondos (lógica en Edge Function)
    created_at   timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: wishlist
-- ─────────────────────────────────────────
create table wishlist (
    id            uuid primary key default uuid_generate_v4(),
    shelter_id    uuid not null references shelters(id) on delete cascade,
    campaign_id   uuid references campaigns(id),   -- campaña asociada (opcional)
    name          text not null,
    description   text,
    image_url     text,
    qty_needed    int not null check (qty_needed > 0),
    qty_received  int not null default 0 check (qty_received >= 0),
    status        wishlist_status not null default 'open',
    created_at    timestamptz not null default now(),
    updated_at    timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: dogs (módulo adopción — Fase 4)
-- ─────────────────────────────────────────
create table dogs (
    id           uuid primary key default uuid_generate_v4(),
    shelter_id   uuid not null references shelters(id) on delete cascade,
    name         text not null,
    breed        text,
    age_months   int,
    personality  text[],                           -- ['playful', 'calm', 'good_with_kids']
    photos       text[] not null default '{}',
    status       dog_status not null default 'available',
    created_at   timestamptz not null default now(),
    updated_at   timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: favorites (albergues favoritos del usuario)
-- ─────────────────────────────────────────
create table favorites (
    user_id    uuid not null references users(id) on delete cascade,
    shelter_id uuid not null references shelters(id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (user_id, shelter_id)
);

-- ─────────────────────────────────────────
-- ÍNDICES
-- ─────────────────────────────────────────
create index on campaigns (shelter_id);
create index on campaigns (status);
create index on campaigns (type);
create index on campaigns (urgent) where urgent = true;
create index on donations (campaign_id);
create index on donations (user_id);
create index on donations (status);
create index on updates (campaign_id);
create index on wishlist (shelter_id);
create index on dogs (shelter_id);
create index on dogs (status);
-- índice espacial para el mapa
create index on shelters using gist (location);

-- ─────────────────────────────────────────
-- FUNCIÓN: actualizar current_amount automáticamente
-- ─────────────────────────────────────────
create or replace function update_campaign_amount()
returns trigger language plpgsql security definer as $$
begin
    if (TG_OP = 'INSERT' and NEW.status = 'confirmed') then
        update campaigns
        set current_amount = current_amount + NEW.amount,
            updated_at = now()
        where id = NEW.campaign_id;

    elsif (TG_OP = 'UPDATE'
           and OLD.status != 'confirmed'
           and NEW.status = 'confirmed') then
        update campaigns
        set current_amount = current_amount + NEW.amount,
            updated_at = now()
        where id = NEW.campaign_id;

    elsif (TG_OP = 'UPDATE'
           and OLD.status = 'confirmed'
           and NEW.status = 'refunded') then
        update campaigns
        set current_amount = greatest(0, current_amount - NEW.amount),
            updated_at = now()
        where id = NEW.campaign_id;
    end if;

    return NEW;
end;
$$;

create trigger trg_update_campaign_amount
    after insert or update of status on donations
    for each row execute function update_campaign_amount();

-- ─────────────────────────────────────────
-- FUNCIÓN: actualizar total_donated del usuario
-- ─────────────────────────────────────────
create or replace function update_user_total()
returns trigger language plpgsql security definer as $$
begin
    if (TG_OP = 'INSERT' and NEW.status = 'confirmed') then
        update users set total_donated = total_donated + NEW.amount where id = NEW.user_id;

    elsif (TG_OP = 'UPDATE'
           and OLD.status != 'confirmed'
           and NEW.status = 'confirmed') then
        update users set total_donated = total_donated + NEW.amount where id = NEW.user_id;

    elsif (TG_OP = 'UPDATE'
           and OLD.status = 'confirmed'
           and NEW.status = 'refunded') then
        update users set total_donated = greatest(0, total_donated - NEW.amount) where id = NEW.user_id;
    end if;

    return NEW;
end;
$$;

create trigger trg_update_user_total
    after insert or update of status on donations
    for each row execute function update_user_total();

-- ─────────────────────────────────────────
-- FUNCIÓN: crear perfil de usuario al registrarse
-- ─────────────────────────────────────────
create or replace function handle_new_user()
returns trigger language plpgsql security definer as $$
begin
    insert into users (id, email, name)
    values (
        NEW.id,
        NEW.email,
        coalesce(NEW.raw_user_meta_data->>'name', split_part(NEW.email, '@', 1))
    );
    return NEW;
end;
$$;

create trigger trg_on_auth_user_created
    after insert on auth.users
    for each row execute function handle_new_user();

-- ─────────────────────────────────────────
-- RLS (Row Level Security)
-- ─────────────────────────────────────────
alter table shelters   enable row level security;
alter table users      enable row level security;
alter table campaigns  enable row level security;
alter table donations  enable row level security;
alter table updates    enable row level security;
alter table wishlist   enable row level security;
alter table dogs       enable row level security;
alter table favorites  enable row level security;

-- Shelters: lectura pública, escritura solo admins (via service role)
create policy "shelters_read" on shelters for select using (true);

-- Users: cada usuario ve y edita solo su perfil
create policy "users_read_own"   on users for select using (auth.uid() = id);
create policy "users_update_own" on users for update using (auth.uid() = id);

-- Campaigns: lectura pública si están activas; el albergue gestiona las suyas
create policy "campaigns_read_public" on campaigns
    for select using (status = 'active');

-- Donations: el usuario ve sus propias donaciones
create policy "donations_read_own" on donations
    for select using (auth.uid() = user_id);

create policy "donations_insert_own" on donations
    for insert with check (auth.uid() = user_id);

-- Updates: lectura pública
create policy "updates_read" on updates for select using (true);

-- Wishlist: lectura pública
create policy "wishlist_read" on wishlist for select using (true);

-- Dogs: lectura pública
create policy "dogs_read" on dogs for select using (true);

-- Favorites: el usuario gestiona los suyos
create policy "favorites_select" on favorites for select using (auth.uid() = user_id);
create policy "favorites_insert" on favorites for insert with check (auth.uid() = user_id);
create policy "favorites_delete" on favorites for delete using (auth.uid() = user_id);

-- ─────────────────────────────────────────
-- DATOS SEMILLA (seed) — albergue de prueba
-- ─────────────────────────────────────────
insert into shelters (name, description, city, state, verified)
values (
    'Patitas GDL',
    'Albergue piloto PawFund en Guadalajara. Rescatamos perros callejeros y los preparamos para adopción.',
    'Guadalajara',
    'Jalisco',
    true
);
