<script lang="ts">
  import type { Snippet } from 'svelte';

  interface Props {
    selected?: boolean;
    disabled?: boolean;
    onclick?: () => void;
    children: Snippet;
  }
  let { selected = false, disabled = false, onclick, children }: Props = $props();
</script>

<button
  type="button"
  aria-pressed={selected}
  {disabled}
  {onclick}
  class="inline-flex items-center gap-1.5 whitespace-nowrap rounded-full border px-4 py-2 text-sm font-medium transition-[background-color,border-color,color,transform] duration-200 ease-out active:scale-95 disabled:opacity-30
    {selected
    ? 'border-transparent bg-[var(--color-brand)] text-white shadow-[0_6px_20px_-8px_var(--color-brand)]'
    : 'border-[var(--color-border)] bg-[var(--color-surface-2)] text-[var(--color-muted)] hover:border-white/25 hover:text-[var(--color-text)]'}"
>
  {@render children()}
</button>
