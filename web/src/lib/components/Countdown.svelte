<script lang="ts">
  import { Timer } from '@lucide/svelte';
  import { t } from '#lib/i18n/index.ts';

  /** Time left in a round. */
  interface Props {
    /** In milliseconds. */
    endsAt: number;
    onend: () => void;
  }
  let { endsAt, onend }: Props = $props();
  let now = $state(Date.now());
  const seconds = $derived(Math.max(0, Math.ceil((endsAt - now) / 1000)));

  $effect(() => {
    const timer = setInterval(() => {
      now = Date.now();
      if (now < endsAt) return;
      clearInterval(timer);
      onend();
    }, 500);
    return () => clearInterval(timer);
  });
</script>

<p class="flex items-center justify-center gap-1.5 text-sm font-semibold text-muted tabular-nums" role="timer" aria-label={t('room.time.left')}>
  <Timer size={16} aria-hidden="true" />{Math.floor(seconds / 60)}:{String(seconds % 60).padStart(2, '0')}
</p>
