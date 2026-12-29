<script lang="ts">
  import type { Snippet } from 'svelte';

  interface Props {
    selected: boolean;
    disabled?: boolean;
    onclick: () => void;
    children: Snippet;
  }
  let { selected, disabled = false, onclick, children }: Props = $props();
</script>

<button
  type="button"
  aria-pressed={selected}
  {disabled}
  {onclick}
  class={[
    'inline-flex min-h-11 items-center gap-2 rounded-full border px-4 text-[0.95rem] font-medium',
    'transition-[scale,background-color,border-color,color,opacity] duration-200 active:scale-95 disabled:opacity-35',
    selected ? 'border-transparent bg-flush-fill text-white' : 'border-line bg-surface text-ink hover:border-muted'
  ]}
>
  {@render children()}
</button>
