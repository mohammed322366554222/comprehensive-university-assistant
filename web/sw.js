/* Custom Flutter PWA cache. Flutter no longer manages an offline service worker
   automatically, so this worker consumes the generated precache manifest. */
const CACHE_PREFIX = 'university-assistant-';
const CACHE_NAME = `${CACHE_PREFIX}v1`;

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    const scope = self.registration.scope;
    const shellFiles = [
      scope,
      new URL('index.html', scope).href,
      new URL('manifest.json', scope).href,
      new URL('notifications.js', scope).href,
      new URL('sw.js', scope).href,
      new URL('favicon.png', scope).href,
      new URL('icons/Icon-192.png', scope).href,
      new URL('icons/Icon-512.png', scope).href
    ];

    try {
      const response = await fetch(new URL('precache_manifest.json', scope).href, { cache: 'no-store' });
      if (response.ok) {
        const manifest = await response.json();
        const generatedFiles = (manifest.entries || []).map((entry) => new URL(entry.url, scope).href);
        shellFiles.push(...generatedFiles);
      }
    } catch (error) {
      console.warn('Precache manifest could not be read:', error);
    }

    await Promise.all([...new Set(shellFiles)].map(async (url) => {
      try {
        await cache.add(new Request(url, { cache: 'reload' }));
      } catch (error) {
        // Optional files (such as root slash aliases) must not block installation.
        console.debug('Skipped precache item:', url, error);
      }
    }));
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names.filter((name) => name.startsWith(CACHE_PREFIX) && name !== CACHE_NAME).map((name) => caches.delete(name)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  if (request.mode === 'navigate') {
    event.respondWith((async () => {
      try {
        const fresh = await fetch(request);
        const cache = await caches.open(CACHE_NAME);
        cache.put(request, fresh.clone());
        return fresh;
      } catch (_) {
        return (await caches.match(request)) || (await caches.match(new URL('index.html', self.registration.scope).href));
      }
    })());
    return;
  }

  event.respondWith((async () => {
    const cached = await caches.match(request);
    if (cached) return cached;
    try {
      const response = await fetch(request);
      if (response && response.ok) {
        const cache = await caches.open(CACHE_NAME);
        cache.put(request, response.clone());
      }
      return response;
    } catch (_) {
      return Response.error();
    }
  })());
});
