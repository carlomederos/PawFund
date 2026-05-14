-- ══════════════════════════════════════════════════════════════════════════════
-- PawFund — Supabase Schema completo
-- Ejecutar en el SQL Editor de Supabase en orden descendente
-- ══════════════════════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────
-- EXTENSIONES
-- ─────────────────────────────────────────
create extension if not exists "uuid-ossp";
create extension if not exists postgis;           -- geolocalización para el mapa

-- ─────────────────────────────────────────
-- TIPOS ENUMERADOS
-- ─────────────────────────────────────────
create type donation_type    as enum ('money', 'food', 'wishlist', 'vet');
create type campaign_status  as enum ('draft', 'active', 'paused', 'completed', 'cancelled');
create type donation_status  as enum ('pending', 'confirmed', 'failed', 'refunded');
create type wishlist_status  as enum ('open', 'reserved', 'fulfilled');
create type dog_status       as enum ('available', 'adopted', 'fostered', 'medical_hold');

-- ─────────────────────────────────────────
-- TABLA: shelters
-- ─────────────────────────────────────────
create table shelters (
    id                uuid primary key default uuid_generate_v4(),
    name              text not null,
    description       text,
    city              text not null default 'Guadalajara',
    state             text not null default 'Jalisco',
    address           text,
    location          geography(point, 4326),    -- lat/lng para MapKit (PostGIS)
    phone             text,
    email             text,
    website           text,
    logo_url          text,
    cover_photo_url   text,
    verified          boolean not null default false,
    verified_at       timestamptz,
    stripe_account_id text,                       -- Stripe Connect del albergue
    created_at        timestamptz not null default now(),
    updated_at        timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: users  (extiende auth.users de Supabase)
-- ─────────────────────────────────────────
create table users (
    id             uuid primary key references auth.users(id) on delete cascade,
    email          text not null,
    name           text,
    avatar_url     text,
    city           text,
    total_donated  numeric(12,2) not null default 0,
    badges         text[] not null default '{}',  -- ['first_donation', 'streak_7', ...]
    device_token   text,                           -- APNs token para notificaciones push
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
    goal_amount     numeric(12,2),                 -- null para campañas de objetos/wishlist
    current_amount  numeric(12,2) not null default 0,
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
    id                uuid primary key default uuid_generate_v4(),
    campaign_id       uuid not null references campaigns(id) on delete restrict,
    user_id           uuid not null references users(id) on delete restrict,
    amount            numeric(12,2) not null check (amount > 0),
    type              donation_type not null,
    status            donation_status not null default 'pending',
    stripe_payment_id text unique,                 -- pi_... de Stripe (cuando se integre)
    oxxo_reference    text,                        -- referencia OXXO Pay (futuro)
    message           text,
    anonymous         boolean not null default false,
    created_at        timestamptz not null default now(),
    updated_at        timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: updates  (actualizaciones del albergue)
-- ─────────────────────────────────────────
create table updates (
    id           uuid primary key default uuid_generate_v4(),
    campaign_id  uuid not null references campaigns(id) on delete cascade,
    shelter_id   uuid not null references shelters(id) on delete cascade,
    content      text not null,
    photo_url    text,                             -- requerida para liberar fondos (Edge Function)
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
-- TABLA: dogs  (módulo adopción)
-- ─────────────────────────────────────────
create table dogs (
    id           uuid primary key default uuid_generate_v4(),
    shelter_id   uuid not null references shelters(id) on delete cascade,
    name         text not null,
    breed        text,
    age_months   int,
    personality  text[],                           -- ['playful','calm','good_with_kids',...]
    photos       text[] not null default '{}',
    status       dog_status not null default 'available',
    created_at   timestamptz not null default now(),
    updated_at   timestamptz not null default now()
);

-- ─────────────────────────────────────────
-- TABLA: favorites  (albergues guardados)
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
create index on shelters using gist (location);    -- índice espacial PostGIS

-- ══════════════════════════════════════════════════════════════════════════════
-- FUNCIONES Y TRIGGERS
-- ══════════════════════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────
-- Actualiza current_amount de la campaña al confirmarse una donación
-- ─────────────────────────────────────────
create or replace function update_campaign_amount()
returns trigger language plpgsql
security definer set search_path = '' as $$
begin
    if (TG_OP = 'INSERT' and NEW.status = 'confirmed') then
        update public.campaigns
        set current_amount = current_amount + NEW.amount,
            updated_at = now()
        where id = NEW.campaign_id;

    elsif (TG_OP = 'UPDATE'
           and OLD.status != 'confirmed'
           and NEW.status = 'confirmed') then
        update public.campaigns
        set current_amount = current_amount + NEW.amount,
            updated_at = now()
        where id = NEW.campaign_id;

    elsif (TG_OP = 'UPDATE'
           and OLD.status = 'confirmed'
           and NEW.status = 'refunded') then
        update public.campaigns
        set current_amount = greatest(0, current_amount - NEW.amount),
            updated_at = now()
        where id = NEW.campaign_id;
    end if;
    return NEW;
end;
$$;

create trigger trg_update_campaign_amount
    after insert or update of status on public.donations
    for each row execute function update_campaign_amount();

-- ─────────────────────────────────────────
-- Actualiza total_donated del usuario al confirmarse una donación
-- ─────────────────────────────────────────
create or replace function update_user_total()
returns trigger language plpgsql
security definer set search_path = '' as $$
begin
    if (TG_OP = 'INSERT' and NEW.status = 'confirmed') then
        update public.users set total_donated = total_donated + NEW.amount where id = NEW.user_id;

    elsif (TG_OP = 'UPDATE'
           and OLD.status != 'confirmed'
           and NEW.status = 'confirmed') then
        update public.users set total_donated = total_donated + NEW.amount where id = NEW.user_id;

    elsif (TG_OP = 'UPDATE'
           and OLD.status = 'confirmed'
           and NEW.status = 'refunded') then
        update public.users set total_donated = greatest(0, total_donated - NEW.amount) where id = NEW.user_id;
    end if;
    return NEW;
end;
$$;

create trigger trg_update_user_total
    after insert or update of status on public.donations
    for each row execute function update_user_total();

-- ─────────────────────────────────────────
-- Crea el perfil del usuario automáticamente al registrarse
-- Nota: security definer set search_path = '' es requerido en Supabase managed
-- ─────────────────────────────────────────
create or replace function handle_new_user()
returns trigger language plpgsql
security definer set search_path = '' as $$
begin
    insert into public.users (id, email, name)
    values (
        NEW.id,
        NEW.email,
        coalesce(NEW.raw_user_meta_data->>'name', split_part(NEW.email, '@', 1))
    )
    on conflict (id) do nothing;   -- evita duplicados si el trigger se dispara más de una vez
    return NEW;
end;
$$;

create trigger trg_on_auth_user_created
    after insert on auth.users
    for each row execute function handle_new_user();

-- ══════════════════════════════════════════════════════════════════════════════
-- STORAGE — bucket avatars
-- Ejecutar una sola vez en Supabase (o crear el bucket desde el dashboard)
-- ══════════════════════════════════════════════════════════════════════════════
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

-- Cada usuario puede subir/actualizar archivos solo en su propia carpeta (userId/*)
create policy "avatars_insert" on storage.objects
    for insert with check (
        bucket_id = 'avatars'
        and auth.role() = 'authenticated'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

create policy "avatars_update" on storage.objects
    for update using (
        bucket_id = 'avatars'
        and auth.role() = 'authenticated'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

-- Lectura pública
create policy "avatars_read" on storage.objects
    for select using (bucket_id = 'avatars');

-- ══════════════════════════════════════════════════════════════════════════════
-- ROW LEVEL SECURITY (RLS)
-- ══════════════════════════════════════════════════════════════════════════════
alter table shelters   enable row level security;
alter table users      enable row level security;
alter table campaigns  enable row level security;
alter table donations  enable row level security;
alter table updates    enable row level security;
alter table wishlist   enable row level security;
alter table dogs       enable row level security;
alter table favorites  enable row level security;

-- Shelters: lectura pública / escritura via service_role (panel admin)
create policy "shelters_read" on shelters for select using (true);

-- Users: cada usuario solo ve y edita su propio perfil
create policy "users_read_own"   on users for select using (auth.uid() = id);
create policy "users_update_own" on users for update using (auth.uid() = id);

-- Campaigns: lectura pública si están activas
create policy "campaigns_read_public" on campaigns
    for select using (status = 'active');

-- Donations: el usuario ve e inserta solo las suyas
create policy "donations_read_own"   on donations for select using (auth.uid() = user_id);
create policy "donations_insert_own" on donations for insert with check (auth.uid() = user_id);

-- Updates, Wishlist, Dogs: lectura pública
create policy "updates_read"  on updates  for select using (true);
create policy "wishlist_read" on wishlist for select using (true);
create policy "dogs_read"     on dogs     for select using (true);

-- Favorites: el usuario gestiona los suyos
create policy "favorites_select" on favorites for select using (auth.uid() = user_id);
create policy "favorites_insert" on favorites for insert with check (auth.uid() = user_id);
create policy "favorites_delete" on favorites for delete using (auth.uid() = user_id);

-- ══════════════════════════════════════════════════════════════════════════════
-- SEED — datos de prueba para desarrollo
-- ══════════════════════════════════════════════════════════════════════════════

-- Albergue verificado de prueba
insert into shelters (id, name, description, city, state, address, phone, verified)
values (
    'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
    'Patitas GDL',
    'Albergue piloto PawFund en Guadalajara. Rescatamos perros callejeros y los preparamos para adopción.',
    'Guadalajara',
    'Jalisco',
    'Av. Vallarta 1234, Guadalajara, Jalisco',
    '3312345678',
    true
);

-- Campaña activa de prueba
insert into campaigns (shelter_id, type, title, description, goal_amount, urgent, status)
values (
    'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
    'money',
    'Alimento para 30 perros este mes',
    'Necesitamos cubrir la comida de los 30 rescatados del mes pasado. Cada perro consume aprox. $150 MXN al mes en croquetas.',
    5000.00,
    true,
    'active'
);

-- Perro disponible para adopción de prueba
insert into dogs (shelter_id, name, breed, age_months, personality, status)
values (
    'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
    'Max',
    'Labrador Mestizo',
    18,
    ARRAY['playful', 'affectionate', 'good_with_kids'],
    'available'
),
(
    'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
    'Luna',
    'Mestiza',
    8,
    ARRAY['calm', 'shy', 'good_with_cats'],
    'available'
);
