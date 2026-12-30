<script lang="ts" generics="T extends string">
  /** One of a few options: a radio group drawn as a segmented control. */
  interface Props {
    label: string;
    options: { value: T; label: string }[];
    value: T;
  }
  let { label, options, value = $bindable() }: Props = $props();
  const name = $props.id();
</script>

<fieldset class="min-w-0">
  <legend class="mb-2 text-sm font-medium text-muted">{label}</legend>
  <div class="flex rounded-full border border-line bg-surface p-1">
    {#each options as option (option.value)}
      <label
        class="flex min-h-10 min-w-0 flex-1 cursor-pointer items-center justify-center rounded-full px-1.5 text-center text-sm leading-tight font-medium text-muted transition-colors duration-200 hover:text-ink has-checked:bg-raised has-checked:text-ink has-focus-visible:outline-2 has-focus-visible:outline-flush"
      >
        <input type="radio" {name} value={option.value} bind:group={value} class="sr-only" />
        {option.label}
      </label>
    {/each}
  </div>
</fieldset>
