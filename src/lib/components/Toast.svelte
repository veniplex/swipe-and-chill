<script lang="ts">
  import { fly } from 'svelte/transition';
  import { toasts } from '$lib/stores/toast';
</script>

<div class="pointer-events-none fixed inset-x-0 bottom-0 z-[60] flex flex-col items-center gap-2 p-4" aria-live="polite">
  {#each $toasts as t (t.id)}
    <div
      in:fly={{ y: 20, duration: 220 }}
      out:fly={{ y: 20, duration: 180 }}
      class="pointer-events-auto flex items-center gap-2 rounded-full px-4 py-2.5 text-sm font-semibold shadow-lg backdrop-blur
        {t.kind === 'success'
        ? 'bg-[var(--color-match)]/90 text-black'
        : 'bg-[var(--color-skip)]/90 text-white'}"
    >
      <span>{t.kind === 'success' ? '✓' : '!'}</span>
      {t.text}
    </div>
  {/each}
</div>
