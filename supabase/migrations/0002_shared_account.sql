-- ============================================================================
-- Swipe&Chill — one account for web and iOS, server-side rooms.
--   * hidden titles keep their title + poster, so every device can show them
--   * matches get a client-chosen round id, so syncing twice never duplicates
--   * room tables are only reachable through the server API (service role);
--     before this, anyone with the public key could read host/participant tokens
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Account data
-- ---------------------------------------------------------------------------
alter table public.hidden_items
  add column if not exists title text not null default '',
  add column if not exists poster_url text;

alter table public.temporary_hidden_items
  add column if not exists title text not null default '',
  add column if not exists poster_url text;

alter table public.matches
  add column if not exists round_id uuid not null default gen_random_uuid ();
create unique index if not exists matches_owner_round_idx on public.matches (owner_id, round_id);

-- ---------------------------------------------------------------------------
-- Rooms
-- ---------------------------------------------------------------------------
alter table public.room_participants
  add column if not exists last_seen_at timestamptz not null default now();

-- Titles this player has already seen or skipped ("movie:123"), left out of the deck.
alter table public.preferences
  add column if not exists hidden text[] not null default '{}';

-- { "kind": "final" | "close" | "empty", "items": [...], "votes": {...} }
alter table public.game_sessions
  add column if not exists outcome jsonb;

-- ---------------------------------------------------------------------------
-- Lock the room tables down to the service role
-- ---------------------------------------------------------------------------
drop policy if exists "rooms_select_all" on public.rooms;
drop policy if exists "rp_select_all" on public.room_participants;
drop policy if exists "rp_update_self" on public.room_participants;
drop policy if exists "rp_delete_self" on public.room_participants;
drop policy if exists "gs_select_all" on public.game_sessions;
drop policy if exists "pref_select_all" on public.preferences;
drop policy if exists "pref_insert_all" on public.preferences;
drop policy if exists "pref_update_all" on public.preferences;
drop policy if exists "swipes_select_all" on public.swipes;
drop policy if exists "swipes_insert_all" on public.swipes;

revoke all on public.rooms, public.room_participants, public.game_sessions,
  public.preferences, public.swipes from anon, authenticated;

revoke execute on function public.cleanup_expired () from public, anon, authenticated;
