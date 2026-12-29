<script lang="ts">
  import { page } from '$app/state';
  import { t } from '#lib/i18n/index.ts';
  import Button from '#lib/components/Button.svelte';
</script>

<section class="stage items-center justify-center gap-6 text-center">
  <h1 class="text-3xl font-extrabold">{t(page.status === 404 ? 'error.not_found' : 'error.generic')}</h1>
  <Button href="/">{t('common.home')}</Button>
</section>
