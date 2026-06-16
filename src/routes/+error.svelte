<script lang="ts">
  import { page } from '$app/stores';
  import { t } from '$lib/i18n';
  import Button from '$lib/components/ui/Button.svelte';
</script>

<section class="flex min-h-[70dvh] flex-col items-center justify-center gap-4 text-center">
  <p class="font-display text-6xl font-black text-gradient">{$page.status}</p>
  <p class="text-[var(--color-muted)]">{$page.error?.message || $t('error.generic')}</p>
  <Button href="/">{$t('common.back')}</Button>
</section>
