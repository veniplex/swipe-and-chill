<script lang="ts">
  import { RELEASE_MIN_YEAR, CURRENT_YEAR } from '$lib/config';

  interface Props {
    from: number;
    to: number;
  }
  let { from = $bindable(), to = $bindable() }: Props = $props();

  const min = RELEASE_MIN_YEAR;
  const max = CURRENT_YEAR;
  const span = max - min;

  function onFrom(e: Event) {
    const v = Number((e.target as HTMLInputElement).value);
    from = Math.min(v, to);
  }
  function onTo(e: Event) {
    const v = Number((e.target as HTMLInputElement).value);
    to = Math.max(v, from);
  }

  let leftPct = $derived(((from - min) / span) * 100);
  let rightPct = $derived(((to - min) / span) * 100);
</script>

<div class="select-none">
  <div class="mb-3 flex items-baseline justify-between">
    <span class="font-mono text-lg font-bold tabular-nums">{from}</span>
    <span class="text-[var(--color-faint)]">—</span>
    <span class="font-mono text-lg font-bold tabular-nums">{to}</span>
  </div>

  <div class="relative h-9">
    <div class="absolute top-1/2 h-1.5 w-full -translate-y-1/2 rounded-full bg-white/10"></div>
    <div
      class="absolute top-1/2 h-1.5 -translate-y-1/2 rounded-full bg-[var(--color-brand)]"
      style="left: {leftPct}%; right: {100 - rightPct}%"
    ></div>
    <input
      type="range"
      {min}
      {max}
      value={from}
      oninput={onFrom}
      aria-label="Start year"
      class="range-thumb pointer-events-none absolute top-0 h-9 w-full appearance-none bg-transparent"
    />
    <input
      type="range"
      {min}
      {max}
      value={to}
      oninput={onTo}
      aria-label="End year"
      class="range-thumb pointer-events-none absolute top-0 h-9 w-full appearance-none bg-transparent"
    />
  </div>
</div>

<style>
  .range-thumb::-webkit-slider-thumb {
    pointer-events: auto;
    -webkit-appearance: none;
    height: 22px;
    width: 22px;
    border-radius: 9999px;
    background: white;
    border: 3px solid var(--color-brand);
    cursor: pointer;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.4);
  }
  .range-thumb::-moz-range-thumb {
    pointer-events: auto;
    height: 22px;
    width: 22px;
    border-radius: 9999px;
    background: white;
    border: 3px solid var(--color-brand);
    cursor: pointer;
  }
</style>
