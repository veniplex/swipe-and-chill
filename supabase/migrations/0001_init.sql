-- ============================================================================
-- Swipe&Chill — consolidated schema (run once on a fresh database).
--   supabase db push   (or paste into the SQL editor)
-- Includes: tables, indexes, triggers, RLS policies, and the table GRANTs the
-- Supabase API roles need. The GRANTs are REQUIRED: without them every request
-- fails with "permission denied for table …" (a privilege error, not RLS),
-- which affects both the service-role key and authenticated users.
-- ============================================================================

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Tables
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

create table if not exists public.user_streaming_providers (
  user_id uuid not null references auth.users (id) on delete cascade,
  provider_id integer not null,
  region text not null default 'DE',
  primary key (user_id, provider_id, region)
);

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

create table if not exists public.preferences (
  id uuid primary key default gen_random_uuid (),
  session_id uuid not null references public.game_sessions (id) on delete cascade,
  participant_token text not null,
  payload jsonb not null,
  created_at timestamptz not null default now(),
  unique (session_id, participant_token)
);
create index if not exists pref_session_idx on public.preferences (session_id);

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
-- Triggers / functions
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

-- Auto-create a profile on signup. Google populates `avatar_url` or `picture`.
create or replace function public.handle_new_user ()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, username, avatar_url)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name', split_part(new.email, '@', 1)),
    coalesce(new.raw_user_meta_data ->> 'avatar_url', new.raw_user_meta_data ->> 'picture')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user ();

-- Expiry cleanup helper (schedule via pg_cron: select public.cleanup_expired();)
create or replace function public.cleanup_expired ()
returns void language plpgsql security definer set search_path = public as $$
begin
  delete from public.rooms where expires_at < now();
  delete from public.temporary_hidden_items where expires_at < now();
end;
$$;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.user_streaming_providers enable row level security;
alter table public.rooms enable row level security;
alter table public.room_participants enable row level security;
alter table public.game_sessions enable row level security;
alter table public.preferences enable row level security;
alter table public.swipes enable row level security;
alter table public.matches enable row level security;
alter table public.hidden_items enable row level security;
alter table public.temporary_hidden_items enable row level security;

-- profiles: owner-only
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles for select using (auth.uid () = id);
drop policy if exists "profiles_upsert_own" on public.profiles;
create policy "profiles_upsert_own" on public.profiles for insert with check (auth.uid () = id);
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles for update using (auth.uid () = id);

-- user_streaming_providers: owner-only
drop policy if exists "usp_all_own" on public.user_streaming_providers;
create policy "usp_all_own" on public.user_streaming_providers
  for all using (auth.uid () = user_id) with check (auth.uid () = user_id);

-- matches: owner-only
drop policy if exists "matches_select_own" on public.matches;
create policy "matches_select_own" on public.matches for select using (auth.uid () = owner_id);
drop policy if exists "matches_insert_own" on public.matches;
create policy "matches_insert_own" on public.matches for insert with check (auth.uid () = owner_id);
drop policy if exists "matches_delete_own" on public.matches;
create policy "matches_delete_own" on public.matches for delete using (auth.uid () = owner_id);

-- hidden_items / temporary_hidden_items: owner-only
drop policy if exists "hidden_all_own" on public.hidden_items;
create policy "hidden_all_own" on public.hidden_items
  for all using (auth.uid () = user_id) with check (auth.uid () = user_id);
drop policy if exists "temp_hidden_all_own" on public.temporary_hidden_items;
create policy "temp_hidden_all_own" on public.temporary_hidden_items
  for all using (auth.uid () = user_id) with check (auth.uid () = user_id);

-- rooms: anyone may read (join via code); writes happen server-side (service role).
drop policy if exists "rooms_select_all" on public.rooms;
create policy "rooms_select_all" on public.rooms for select using (true);

-- room_participants: readable by anyone; a participant may update/delete their own row.
drop policy if exists "rp_select_all" on public.room_participants;
create policy "rp_select_all" on public.room_participants for select using (true);
drop policy if exists "rp_update_self" on public.room_participants;
create policy "rp_update_self" on public.room_participants
  for update using (user_id is null or auth.uid () = user_id);
drop policy if exists "rp_delete_self" on public.room_participants;
create policy "rp_delete_self" on public.room_participants
  for delete using (user_id is null or auth.uid () = user_id);

-- game_sessions / preferences / swipes: readable in room context; players write prefs+swipes.
drop policy if exists "gs_select_all" on public.game_sessions;
create policy "gs_select_all" on public.game_sessions for select using (true);
drop policy if exists "pref_select_all" on public.preferences;
create policy "pref_select_all" on public.preferences for select using (true);
drop policy if exists "pref_insert_all" on public.preferences;
create policy "pref_insert_all" on public.preferences for insert with check (true);
drop policy if exists "pref_update_all" on public.preferences;
create policy "pref_update_all" on public.preferences for update using (true);
drop policy if exists "swipes_select_all" on public.swipes;
create policy "swipes_select_all" on public.swipes for select using (true);
drop policy if exists "swipes_insert_all" on public.swipes;
create policy "swipes_insert_all" on public.swipes for insert with check (true);

-- ---------------------------------------------------------------------------
-- GRANTs — REQUIRED so the API roles can touch the tables (RLS still gates rows).
-- ---------------------------------------------------------------------------
grant usage on schema public to anon, authenticated, service_role;

grant select, insert, update, delete on all tables in schema public
  to anon, authenticated, service_role;
grant usage, select on all sequences in schema public
  to anon, authenticated, service_role;
grant execute on all functions in schema public
  to anon, authenticated, service_role;

-- Future objects created in this schema inherit the same grants.
alter default privileges in schema public
  grant select, insert, update, delete on tables to anon, authenticated, service_role;
alter default privileges in schema public
  grant usage, select on sequences to anon, authenticated, service_role;
alter default privileges in schema public
  grant execute on functions to anon, authenticated, service_role;
