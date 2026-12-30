<script lang="ts">
  import { Check, UserPlus } from '@lucide/svelte';
  import { onMount } from 'svelte';
  import { page } from '$app/state';
  import { PUBLIC_SITE_URL } from '$app/env/public';
  import { errorKey } from '#lib/client/api.ts';
  import { guestName, lastRoom } from '#lib/client/identity.ts';
  import { library } from '#lib/client/library.svelte.ts';
  import { RoomClient } from '#lib/client/room.svelte.ts';
  import { toast } from '#lib/client/toast.svelte.ts';
  import { MAX_PLAYERS, TIME_LIMITS } from '#lib/constants.ts';
  import { getLocale, t } from '#lib/i18n/index.ts';
  import { defaultPreferences } from '#lib/preferences.ts';
  import { titleKey, type Decision, type Preferences, type ResultCard } from '#lib/types.ts';
  import Button from '#lib/components/Button.svelte';
  import Choice from '#lib/components/Choice.svelte';
  import Countdown from '#lib/components/Countdown.svelte';
  import Loading from '#lib/components/Loading.svelte';
  import PreferenceSteps from '#lib/components/PreferenceSteps.svelte';
  import ProviderPicker from '#lib/components/ProviderPicker.svelte';
  import Result from '#lib/components/Result.svelte';
  import SwipeDeck from '#lib/components/SwipeDeck.svelte';

  const code = (page.params.code ?? '').toUpperCase();
  const room = new RoomClient(code, getLocale);

  let stage = $state<'loading' | 'name' | 'inside' | 'error'>('loading');
  let name = $state('');
  let busy = $state(false);
  let failure = $state('');
  let preferences = $state<Preferences>(defaultPreferences(getLocale()));
  /** What this player swiped, newest last, for undo. */
  let history = $state<{ card: ResultCard; decision: Decision }[]>([]);
  let recordedRound = '';
  /** Minutes, or empty for none. */
  let timeLimit = $state('');

  const live = $derived(room.state);
  const me = $derived(live?.players.find((p) => p.isMe));
  // Swiped cards may be undone out of deck order, so the deck is what is left plus the last one.
  const remaining = $derived(live?.cards.filter((card) => !live.swiped.includes(titleKey(card))) ?? []);
  const last = $derived(history.at(-1));
  const deck = $derived(last ? [last.card, ...remaining] : remaining);

  onMount(() => {
    library.load();
    name = library.name || guestName.get();
    if (name) enter();
    else stage = 'name';
    return () => room.leave();
  });

  // The browser may keep the page to come back to, so it must not stop for good.
  const hide = () => room.stepOut();
  const back = () => document.visibilityState === 'visible' && stage === 'inside' && room.refresh();

  async function enter() {
    stage = 'loading';
    try {
      await room.join(name.trim());
      if (!library.name) guestName.set(name.trim());
      lastRoom.set(code);
      timeLimit = String(room.state?.filters.timeLimit ?? '');
      stage = 'inside';
    } catch (cause) {
      fail(cause);
    }
  }

  function fail(cause: unknown) {
    lastRoom.clear();
    failure = t(errorKey(cause));
    stage = 'error';
  }

  $effect(() => {
    if (room.lost) fail(room.lost);
  });

  // A new round starts with a clean slate; a finished one goes into the history.
  let currentRound: string | null = null;
  $effect(() => {
    if (!live) return;
    if (live.roundId !== currentRound) {
      currentRound = live.roundId;
      history = [];
      preferences = { ...defaultPreferences(getLocale()), ...library.preferences, watchLanguage: getLocale() };
    }
    if (live.phase === 'finished' && live.outcome && live.outcome.kind !== 'empty' && live.roundId && recordedRound !== live.roundId) {
      recordedRound = live.roundId;
      library.addMatch({ roundId: live.roundId, source: 'room', kind: live.outcome.kind, items: live.outcome.items });
    }
  });

  async function act(action: () => Promise<void>) {
    busy = true;
    try {
      await action();
    } catch (cause) {
      toast.error(t(errorKey(cause)));
    }
    busy = false;
  }

  const start = () => act(() => room.start({ providers: library.providers, region: 'DE', timeLimit: Number(timeLimit) || null }));
  const submit = () => {
    const answers = $state.snapshot(preferences);
    library.setPreferences(answers);
    return act(() => room.submit(answers, library.hiddenKeys()));
  };

  function decide(card: ResultCard, decision: Decision) {
    history = [...history, { card, decision }];
    if (decision === 'seen') library.hide(card, 'seen');
    room.swipe(card, decision).catch((cause) => {
      history = history.filter((h) => h.card !== card);
      toast.error(t(errorKey(cause)));
    });
  }
  function undo(card: ResultCard) {
    const entry = history.at(-1);
    if (entry?.card !== card) return;
    history = history.slice(0, -1);
    if (entry.decision === 'seen') library.unhide(card, 'seen');
    room.swipe(card, null).catch((cause) => toast.error(t(errorKey(cause))));
  }

  async function invite() {
    const url = `${PUBLIC_SITE_URL}/room/${code}`;
    const text = t('room.invite.text', { code });
    if (navigator.share) await navigator.share({ text, url }).catch(() => {});
    else {
      await navigator.clipboard.writeText(url);
      toast.info(t('common.copied'));
    }
  }
</script>

<svelte:window onpagehide={hide} onpageshow={back} />
<svelte:document onvisibilitychange={back} />
<svelte:head><title>{t('room.title', { code })} · Swipe&Chill</title></svelte:head>

