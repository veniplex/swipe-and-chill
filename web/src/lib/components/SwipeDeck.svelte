<script lang="ts">
  import { Eye, Heart, Undo2, X } from '@lucide/svelte';
  import { tick } from 'svelte';
  import { prefersReducedMotion } from 'svelte/motion';
  import { api } from '#lib/client/api.ts';
  import { getLocale, t } from '#lib/i18n/index.ts';
  import { titleKey, type Decision, type ResultCard } from '#lib/types.ts';
  import TitleCard from './TitleCard.svelte';
  import TitleSheet from './TitleSheet.svelte';

  interface Props {
    cards: ResultCard[];
    /** Index of the current card. */
    position: number;
    showScore?: boolean;
    ondecision: (card: ResultCard, decision: Decision) => void;
    /** Takes the last decision back. Omit to disable undo. */
    onundo?: (card: ResultCard) => void;
  }
  let { cards, position, showScore = true, ondecision, onundo }: Props = $props();

  const THRESHOLD = 100;
  let x = $state(0);
  let y = $state(0);
  let dragging = $state(false);
  let leaving = $state<Decision | null>(null);
  let sheet = $state<ResultCard | null>(null);
  let origin = { x: 0, y: 0, at: 0 };

  const current = $derived(cards[position]);
  const next = $derived(cards[position + 1]);
  const intent = $derived<Decision | null>(
    leaving ?? (y < -70 && Math.abs(y) > Math.abs(x) ? 'seen' : x > 50 ? 'like' : x < -50 ? 'skip' : null)
  );

  const actions = {
    skip: { icon: X, tone: 'text-skip border-skip/60 hover:bg-skip/15', stamp: 'border-skip text-skip' },
    seen: { icon: Eye, tone: 'text-seen border-seen/60 hover:bg-seen/15', stamp: 'border-seen text-seen' },
    like: { icon: Heart, tone: 'text-like border-like/60 hover:bg-like/15', stamp: 'border-like text-like' }
  };

  // Warm up the next cards, so posters and details are there when needed.
  $effect(() => {
    for (const card of cards.slice(position, position + 3)) {
      api.detail(card, getLocale()).catch(() => {});
      if (card.posterUrl) new Image().src = card.posterUrl;
    }
  });

  function down(event: PointerEvent) {
    if (leaving || event.button !== 0) return;
    dragging = true;
    origin = { x: event.clientX, y: event.clientY, at: event.timeStamp };
    (event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
  }
  function move(event: PointerEvent) {
    if (!dragging) return;
    x = event.clientX - origin.x;
    y = event.clientY - origin.y;
  }
  function up(event: PointerEvent) {
    if (!dragging) return;
    dragging = false;
    if (Math.hypot(x, y) < 8) {
      x = y = 0;
      sheet = current;
      return;
    }
    // A quick flick counts as much as a long drag.
    const flick = Math.min(2, 260 / Math.max(event.timeStamp - origin.at, 1));
    const reach = Math.max(1, flick);
    if (y * reach < -THRESHOLD && Math.abs(y) > Math.abs(x)) decide('seen');
    else if (x * reach > THRESHOLD) decide('like');
    else if (x * reach < -THRESHOLD) decide('skip');
    else x = y = 0;
  }
  function cancel() {
    dragging = false;
    x = y = 0;
  }

  async function decide(decision: Decision) {
    if (!current || leaving) return;
    const card = current;
    leaving = decision;
    if (!prefersReducedMotion.current) {
      if (decision === 'seen') y = -window.innerHeight;
      else x = (decision === 'like' ? 1 : -1) * Math.max(window.innerWidth, 600);
      await new Promise((resolve) => setTimeout(resolve, 260));
    }
    ondecision(card, decision);
    await tick();
    leaving = null;
    x = y = 0;
  }

  function undo() {
    if (position > 0 && !leaving) onundo?.(cards[position - 1]);
  }

  function onkeydown(event: KeyboardEvent) {
    if (sheet || event.target instanceof HTMLInputElement) return;
    if ((event.metaKey || event.ctrlKey) && event.key === 'z') undo();
    else if (event.metaKey || event.ctrlKey || event.altKey) return;
    else if (event.key === 'ArrowLeft') decide('skip');
    else if (event.key === 'ArrowRight') decide('like');
    else if (event.key === 'ArrowUp') decide('seen');
    else return;
    event.preventDefault();
  }
</script>

<svelte:window {onkeydown} />

<div class="flex flex-1 flex-col items-center justify-center gap-5">
  <div class="deck relative">
    {#if next}
      {#key titleKey(next)}
        <div class="absolute inset-0 scale-[0.95] opacity-60" aria-hidden="true"><TitleCard card={next} {showScore} /></div>
      {/key}
    {/if}
    {#if current}
      {#key titleKey(current)}
        <button
          type="button"
          class={['card absolute inset-0 rounded-card', dragging && 'dragging', leaving && 'leaving']}
          style:transform="translate3d({x}px, {y}px, 0) rotate({x / 20}deg)"
          onpointerdown={down}
          onpointermove={move}
          onpointerup={up}
          onpointercancel={cancel}
          onclick={(event) => event.detail === 0 && (sheet = current)}
          aria-label={t('swipe.details', { title: current.title })}
        >
          <TitleCard card={current} {showScore} />
          {#if intent}
            <span class="absolute inset-0 grid place-items-center" aria-hidden="true">
              <span class={['rounded-2xl border-2 bg-black/75 px-5 py-2.5 text-2xl font-extrabold', actions[intent].stamp]}>
                {t(`swipe.${intent}`)}
              </span>
            </span>
          {/if}
        </button>
      {/key}
    {/if}
  </div>

  <p class="sr-only" aria-live="polite">{current?.title}</p>

  <div class="grid w-full max-w-sm grid-cols-4 items-start">
    <button
      type="button"
      onclick={undo}
      disabled={position === 0 || !onundo}
      aria-label={t('swipe.undo')}
      class="mx-auto mt-2 grid size-12 place-items-center rounded-full border border-line text-muted transition-[scale,color,opacity] duration-200 hover:text-ink active:scale-95 disabled:opacity-30"
    >
      <Undo2 size={20} />
    </button>
    {#each ['skip', 'seen', 'like'] as const as decision (decision)}
      {const { icon: Icon, tone } = $derived(actions[decision])}
      <button
        type="button"
        onclick={() => decide(decision)}
        disabled={!current}
        class="group flex flex-col items-center gap-1.5 text-xs font-semibold text-muted disabled:opacity-30"
      >
        <span class={['grid size-16 place-items-center rounded-full border-2 transition-[scale,background-color] duration-200 group-active:scale-95', tone]}>
          <Icon size={27} strokeWidth={2.4} fill={decision === 'like' ? 'currentColor' : 'none'} aria-hidden="true" />
        </span>
        {t(`swipe.${decision}`)}
      </button>
    {/each}
  </div>
</div>

{#if sheet}
  <TitleSheet title={sheet} score={showScore ? sheet.matchScore : null} onclose={() => (sheet = null)} />
{/if}

<style>
  .deck {
    aspect-ratio: 2 / 3;
    width: min(100%, 26rem, calc((100dvh - 16rem) * 2 / 3));
  }
  .card {
    touch-action: none;
    user-select: none;
    cursor: grab;
    transition: transform 400ms var(--ease-soft);
  }
  .card.dragging {
    cursor: grabbing;
    transition: none;
  }
  .card.leaving {
    transition: transform 260ms ease-in;
  }
</style>
