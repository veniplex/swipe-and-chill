<script lang="ts">
  import type { Snippet } from 'svelte';

  interface Props {
    selected?: boolean;
    onclick?: () => void;
    title: string;
    subtitle?: string;
    icon?: Snippet;
  }
  let { selected = false, onclick, title, subtitle, icon }: Props = $props();
</script>

<button
  type="button"
  aria-pressed={selected}
  {onclick}
  class="group relative flex flex-col items-start gap-1 rounded-2xl border p-4 text-left transition-[background-color,border-color,transform] duration-200 ease-out active:scale-[0.98]
    {selected
    ? 'border-[var(--color-brand)] bg-[var(--color-brand)]/10'
    : 'border-[var(--color-border)] bg-white/[0.02] hover:border-white/25'}"
>
  {#if icon}
    <span class="mb-1 text-2xl">{@render icon()}</span>
  {/if}
  <span class="font-semibold text-[var(--color-text)]">{title}</span>
  {#if subtitle}
    <span class="text-sm text-[var(--color-muted)]">{subtitle}</span>
  {/if}
  {#if selected}
    <span
      class="absolute right-3 top-3 flex h-5 w-5 items-center justify-center rounded-full bg-[var(--color-brand)] text-[11px] text-white"
      >✓</span
    >
  {/if}
</button>
