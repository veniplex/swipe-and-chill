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

  /** How far a card has to go, or would go on its own, to decide. */
  const THRESHOLD = 100;
  let x = $state(0);
  let y = $state(0);
  let dragging = $state(false);
  /** Turns the card the other way when it is held near its lower edge. */
  let grip = $state(1);
  let leaving = $state<Decision | null>(null);
  /** An undone card is put where it left, before it springs back. */
  let returning = $state(false);
  let flight = $state(0);
  let landed: (() => void) | null = null;
  /** Where cards left, so undo brings them back from there. */
  const exits = new Map<string, { x: number; y: number }>();
  let sheet = $state<ResultCard | null>(null);
  let deck = $state<HTMLElement>();
  let origin = { x: 0, y: 0 };
  let trail: { x: number; y: number; at: number }[] = [];

  const current = $derived(cards[position]);
  const stack = $derived(cards.slice(position, position + 4));
  const intent = $derived(leaving ?? decisionAt(x, y, 30));
  /** 1 once letting go decides. */
  const strength = $derived(leaving ? 1 : Math.min(1, Math.max(Math.abs(x), -y) / THRESHOLD));
  /** How far the top card is gone. The ones behind come forward with it. */
  const progress = $derived(leaving ? 1 : Math.min(1, Math.hypot(x, y) / 300));

  function decisionAt(x: number, y: number, distance: number): Decision | null {
    if (y < -distance && Math.abs(y) > Math.abs(x)) return 'seen';
    if (Math.abs(x) > distance) return x > 0 ? 'like' : 'skip';
    return null;
  }

  const clamp = (value: number, limit: number) => Math.max(-limit, Math.min(limit, value));

  function pose(depth: number) {
    if (depth) {
      const back = depth - progress;
      return `translate3d(0, ${back * 5.5}%, 0) scale(${1 - back * 0.06})`;
    }
    const tilt = prefersReducedMotion.current ? 0 : 1;
    return (
      `translate3d(${x}px, ${y}px, 0) perspective(1000px) rotateX(${tilt * clamp(-y / 24, 12)}deg) ` +
      `rotateY(${tilt * clamp(x / 24, 12)}deg) rotate(${tilt * grip * clamp(x / 20, 30)}deg) scale(${tilt && dragging ? 1.03 : 1})`
    );
  }

  const actions = {
    skip: { icon: X, tone: 'text-skip border-skip/60 hover:bg-skip/15', stamp: 'border-skip text-skip', tint: 'bg-skip' },
    seen: { icon: Eye, tone: 'text-seen border-seen/60 hover:bg-seen/15', stamp: 'border-seen text-seen', tint: 'bg-seen' },
    like: { icon: Heart, tone: 'text-like border-like/60 hover:bg-like/15', stamp: 'border-like text-like', tint: 'bg-like' }
  };

  // Warm up the next cards, so posters and details are there when needed.
  $effect(() => {
    for (const card of cards.slice(position, position + 3)) {
      api.detail(card, getLocale()).catch(() => {});
      if (card.posterUrl) new Image().src = card.posterUrl;
    }
  });

  function down(event: PointerEvent) {
    if (event.button !== 0 || dragging) return;
    // Taking the next card does not wait for the last one to be gone.
    landed?.();
    const card = event.currentTarget as HTMLElement;
    const box = card.getBoundingClientRect();
    grip = event.clientY > box.top + box.height * 0.6 ? -1 : 1;
    dragging = true;
    origin = { x: event.clientX, y: event.clientY };
    trail = [{ x: 0, y: 0, at: event.timeStamp }];
    card.setPointerCapture(event.pointerId);
  }
  function move(event: PointerEvent) {
    if (!dragging) return;
    x = event.clientX - origin.x;
    y = event.clientY - origin.y;
    trail = [...trail.filter(({ at }) => event.timeStamp - at < 80), { x, y, at: event.timeStamp }];
  }
  function up(event: PointerEvent) {
    if (!dragging) return;
    dragging = false;
    if (Math.hypot(x, y) < 8) {
      x = y = 0;
      sheet = current;
      return;
    }
    // Pixels per millisecond over the last moments. A quick flick counts as much as a long drag.
    const recent = trail.filter(({ at }) => event.timeStamp - at < 80);
    const [from = { x, y, at: event.timeStamp }] = recent;
    const time = Math.max(event.timeStamp - from.at, 16);
    const speed = { x: (x - from.x) / time, y: (y - from.y) / time };
    const decision = decisionAt(x + speed.x * 150, y + speed.y * 150, THRESHOLD);
    if (decision && decision === decisionAt(x, y, 15)) decide(decision, speed);
    else x = y = 0;
  }
  function cancel() {
    dragging = false;
    x = y = 0;
  }

  /** Lets the card fly on the way it was going, or to its side after a button. */
  async function decide(decision: Decision, speed = { x: 0, y: 0 }) {
    if (!current || leaving || dragging) return;
    const card = current;
    if (!x && !y) grip = 1;
    leaving = decision;
    if (!prefersReducedMotion.current) {
      const pushed = Math.hypot(speed.x, speed.y);
      const sides = { skip: { x: -1, y: -0.12 }, seen: { x: 0, y: -1 }, like: { x: 1, y: -0.12 } };
      const way = pushed > 0.3 ? speed : x || y ? { x, y } : sides[decision];
      const distance = Math.hypot(window.innerWidth, window.innerHeight);
      const length = Math.hypot(way.x, way.y);
      flight = Math.max(240, Math.min(380, distance / Math.max(pushed, 0.1)));
      x += (way.x / length) * distance;
      y += (way.y / length) * distance;
      await new Promise<void>((resolve) => {
        landed = resolve;
        setTimeout(resolve, flight);
      });
    }
    landed = null;
    exits.set(titleKey(card), { x, y });
    leaving = null;
    x = y = 0;
    ondecision(card, decision);
  }

  async function undo() {
    if (position === 0 || leaving || dragging) return;
    const card = cards[position - 1];
    onundo?.(card);
    const exit = exits.get(titleKey(card));
    if (!exit || prefersReducedMotion.current) return;
    returning = true;
    ({ x, y } = exit);
    await tick();
    // Reading the layout makes the browser start from there.
    void deck?.offsetWidth;
    returning = false;
    x = y = 0;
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

<div class="flex flex-1 flex-col items-center justify-center gap-10">
  <div
    bind:this={deck}
    class={['deck relative', (dragging || returning) && 'still', leaving && 'leaving']}
    style:--flight="{flight}ms"
  >
    {#each stack as card, depth (titleKey(card))}
      <button
        type="button"
        class={['card absolute inset-0 rounded-card', !depth && dragging && 'held']}
        style:transform={pose(depth)}
        style:z-index={3 - depth}
        style:opacity={depth === 3 ? progress : 1}
        inert={depth > (leaving ? 1 : 0)}
        onpointerdown={down}
        onpointermove={move}
        onpointerup={up}
        onpointercancel={cancel}
        onclick={(event) => event.detail === 0 && (sheet = card)}
        aria-label={t('swipe.details', { title: card.title })}
      >
        <TitleCard {card} {showScore} />
        <span class="shade" style:opacity={depth && Math.min(0.75, (depth - progress) * 0.4)}></span>
        {#if !depth && intent}
          <span class={['absolute inset-0 rounded-card', actions[intent].tint]} style:opacity={strength * 0.22}></span>
          <span class="absolute inset-0 grid place-items-center" aria-hidden="true">
            <span
              class={['rounded-2xl border-2 bg-black/75 px-5 py-2.5 text-2xl font-extrabold', actions[intent].stamp]}
              style:opacity={strength}
              style:scale={0.7 + strength * 0.3}
            >
              {t(`swipe.${intent}`)}
            </span>
          </span>
        {/if}
      </button>
    {/each}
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
    width: min(100%, 26rem, calc((100dvh - 18rem) * 2 / 3));
  }
  .card {
    touch-action: none;
    user-select: none;
    cursor: grab;
    box-shadow: 0 14px 30px -12px rgb(0 0 0 / 0.8);
    /* A little past the middle and back, like a spring. */
    transition:
      transform 420ms cubic-bezier(0.3, 1.45, 0.5, 1),
      box-shadow 200ms;
  }
  .card.held {
    cursor: grabbing;
    box-shadow: 0 34px 60px -16px rgb(0 0 0 / 0.95);
  }
  .still .card {
    transition: box-shadow 200ms;
  }
  .leaving .card {
    transition: transform var(--flight) cubic-bezier(0.3, 0.3, 0.6, 1);
  }
  .leaving .card:first-child {
    pointer-events: none;
    transition-timing-function: linear;
  }
  /* The light edge and, further back, the dark. */
  .card::after {
    content: '';
    position: absolute;
    inset: 0;
    border-radius: inherit;
    box-shadow: inset 0 1px 0 rgb(255 255 255 / 0.28), inset 0 0 0 1px rgb(255 255 255 / 0.1);
  }
  .shade {
    position: absolute;
    inset: 0;
    border-radius: inherit;
    background: black;
    transition: opacity 200ms;
  }
  .still .shade {
    transition: none;
  }
</style>
