-- Row Level Security policies (spec §16).
-- Rooms + their child tables are readable by anyone holding the code (public
-- play with anonymous guests); trusted writes for orchestration go through the
-- service-role key on the server, which bypasses RLS.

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

-- Policies are dropped-then-created so this migration is safe to re-run.

-- profiles: owner-only
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
  for select using (auth.uid () = id);
drop policy if exists "profiles_upsert_own" on public.profiles;
create policy "profiles_upsert_own" on public.profiles
  for insert with check (auth.uid () = id);
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update using (auth.uid () = id);

-- user_streaming_providers: owner-only
drop policy if exists "usp_all_own" on public.user_streaming_providers;
create policy "usp_all_own" on public.user_streaming_providers
  for all using (auth.uid () = user_id) with check (auth.uid () = user_id);

-- matches: owner-only
drop policy if exists "matches_select_own" on public.matches;
create policy "matches_select_own" on public.matches
  for select using (auth.uid () = owner_id);
drop policy if exists "matches_insert_own" on public.matches;
create policy "matches_insert_own" on public.matches
  for insert with check (auth.uid () = owner_id);
drop policy if exists "matches_delete_own" on public.matches;
create policy "matches_delete_own" on public.matches
  for delete using (auth.uid () = owner_id);

-- hidden_items / temporary_hidden_items: owner-only
drop policy if exists "hidden_all_own" on public.hidden_items;
create policy "hidden_all_own" on public.hidden_items
  for all using (auth.uid () = user_id) with check (auth.uid () = user_id);
drop policy if exists "temp_hidden_all_own" on public.temporary_hidden_items;
create policy "temp_hidden_all_own" on public.temporary_hidden_items
  for all using (auth.uid () = user_id) with check (auth.uid () = user_id);

-- rooms: anyone may read (join via code). Writes happen server-side (service role).
drop policy if exists "rooms_select_all" on public.rooms;
create policy "rooms_select_all" on public.rooms
  for select using (true);

-- room_participants: readable by anyone; a participant may update/delete their
-- own row (e.g. set display name, leave). Inserts go through the server.
drop policy if exists "rp_select_all" on public.room_participants;
create policy "rp_select_all" on public.room_participants
  for select using (true);
drop policy if exists "rp_update_self" on public.room_participants;
create policy "rp_update_self" on public.room_participants
  for update using (user_id is null or auth.uid () = user_id);
drop policy if exists "rp_delete_self" on public.room_participants;
create policy "rp_delete_self" on public.room_participants
  for delete using (user_id is null or auth.uid () = user_id);

-- game_sessions / preferences / swipes: readable by anyone in the room context;
-- preferences + swipes are inserted/updated by participants for realtime play.
drop policy if exists "gs_select_all" on public.game_sessions;
create policy "gs_select_all" on public.game_sessions
  for select using (true);

drop policy if exists "pref_select_all" on public.preferences;
create policy "pref_select_all" on public.preferences
  for select using (true);
drop policy if exists "pref_insert_all" on public.preferences;
create policy "pref_insert_all" on public.preferences
  for insert with check (true);
drop policy if exists "pref_update_all" on public.preferences;
create policy "pref_update_all" on public.preferences
  for update using (true);

drop policy if exists "swipes_select_all" on public.swipes;
create policy "swipes_select_all" on public.swipes
  for select using (true);
drop policy if exists "swipes_insert_all" on public.swipes;
create policy "swipes_insert_all" on public.swipes
  for insert with check (true);
