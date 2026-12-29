<script lang="ts">
  import type { Snippet } from 'svelte';
  import { t } from '#lib/i18n/index.ts';

  /** A small deck being shuffled. */
  interface Props {
    text?: string;
    children?: Snippet;
  }
  let { text = t('loading.title'), children }: Props = $props();
</script>

<section class="stage items-center justify-center gap-10" aria-live="polite">
  <div class="deck" aria-hidden="true"><i></i><i></i><i></i></div>
  <p class="text-center text-lg font-semibold">{text}</p>
  {@render children?.()}
</section>

<style>
  .deck {
    position: relative;
    width: 8rem;
    aspect-ratio: 2 / 3;
  }
  i {
    position: absolute;
    inset: 0;
    border-radius: 1rem;
    border: 1px solid var(--color-line);
    background: var(--color-raised);
    animation: shuffle 1.8s var(--ease-soft) infinite;
    animation-delay: calc(var(--i, 0) * -0.6s);
  }
  i:nth-child(2) {
    --i: 1;
  }
  i:nth-child(3) {
    --i: 2;
  }
  @keyframes shuffle {
    0% {
      transform: none;
      z-index: 3;
    }
    35% {
      transform: translateX(70%) rotate(12deg);
      z-index: 3;
    }
    36% {
      z-index: 1;
    }
    70% {
      transform: translate(-6%, 4%) scale(0.94) rotate(-5deg);
      z-index: 1;
    }
    100% {
      transform: none;
      z-index: 2;
    }
  }
  @media (prefers-reduced-motion: reduce) {
    i:nth-child(1) {
      transform: rotate(-8deg);
    }
    i:nth-child(2) {
      transform: rotate(6deg);
    }
  }
</style>
