<script lang="ts">
  import { Minus, Plus } from '@lucide/svelte';
  import { onMount } from 'svelte';
  import { goto } from '$app/navigation';
  import { page } from '$app/state';
  import { api, errorKey } from '#lib/client/api.ts';
  import { library } from '#lib/client/library.svelte.ts';
  import { MAX_PLAYERS, REFILL_BELOW } from '#lib/constants.ts';
  import { getLocale, t } from '#lib/i18n/index.ts';
  import { defaultPreferences } from '#lib/preferences.ts';
  import { titleKey, type Decision, type Preferences, type ResultCard, type RoomOutcome } from '#lib/types.ts';
  import Button from '#lib/components/Button.svelte';
  import Loading from '#lib/components/Loading.svelte';
  import PreferenceSteps from '#lib/components/PreferenceSteps.svelte';
  import ProviderPicker from '#lib/components/ProviderPicker.svelte';
  import Result from '#lib/components/Result.svelte';
  import SwipeDeck from '#lib/components/SwipeDeck.svelte';

  type Stage = 'setup' | 'handover' | 'preferences' | 'loading' | 'swipe' | 'result' | 'error';

  /** Everything needed to continue after a reload. */
  interface Game {
    stage: Stage;
    surprise: boolean;
    players: number;
    /** Index of the person answering right now. */
    turn: number;
    preferences: Preferences[];
    roundId: string;
    cards: ResultCard[];
    /** No more titles to deal. */
    complete: boolean;
    position: number;
    decisions: Decision[];
    outcome: RoomOutcome | null;
    /** Matches of earlier rounds, so the next one brings something new. */
    matched: string[];
  }

  const STORAGE = 'sc:game';
  const MIN_LOADING_MS = 1200; // long enough to read, short enough not to annoy

  const surprise = page.url.searchParams.has('surprise');
  let ready = $state(false);
  let problem = $state('');
  let game = $state<Game>(newGame());

  function newGame(): Game {
    return {
      stage: 'setup',
      surprise,
      players: 2,
      turn: 0,
      preferences: [],
      roundId: '',
      cards: [],
      complete: false,
      position: 0,
      decisions: [],
      outcome: null,
      matched: []
    };
  }

  onMount(() => {
    library.load();
    try {
      const saved = JSON.parse(sessionStorage.getItem(STORAGE) ?? 'null') as Game | null;
      if (saved && saved.surprise === surprise && saved.stage !== 'result') game = { ...newGame(), ...saved };
    } catch {
      /* start fresh */
    }
    ready = true;
    if (game.surprise && game.stage === 'setup') {
      game.preferences = [{ ...defaultPreferences(getLocale()), chaos: true }];
      deal();
    } else if (game.stage === 'loading' || game.stage === 'error') deal();
  });

  $effect(() => {
    if (ready) sessionStorage.setItem(STORAGE, JSON.stringify(game));
  });

  function begin() {
    const fresh = () => defaultPreferences(getLocale());
    // The device's owner usually goes first, so their last answers are the start.
    game.preferences = Array.from({ length: game.players }, (_, i) =>
      i === 0 && library.preferences ? { ...fresh(), ...library.preferences, watchLanguage: getLocale() } : fresh()
    );
    game.turn = 0;
    game.stage = game.players > 1 ? 'handover' : 'preferences';
  }

  function answered() {
    if (game.turn === 0) library.setPreferences($state.snapshot(game.preferences[0]));
    if (game.turn < game.players - 1) {
      game.turn += 1;
      game.stage = 'handover';
    } else deal();
  }

  const fetchCards = (dealt: ResultCard[]) =>
    api.deck(
      $state.snapshot(game.preferences),
      { providers: library.providers, region: 'DE' },
      [...library.hiddenKeys(), ...game.matched, ...dealt.map(titleKey)],
      getLocale()
    );

  async function deal() {
    game.stage = 'loading';
    try {
      const [cards] = await Promise.all([
        fetchCards([]),
        new Promise((resolve) => setTimeout(resolve, MIN_LOADING_MS))
      ]);
      game.cards = cards;
      game.complete = false;
      game.position = 0;
      game.decisions = [];
      game.roundId = crypto.randomUUID();
      game.outcome = cards.length ? null : { kind: 'empty', items: [] };
      game.stage = cards.length ? 'swipe' : 'result';
    } catch (cause) {
      problem = t(errorKey(cause));
      game.stage = 'error';
    }
  }

  let refill: Promise<void> | null = null;

  /** Adds more titles, so the round goes on until there is a match. */
  const dealMore = () => (refill ??= append().finally(() => (refill = null)));
  async function append() {
    const { roundId } = game;
    try {
      const cards = await fetchCards(game.cards);
      if (game.roundId !== roundId) return;
      game.cards.push(...cards);
      game.complete = cards.length === 0;
    } catch {
      /* the next swipe tries again */
    }
  }

  function finish(kind: 'final' | 'close', items: ResultCard[]) {
    game.outcome = { kind, items };
    game.stage = 'result';
    library.addMatch({ roundId: game.roundId, source: 'local', kind, items: $state.snapshot(items) });
  }

  async function decide(card: ResultCard, decision: Decision) {
    if (decision === 'like') {
      game.matched.push(titleKey(card));
      return finish('final', [card]);
    }
    library.hide(card, decision);
    game.decisions.push(decision);
    game.position += 1;
    if (!game.complete && game.cards.length - game.position < REFILL_BELOW) {
      const more = dealMore();
      if (game.position >= game.cards.length) {
        game.stage = 'loading';
        await more;
        game.stage = 'swipe';
      }
    }
    if (game.position >= game.cards.length) {
      // Skipped titles beat ones already seen.
      const open = game.cards.filter((_, i) => game.decisions[i] === 'skip').sort((a, b) => b.matchScore - a.matchScore);
      if (open.length) finish('close', open.slice(0, 3));
      else {
        game.outcome = { kind: 'empty', items: [] };
        game.stage = 'result';
      }
    }
  }

  function undo(card: ResultCard) {
    const decision = game.decisions.pop();
    if (decision && decision !== 'like') library.unhide(card, decision);
    game.position -= 1;
  }

  function adjust() {
    game = { ...newGame(), surprise: false, players: game.surprise ? 2 : game.players };
    if (surprise) goto('/play', { replace: true });
  }
