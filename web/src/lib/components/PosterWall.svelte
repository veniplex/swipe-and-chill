<script lang="ts">
  /** Slanted columns of current posters, drifting slowly. Pure decoration. */
  interface Props {
    posters: string[];
    columns?: number;
  }
  let { posters, columns = 5 }: Props = $props();

  // Each column gets its own slice, so no title sits next to its twin.
  const slices = $derived(
    Array.from({ length: columns }, (_, c) => posters.filter((_, i) => i % columns === c).slice(0, 7))
  );
</script>

<div class="wall" aria-hidden="true">
  {#if posters.length >= columns * 2}
    <div class="columns" style:--columns={columns}>
      {#each slices as slice, c (c)}
        <div class={['column', c % 2 === 1 && 'down']} style:--duration="{70 + c * 11}s">
          {#each [...slice, ...slice] as src, i (i)}
            <img {src} alt="" width="342" height="513" decoding="async" />
          {/each}
        </div>
      {/each}
    </div>
  {/if}
</div>

<style>
  .wall {
    position: absolute;
    inset: 0;
    overflow: hidden;
    pointer-events: none;
  }
  .columns {
    position: absolute;
    inset: -30% -12%;
    display: grid;
    grid-template-columns: repeat(var(--columns), 1fr);
    gap: clamp(0.6rem, 1.4vw, 1.1rem);
    transform: rotate(-9deg);
    animation: appear 900ms var(--ease-soft) both;
  }
  .column {
    display: flex;
    flex-direction: column;
    height: max-content;
    animation: drift var(--duration) linear infinite;
    will-change: transform;
  }
  .column.down {
    animation-direction: reverse;
  }
  /* Margin instead of gap: both halves are then exactly equal, so the loop is seamless. */
  img {
    aspect-ratio: 2 / 3;
    width: 100%;
    height: auto;
    margin-bottom: clamp(0.6rem, 1.4vw, 1.1rem);
    border-radius: 0.9rem;
    object-fit: cover;
    background: var(--color-surface);
  }
  @keyframes drift {
    to {
      transform: translateY(-50%);
    }
  }
  @keyframes appear {
    from {
      opacity: 0;
    }
  }
  @media (prefers-reduced-motion: reduce) {
    .column {
      animation: none;
    }
  }
</style>