{#snippet playerList(showReady: boolean)}
  <ul class="grid w-full gap-2">
    {#each live?.players ?? [] as player (player.id)}
      <li class={['flex min-h-14 items-center gap-3 rounded-2xl bg-surface px-4 text-left', !player.isOnline && 'opacity-50']}>
        <span class="grid size-9 place-items-center rounded-full bg-raised font-bold text-burn" aria-hidden="true">{player.name[0]?.toUpperCase()}</span>
        <span class="min-w-0 flex-1 truncate font-semibold">{player.name}</span>
        <span class="text-sm text-muted">
          {[player.isMe && t('room.you'), player.isHost && t('room.host'), !player.isOnline && t('room.offline')].filter(Boolean).join(', ')}
        </span>
        {#if showReady && player.isReady}<Check size={18} class="text-like" aria-hidden="true" />{/if}
      </li>
    {/each}
  </ul>
{/snippet}

{#if stage === 'loading'}
  <div class="stage"></div>
{:else if stage === 'name'}
  <form class="stage justify-center gap-5" onsubmit={(event) => (event.preventDefault(), enter())}>
    <h1 class="text-3xl font-extrabold">{t('room.name.title')}</h1>
    <!-- svelte-ignore a11y_autofocus -->
    <input class="field" bind:value={name} maxlength="24" required autofocus autocomplete="nickname" aria-label={t('room.name')} placeholder={t('room.name')} />
    <Button type="submit" disabled={!name.trim()}>{t('room.enter')}</Button>
  </form>
{:else if stage === 'error'}
  <section class="stage items-center justify-center gap-6 text-center">
    <h1 class="text-2xl font-extrabold" role="alert">{failure}</h1>
    <Button href="/">{t('common.home')}</Button>
  </section>
{:else if live}
  {#if !room.connected}
    <p class="fixed inset-x-0 top-14 z-30 bg-raised px-4 py-2 text-center text-sm font-medium" role="status">{t('room.reconnecting')}</p>
  {/if}

  {#if live.phase === 'lobby'}
    <section class="stage">
      <h1 class="mt-5 text-center">
        <span class="block text-sm font-medium tracking-normal text-muted">{t('home.code')}</span>
        <span class="mt-1 block pl-[0.14em] text-[clamp(2.75rem,14vw,4.25rem)] leading-tight font-extrabold tracking-[0.14em]">{code}</span>
      </h1>
      <Button variant="surface" class="mt-4 self-center" onclick={invite}><UserPlus size={19} aria-hidden="true" />{t('room.invite')}</Button>
      <h2 class="mt-9 mb-3 text-sm font-medium tracking-normal text-muted">{t('room.players', { n: live.players.length, max: MAX_PLAYERS })}</h2>
      {@render playerList(false)}
      {#if me?.isHost}
        <h2 class="mt-9 text-xl font-bold">{t('setup.providers')}</h2>
        <p class="mt-1 mb-4 text-muted">{t('setup.providers.hint')}</p>
        <ProviderPicker selected={library.providers} ontoggle={(id, on) => library.setProvider(id, on)} />
        <h2 class="mt-9 mb-4 text-xl font-bold">{t('room.time')}</h2>
        <Choice
          label={t('room.time.hint')}
          options={[{ value: '', label: t('room.time.none') }, ...TIME_LIMITS.map((n) => ({ value: String(n), label: t('card.minutes', { n }) }))]}
          bind:value={timeLimit}
        />
        <div class="sticky bottom-0 -mx-5 mt-auto bg-void px-5 pt-5 pb-3.5">
          <Button class="w-full" onclick={start} disabled={busy}>{t('room.start')}</Button>
        </div>
      {:else}
        <p class="mt-9 text-center text-muted" role="status">{t('room.waiting.host')}</p>
      {/if}
    </section>
  {:else if live.phase === 'preferences' && !me?.isReady}
    {#if busy}
      <Loading />
    {:else}
      <PreferenceSteps bind:preferences ondone={submit} />
    {/if}
  {:else if live.phase === 'preferences'}
    <Loading text={t('room.waiting.prefs')}>{@render playerList(true)}</Loading>
  {:else if live.phase === 'swiping' && remaining.length}
    <section class="stage overflow-x-clip">
      {#if live.endsAt}<Countdown endsAt={live.endsAt} onend={room.refresh} />{/if}
      <SwipeDeck cards={deck} position={last ? 1 : 0} ondecision={decide} onundo={undo} />
    </section>
  {:else if live.phase === 'swiping'}
    <section class="stage items-center justify-center gap-6 text-center">
      <h1 class="text-2xl font-extrabold" role="status">{t('room.waiting.swipes')}</h1>
      {#if live.endsAt}<Countdown endsAt={live.endsAt} onend={room.refresh} />{/if}
      <ul class="grid w-full max-w-sm gap-4 text-left">
        {#each live.players.filter((p) => p.isOnline) as player (player.id)}
          <li>
            <p class="mb-1.5 flex justify-between text-sm font-medium"><span>{player.name}</span><span class="text-muted tabular-nums">{t('swipe.progress', { n: player.swiped, total: live.cards.length })}</span></p>
            <div class="h-1.5 overflow-hidden rounded-full bg-raised"><div class="h-full origin-left rounded-full bg-like transition-transform duration-500" style:transform="scaleX({player.swiped / live.cards.length})"></div></div>
          </li>
        {/each}
      </ul>
    </section>
  {:else if live.outcome}
    <Result outcome={live.outcome}>
      {#snippet actions()}
        {#if me?.isHost}
          <Button variant="surface" onclick={start} disabled={busy}>{t('result.again')}</Button>
        {:else}
          <p class="self-center text-sm text-muted">{t('room.waiting.next')}</p>
        {/if}
      {/snippet}
    </Result>
  {/if}
{/if}
