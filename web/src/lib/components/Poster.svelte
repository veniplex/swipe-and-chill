<script lang="ts">
  import { Clapperboard } from '@lucide/svelte';

  interface Props {
    src: string | null;
    alt?: string;
    lazy?: boolean;
    class?: string;
  }
  let { src, alt = '', lazy = false, class: extra }: Props = $props();
</script>

{#if src}
  <img {src} {alt} loading={lazy ? 'lazy' : 'eager'} draggable="false" class={['bg-raised object-cover', extra]} />
{:else}
  <div class={['grid place-items-center bg-raised text-muted', extra]} role={alt ? 'img' : undefined} aria-label={alt || undefined}>
    <Clapperboard size={40} aria-hidden="true" />
  </div>
{/if}
