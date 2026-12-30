import adapter from '@sveltejs/adapter-vercel';
import { sveltekit } from '@sveltejs/kit/vite';
import tailwindcss from '@tailwindcss/vite';
import { defineConfig } from 'vitest/config';

export default defineConfig({
  plugins: [
    tailwindcss(),
    sveltekit({
      // Next to the database: every room request talks to it several times.
      adapter: adapter({ runtime: 'nodejs24.x', regions: ['fra1'] }),
      // Registered in +layout.svelte, in production only.
      serviceWorker: { register: false }
    })
  ],
  server: { port: 5173, strictPort: true },
  test: {
    include: ['src/**/*.spec.ts'],
    environment: 'node'
  }
});
