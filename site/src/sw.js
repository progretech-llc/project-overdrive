const prefix = 'overdrive-offline:';
const index = prefix + 'active';
const metadata = '/release.json';

self.addEventListener('install', event => event.waitUntil(self.skipWaiting()));
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));

async function offline(path) {
  const active = await caches.match(metadata, { cacheName: index });
  const name = active?.headers.get('X-Overdrive-Cache');
  if (!name?.startsWith(prefix)) return;
  if (path === metadata) return active;
  const response = await caches.match(path, { cacheName: name, ignoreVary: true });
  if (response || !path.startsWith('/releases/')) return response;
  // A running game can still request its version's immutable files after an upgrade.
  for (const other of await caches.keys()) {
    if (!other.startsWith(prefix) || other === index || other === name) continue;
    if (!await caches.match(metadata, { cacheName: other })) continue;
    const older = await caches.match(path, { cacheName: other, ignoreVary: true });
    if (older) return older;
  }
}

async function serve(request, path) {
  const cached = () => offline(path).catch(() => undefined);
  if (path.startsWith('/releases/')) return await cached() || fetch(request);
  try {
    const response = await fetch(request);
    if (response.ok) return response;
    return await cached() || response;
  } catch (error) {
    const fallback = await cached();
    if (fallback) return fallback;
    throw error;
  }
}

self.addEventListener('fetch', event => {
  const { request } = event;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin ||
      request.headers.has('X-Overdrive-Install')) return;
  event.respondWith(serve(request, url.pathname));
});
