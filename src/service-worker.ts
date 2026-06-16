/// <reference types="@sveltejs/kit" />
/// <reference no-default-lib="true" />
/// <reference lib="esnext" />
/// <reference lib="webworker" />

import { build, files, version } from '$service-worker';

const sw = self as unknown as ServiceWorkerGlobalScope;
const CACHE = `swipeandchill-${version}`;

// App shell: built JS/CSS + static assets (manifest, icons, favicon).
const ASSETS = [...build, ...files];

sw.addEventListener('install', (event) => {
  event.waitUntil(caches.open(CACHE).then((cache) => cache.addAll(ASSETS)).then(() => sw.skipWaiting()));
});

sw.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => sw.clients.claim())
  );
});

sw.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== location.origin) return; // never cache API/TMDB cross-origin

  // Cache-first for hashed build assets; network-first for everything else.
  if (ASSETS.includes(url.pathname)) {
    event.respondWith(caches.match(req).then((c) => c ?? fetch(req)));
    return;
  }

  // For HTML navigations: network-first, fall back to cached app shell so the
  // client router can handle the error rather than producing a blank offline page.
  const isNavigation = req.mode === 'navigate';
  event.respondWith(
    fetch(req).catch(() =>
      caches.match(req).then((c) => {
        if (c) return c;
        if (isNavigation) return caches.match('/') ?? Promise.reject(new Error('offline'));
        return Promise.reject(new Error('offline'));
      })
    )
  );
});
