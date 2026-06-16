<script lang="ts">
  import { onMount, onDestroy } from 'svelte';
  import { page } from '$app/stores';
  import { goto } from '$app/navigation';
  import { t, locale } from '$lib/i18n';
  import { config } from '$lib/config';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase, supabaseEnabled } from '$lib/supabase/client';
  import {
    getParticipantToken,
    getGuestName,
    setGuestName,
    getHostToken,
    clearLastRoom
  } from '$lib/stores/guest';
  import { defaultPreferences } from '$lib/stores/localGame';
  import type { Preferences, ResultCard, SessionFilters } from '$lib/types';
  import Button from '$lib/components/ui/Button.svelte';
  import ProviderPicker from '$lib/components/preferences/ProviderPicker.svelte';
  import PreferenceWizard from '$lib/components/preferences/PreferenceWizard.svelte';
  import SwipeDeck from '$lib/components/swipe/SwipeDeck.svelte';
  import CardContent from '$lib/components/CardContent.svelte';
  import DetailSheet from '$lib/components/DetailSheet.svelte';
  import LoadingCarousel from '$lib/components/LoadingCarousel.svelte';

  interface Participant {
    id: string;
    participant_token: string;
    display_name: string;
    is_host: boolean;
    is_online: boolean;
  }
  interface Room {
    id: string;
    code: string;
    status: string;
    host_id: string | null;
    session_id: string | null;
    filters: SessionFilters;
  }

  let code = $derived(($page.params.code ?? '').toUpperCase());
  const token = getParticipantToken();

  let phase = $state<'name' | 'lobby' | 'prefs' | 'waiting' | 'swipe' | 'matched' | 'close' | 'error'>(
    'lobby'
  );
  let room = $state<Room | null>(null);
  let participants = $state<Participant[]>([]);


  let nameInput = $state(getGuestName());
  let prefs = $state<Preferences>(defaultPreferences());
  let hostFilters = $state<SessionFilters>({ providers: [], region: config.defaultRegion });
  let cards = $state<ResultCard[]>([]);
  let finalMatch = $state<ResultCard | null>(null);
  let detail = $state<ResultCard | null>(null);
  let closeMatches = $state<ResultCard[]>([]);
  let copied = $state(false);
  let errorMsg = $state('');
  let starting = $state(false);
  let pollTimer: ReturnType<typeof setInterval> | null = null;
  let channel: ReturnType<NonNullable<ReturnType<typeof getSupabase>>['channel']> | null = null;

  let isHost = $derived(Boolean(getHostToken(code)) || room?.host_id === $currentUser?.id);
  let inviteUrl = $derived(`${config.siteUrl}/room/${code}`);
  let onlineParticipants = $derived(participants.filter((p) => p.is_online));

  onMount(async () => {
    if (!supabaseEnabled) {
      errorMsg = $t('error.generic');
      phase = 'error';
      return;
    }
    // Guests pick a display name before joining.
    if (!$currentUser && !getGuestName()) {
      phase = 'name';
      return;
    }
    await join();
  });

  onDestroy(() => {
    if (pollTimer) clearInterval(pollTimer);
    channel?.unsubscribe();
    // Best-effort leave.
    navigator.sendBeacon?.(
      '/api/room/leave',
      new Blob([JSON.stringify({ code, participantToken: token })], { type: 'application/json' })
    );
  });

  async function submitName() {
    if (nameInput.trim().length < 1) return;
    setGuestName(nameInput.trim());
    await join();
  }

  async function join() {
    const displayName = $currentUser?.username || getGuestName() || 'Guest';
    const res = await fetch('/api/room/join', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ code, participantToken: token, displayName })
    });
    if (!res.ok) {
      if (res.status === 404) {
        clearLastRoom();
        errorMsg = $t('error.room.gone');
      } else if (res.status === 409) {
        errorMsg = $t('room.full');
      } else if (res.status === 503) {
        errorMsg = $t('error.generic');
      } else {
        errorMsg = $t('error.generic');
      }
      phase = 'error';
      return;
    }
    await refresh();
    subscribe();
  }

  async function refresh() {
    const sb = getSupabase();
    if (!sb) return;
    const { data: r } = await sb.from('rooms').select('*').eq('code', code).maybeSingle();
    if (!r) {
      errorMsg = $t('error.generic');
      phase = 'error';
      return;
    }
    room = r as Room;
    hostFilters = r.filters ?? hostFilters;
    const { data: ps } = await sb
      .from('room_participants')
      .select('*')
      .eq('room_id', r.id)
      .order('joined_at');
    participants = (ps ?? []) as Participant[];
    reconcilePhase();
  }

  function reconcilePhase() {
    if (!room) return;
    if (room.status === 'lobby') {
      if (phase === 'lobby' || phase === 'name') phase = 'lobby';
    } else if (room.status === 'started' || room.status === 'playing') {
      // Game in progress: ensure we're past the lobby.
      if (phase === 'lobby') phase = 'prefs';
    }
  }

  function subscribe() {
    const sb = getSupabase();
    if (!sb || !room) return;
    channel?.unsubscribe();
    channel = sb
      .channel(`room:${room.id}`)
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'room_participants', filter: `room_id=eq.${room.id}` },
        () => refresh()
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'rooms', filter: `id=eq.${room.id}` },
        (payload) => {
          room = { ...(room as Room), ...(payload.new as Room) };
          reconcilePhase();
        }
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'swipes' },
        () => evaluateSwipes()
      )
      .subscribe();
  }

  async function copyInvite() {
    await navigator.clipboard?.writeText(inviteUrl);
    copied = true;
    setTimeout(() => (copied = false), 1600);
  }

  async function startGame() {
    starting = true;
    const res = await fetch('/api/room/start', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ code, hostToken: getHostToken(code), filters: hostFilters })
    });
    starting = false;
    if (!res.ok) {
      errorMsg = $t('error.generic');
      return;
    }
    await refresh();
    phase = 'prefs';
  }

  async function submitPrefs() {
    const sb = getSupabase();
    if (!sb || !room?.session_id) return;
    await sb
      .from('preferences')
      .upsert(
        { session_id: room.session_id, participant_token: token, payload: prefs },
        { onConflict: 'session_id,participant_token' }
      );
    phase = 'waiting';
    pollResults();
    pollTimer = setInterval(pollResults, 2500);
  }

  async function pollResults() {
    const res = await fetch('/api/room/results', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ code, locale: $locale })
    });
    if (!res.ok) return;
    const data = await res.json();
    if (data.results) {
      cards = data.results as ResultCard[];
      if (pollTimer) clearInterval(pollTimer);
      pollTimer = null;
      if (cards.length === 0) {
        errorMsg = $t('swipe.empty');
        phase = 'error';
      } else {
        phase = 'swipe';
      }
    }
  }

  async function onDecision(card: ResultCard, d: 'match' | 'skip' | 'hide') {
    const sb = getSupabase();
    if (!sb || !room?.session_id) return;
    await sb.from('swipes').upsert(
      {
        session_id: room.session_id,
        participant_token: token,
        tmdb_id: card.id,
        media_type: card.mediaType,
        direction: d
      },
      { onConflict: 'session_id,participant_token,tmdb_id,media_type' }
    );
    evaluateSwipes();
  }

  // Collective match: everyone online swiped 'match' on the same title.
  async function evaluateSwipes() {
    const sb = getSupabase();
    if (!sb || !room?.session_id || phase === 'matched' || phase === 'close') return;
    const { data } = await sb
      .from('swipes')
      .select('participant_token, tmdb_id, media_type, direction')
      .eq('session_id', room.session_id);
    if (!data) return;

    const need = onlineParticipants.length || 1;
    const matchCount = new Map<number, Set<string>>();
    for (const s of data) {
      if (s.direction !== 'match') continue;
      if (!matchCount.has(s.tmdb_id)) matchCount.set(s.tmdb_id, new Set());
      matchCount.get(s.tmdb_id)!.add(s.participant_token);
    }
    for (const [tmdbId, voters] of matchCount) {
      if (voters.size >= need) {
        finalMatch = cards.find((c) => c.id === tmdbId) ?? null;
        if (finalMatch) {
          phase = 'matched';
          persistRoomMatch('final', [finalMatch]);
          return;
        }
      }
    }

    // Close match: every participant exhausted the deck without a full match.
    const swipedByEach = new Map<string, number>();
    for (const s of data) swipedByEach.set(s.participant_token, (swipedByEach.get(s.participant_token) ?? 0) + 1);
    const everyoneDone =
      onlineParticipants.length > 0 &&
      onlineParticipants.every((p) => (swipedByEach.get(p.participant_token) ?? 0) >= cards.length);
    if (everyoneDone) {
      const top = [...matchCount.entries()]
        .map(([id, voters]) => ({ id, votes: voters.size }))
        .sort((a, b) => b.votes - a.votes)
        .slice(0, 3)
        .map((x) => cards.find((c) => c.id === x.id))
        .filter((c): c is ResultCard => Boolean(c));
      closeMatches = top.length ? top : [...cards].sort((a, b) => b.matchScore - a.matchScore).slice(0, 3);
      phase = 'close';
      persistRoomMatch('close', closeMatches);
    }
  }

  async function persistRoomMatch(kind: 'final' | 'close', items: ResultCard[]) {
    const sb = getSupabase();
    if (!sb || !$currentUser || !items.length) return;
    await sb
      .from('matches')
      .insert({ owner_id: $currentUser.id, session_id: room?.session_id, session_type: 'room', kind, items })
      .then(undefined, () => {});
  }

  function onEmpty() {
    // Wait for others; re-evaluate once everyone is done.
    phase = 'waiting';
    evaluateSwipes();
  }