</script>

<svelte:head><title>{t('nav.play')} · Swipe&Chill</title></svelte:head>

{#if !ready}
  <div class="stage"></div>
{:else if game.stage === 'setup'}
  <section class="stage">
    <h1 class="mt-4 text-3xl font-extrabold">{t('setup.title')}</h1>
    <div class="my-9 flex items-center justify-center gap-7">
      <button type="button" class="step" aria-label={t('setup.fewer')} disabled={game.players <= 1} onclick={() => (game.players -= 1)}><Minus /></button>
      <p class="w-32 text-center" aria-live="polite">
        <span class="block text-7xl font-extrabold tabular-nums">{game.players}</span>
        <span class="text-muted">{game.players === 1 ? t('setup.players.one') : t('setup.players', { n: game.players })}</span>
      </p>
      <button type="button" class="step" aria-label={t('setup.more')} disabled={game.players >= MAX_PLAYERS} onclick={() => (game.players += 1)}><Plus /></button>
    </div>
    <h2 class="text-xl font-bold">{t('setup.providers')}</h2>
    <p class="mt-1 mb-4 text-muted">{t('setup.providers.hint')}</p>
    <ProviderPicker selected={library.providers} ontoggle={(id, on) => library.setProvider(id, on)} />
    <div class="sticky bottom-0 -mx-5 mt-auto flex gap-3 bg-void px-5 pt-5 pb-3.5">
      <Button variant="ghost" href="/">{t('common.back')}</Button>
      <Button class="flex-1" onclick={begin}>{t('common.next')}</Button>
    </div>
  </section>
{:else if game.stage === 'handover'}
  <section class="stage items-center justify-center text-center">
    <h1 class="text-4xl font-extrabold">{t('turn.title', { n: game.turn + 1 })}</h1>
    <p class="mt-3 mb-8 max-w-xs text-muted">{t('turn.hint')}</p>
    <Button onclick={() => (game.stage = 'preferences')}>{t('turn.ready')}</Button>
  </section>
{:else if game.stage === 'preferences'}
  {#key game.turn}
    <PreferenceSteps
      bind:preferences={game.preferences[game.turn]}
      person={game.players > 1 ? game.turn + 1 : null}
      onback={() => (game.stage = game.players > 1 && game.turn > 0 ? 'handover' : 'setup')}
      ondone={answered}
    />
  {/key}
{:else if game.stage === 'loading'}
  <Loading />
{:else if game.stage === 'swipe'}
  <section class="stage overflow-x-clip">
    <SwipeDeck cards={game.cards} position={game.position} showScore={!game.surprise} ondecision={decide} onundo={undo} />
  </section>
{:else if game.stage === 'result' && game.outcome}
  <Result outcome={game.outcome} showScore={!game.surprise}>
    {#snippet actions()}
      {#if game.outcome?.kind === 'empty' && !game.surprise}
        <Button onclick={adjust}>{t('result.adjust')}</Button>
      {:else}
        <Button variant="surface" onclick={deal}>{t('result.again')}</Button>
      {/if}
    {/snippet}
  </Result>
{:else}
  <section class="stage items-center justify-center gap-6 text-center">
    <p class="max-w-sm text-lg" role="alert">{problem}</p>
    <Button onclick={deal}>{t('common.retry')}</Button>
    <Button variant="ghost" href="/">{t('common.home')}</Button>
  </section>
{/if}

<style>
  .step {
    display: grid;
    place-items: center;
    width: 3.5rem;
    height: 3.5rem;
    border-radius: 50%;
    border: 1px solid var(--color-line);
    background: var(--color-surface);
    transition: scale 200ms;
  }
  .step:active {
    scale: 0.94;
  }
  .step:disabled {
    opacity: 0.3;
  }
</style>
