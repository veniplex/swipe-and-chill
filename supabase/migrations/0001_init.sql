-- Swipe&Chill initial schema, RLS, indexes (spec §16).
-- Run with the Supabase CLI: `supabase db push` or paste into the SQL editor.

-- ---------------------------------------------------------------------------
-- Extensions
-- ---------------------------------------------------------------------------
create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- profiles  (1:1 with auth.users)
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text,
  avatar_url text,
  language text not null default 'de',
  last_preferences jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- user_streaming_providers
-- ---------------------------------------------------------------------------
create table if not exists public.user_streaming_providers (
  user_id uuid not null references auth.users (id) on delete cascade,
  provider_id integer not null,
  region text not null default 'DE',
  primary key (user_id, provider_id, region)
);

-- ---------------------------------------------------------------------------
-- rooms
-- ---------------------------------------------------------------------------
create table if not exists public.rooms (
  id uuid primary key default gen_random_uuid (),
  code text not null unique,
  host_id uuid references auth.users (id) on delete set null,
  host_token text,                       -- guest host secret (when no auth user)
  status text not null default 'lobby',  -- lobby | locked | started | finished
  filters jsonb not null default '{"providers":[],"region":"DE"}'::jsonb,
  session_id uuid,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours')
);
create index if not exists rooms_code_idx on public.rooms (code);
create index if not exists rooms_expires_idx on public.rooms (expires_at);

-- ---------------------------------------------------------------------------
-- room_participants
-- ---------------------------------------------------------------------------
create table if not exists public.room_participants (
  id uuid primary key default gen_random_uuid (),
  room_id uuid not null references public.rooms (id) on delete cascade,
  user_id uuid references auth.users (id) on delete cascade,
  participant_token text not null,       -- stable per-guest client id
  display_name text not null default 'Guest',
  is_host boolean not null default false,
  is_online boolean not null default true,
  joined_at timestamptz not null default now(),
  unique (room_id, participant_token)
);
create index if not exists rp_room_idx on public.room_participants (room_id);

-- ---------------------------------------------------------------------------
-- game_sessions
-- ---------------------------------------------------------------------------
create table if not exists public.game_sessions (
  id uuid primary key default gen_random_uuid (),
  type text not null default 'local',    -- local | room
  room_id uuid references public.rooms (id) on delete cascade,
  owner_id uuid references auth.users (id) on delete set null,
  status text not null default 'preferences', -- preferences | playing | finished
  result_order jsonb,                    -- ordered list of result cards (shared)
  created_at timestamptz not null default now()
);
create index if not exists gs_room_idx on public.game_sessions (room_id);

-- ---------------------------------------------------------------------------
-- preferences  (one row per participant per session)
-- ---------------------------------------------------------------------------
create table if not exists public.preferences (
  id uuid primary key default gen_random_uuid (),
  session_id uuid not null references public.game_sessions (id) on delete cascade,
  participant_token text not null,
  payload jsonb not null,
  created_at timestamptz not null default now(),
  unique (session_id, participant_token)
);
create index if not exists pref_session_idx on public.preferences (session_id);

-- ---------------------------------------------------------------------------
-- swipes
-- ---------------------------------------------------------------------------
create table if not exists public.swipes (
  id uuid primary key default gen_random_uuid (),
  session_id uuid not null references public.game_sessions (id) on delete cascade,
  participant_token text not null,
  tmdb_id integer not null,
  media_type text not null,
  direction text not null,               -- match | skip | hide
  created_at timestamptz not null default now(),
  unique (session_id, participant_token, tmdb_id, media_type)
);
create index if not exists swipes_session_idx on public.swipes (session_id);

-- ---------------------------------------------------------------------------
-- matches  (final / close — only these persist for logged-in users)
-- ---------------------------------------------------------------------------
create table if not exists public.matches (
  id uuid primary key default gen_random_uuid (),
  owner_id uuid not null references auth.users (id) on delete cascade,
  session_id uuid,
  session_type text not null default 'local',  -- local | room
  kind text not null,                    -- final | close
  items jsonb not null,
  created_at timestamptz not null default now()
);
create index if not exists matches_owner_idx on public.matches (owner_id, created_at desc);

-- ---------------------------------------------------------------------------
-- hidden_items (permanent) + temporary_hidden_items (24h)
-- ---------------------------------------------------------------------------
create table if not exists public.hidden_items (
  user_id uuid not null references auth.users (id) on delete cascade,
  tmdb_id integer not null,
  media_type text not null,
  created_at timestamptz not null default now(),
  primary key (user_id, tmdb_id, media_type)
);

create table if not exists public.temporary_hidden_items (
  user_id uuid not null references auth.users (id) on delete cascade,
  tmdb_id integer not null,
  media_type text not null,
  expires_at timestamptz not null default (now() + interval '24 hours'),
  primary key (user_id, tmdb_id, media_type)
);
create index if not exists temp_hidden_expires_idx on public.temporary_hidden_items (expires_at);

-- ---------------------------------------------------------------------------
-- updated_at trigger for profiles
-- ---------------------------------------------------------------------------
create or replace function public.touch_updated_at ()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at ();

-- ---------------------------------------------------------------------------
-- Auto-create a profile when a new auth user signs up
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user ()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, username, avatar_url)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name', split_part(new.email, '@', 1)),
    new.raw_user_meta_data ->> 'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user ();

-- ---------------------------------------------------------------------------
-- Expiry cleanup helper (call from a scheduled job / pg_cron)
-- ---------------------------------------------------------------------------
create or replace function public.cleanup_expired ()
returns void language plpgsql security definer set search_path = public as $$
begin
  delete from public.rooms where expires_at < now();
  delete from public.temporary_hidden_items where expires_at < now();
end;
$$;