</script>

<svelte:head><title>Swipe&Chill — {$t('room.lobby')} {code}</title></svelte:head>

<section class="mx-auto max-w-2xl py-6">
  {#if phase === 'name'}
    <div class="flex min-h-[60dvh] flex-col items-center justify-center gap-4 text-center">
      <h1 class="text-2xl font-bold">{$t('home.join')} · {code}</h1>
      <label for="display-name" class="sr-only">{$t('room.name.placeholder')}</label>
      <input
        id="display-name"
        bind:value={nameInput}
        placeholder={$t('room.name.placeholder')}
        maxlength="24"
        class="w-full max-w-xs rounded-full border border-[var(--color-border)] bg-black/30 px-5 py-3 text-center outline-none focus:border-[var(--color-brand)]"
      />
      <Button size="lg" onclick={submitName}>{$t('room.join.cta')} →</Button>
    </div>
  {:else if phase === 'lobby'}
    <div class="mb-6 flex items-center justify-between">
      <a href="/" class="text-sm text-[var(--color-muted)] hover:text-[var(--color-text)]">← {$t('common.back')}</a>
      <span class="text-sm text-[var(--color-faint)]">{$t('room.lobby')}</span>
    </div>

    <div class="rounded-3xl border border-[var(--color-border)] bg-[var(--color-surface)] p-6 text-center">
      <p class="text-sm text-[var(--color-faint)]">{$t('room.code')}</p>
      <p class="my-2 font-mono text-5xl font-black tracking-[0.2em] text-[var(--color-text)]">{code}</p>
      <button
        type="button"
        onclick={copyInvite}
        class="mt-2 inline-flex items-center gap-2 rounded-full border border-[var(--color-border)] px-4 py-2 text-sm text-[var(--color-muted)] hover:text-[var(--color-text)]"
      >
        {copied ? $t('room.copied') : $t('room.invite')}
      </button>
    </div>

    <div class="mt-6">
      <h2 class="mb-3 text-sm font-semibold uppercase tracking-wide text-[var(--color-faint)]">
        {participants.length}/{config.maxRoomPlayers} · {$t('common.players')}
      </h2>
      <ul class="grid gap-2 sm:grid-cols-2">
        {#each participants as p (p.id)}
          <li
            class="flex items-center gap-3 rounded-2xl border border-[var(--color-border)] bg-white/[0.02] px-4 py-3"
            class:opacity-40={!p.is_online}
          >
            <span
              class="flex h-8 w-8 items-center justify-center rounded-full bg-[var(--color-brand)] text-sm font-bold"
              >{p.display_name.slice(0, 1).toUpperCase()}</span
            >
            <span class="truncate font-medium">{p.display_name}</span>
            {#if p.is_host}<span class="ml-auto text-xs text-[var(--color-brand-2)]">HOST</span>{/if}
          </li>
        {/each}
      </ul>
    </div>

    {#if isHost}
      <div class="mt-8">
        <h3 class="mb-2 font-bold">{$t('pref.providers.title')}</h3>
        <p class="mb-3 text-sm text-[var(--color-muted)]">{$t('pref.providers.sub')}</p>
        <ProviderPicker bind:selected={hostFilters.providers} region={hostFilters.region} />
        <div class="sticky bottom-4 mt-6">
          <Button full size="lg" onclick={startGame} disabled={starting}>
            {starting ? $t('common.loading') : $t('room.start')} →
          </Button>
        </div>
      </div>
    {:else}
      <p class="mt-8 text-center text-[var(--color-muted)]">{$t('room.waiting')}</p>
    {/if}
  {:else if phase === 'prefs'}
    <div class="mx-auto max-w-2xl">
      <PreferenceWizard bind:prefs oncomplete={submitPrefs} />
    </div>
  {:else if phase === 'waiting'}
    <div class="h-[calc(100dvh-var(--nav-h))]">
      <LoadingCarousel />
    </div>
  {:else if phase === 'swipe'}
    <!-- Full-viewport stage (below the nav) so flung cards clip at the screen edge. -->
    <div class="fixed inset-x-0 bottom-0 top-[var(--nav-h)] overflow-hidden">
      <div class="mx-auto flex h-full max-w-md flex-col px-3 py-2">
        <SwipeDeck {cards} ondecision={onDecision} onempty={onEmpty} />
      </div>
    </div>
  {:else if phase === 'matched' && finalMatch}
    <div class="mx-auto flex min-h-[80dvh] max-w-md flex-col justify-center">
      <h1 class="mb-5 text-center text-4xl font-black sm:text-5xl">{$t('result.match.title')}</h1>
      <button
        type="button"
        onclick={() => (detail = finalMatch)}
        class="relative mx-auto aspect-[2/3] max-h-[64vh] w-full transition-transform active:scale-[0.99]"
        aria-label={finalMatch.title}
      >
        <CardContent card={finalMatch} />
      </button>
    </div>
  {:else if phase === 'close'}
    <div>
      <h1 class="mb-6 text-center text-3xl font-black">{$t('result.close.title')}</h1>
      <div class="grid grid-cols-3 gap-3 sm:gap-4">
        {#each closeMatches as m (m.id)}
          <button type="button" onclick={() => (detail = m)} class="text-left" aria-label={m.title}>
            <div class="overflow-hidden rounded-2xl border border-[var(--color-border)]">
              {#if m.posterUrl}<img src={m.posterUrl} alt={m.title} class="aspect-[2/3] w-full object-cover" loading="lazy" />{/if}
            </div>
            <p class="mt-1.5 truncate text-xs font-medium">{m.title}</p>
          </button>
        {/each}
      </div>
    </div>
  {:else if phase === 'error'}
    <div class="flex min-h-[60dvh] flex-col items-center justify-center gap-4 text-center">
      <h1 class="text-xl font-bold text-[var(--color-muted)]">{errorMsg}</h1>
      <Button onclick={() => goto('/')}>{$t('common.back')}</Button>
    </div>
  {/if}
</section>

{#if detail}
  <DetailSheet item={detail} onclose={() => (detail = null)} />
{/if}
