const prefix = 'overdrive-offline:';
const index = prefix + 'active';
const metadata = '/release.json';
const options = { ignoreVary: true };

export async function register() {
  if (!navigator.serviceWorker || !globalThis.caches || !crypto.subtle)
    throw new Error('Offline play requires HTTPS and browser storage.');
  await navigator.serviceWorker.register('/sw.js', { scope: '/' });
  return navigator.serviceWorker.ready;
}

function validate(manifest) {
  const { version, files } = manifest;
  if (typeof version !== 'string' || !version.trim() || !Array.isArray(files))
    throw new Error('Invalid release manifest.');
  const seen = new Set([metadata]);
  for (const { url, size, sha256 } of files) {
    if (typeof url !== 'string' || !url.startsWith('/') ||
        new URL(url, location.origin).href !== location.origin + url ||
        /[?#]/.test(url) || seen.has(url) || !Number.isSafeInteger(size) || size < 0 ||
        typeof sha256 !== 'string' || !/^[a-f0-9]{64}$/.test(sha256))
      throw new Error(`Invalid release entry: ${url}`);
    seen.add(url);
  }
  const base = '/releases/' + version + '/web/index';
  const required = ['/play/', '/install/', '/assets/launcher.js','/assets/saves.js',
      '/assets/offline.js','/assets/save-ui.js','/assets/theme.css','/manifest.webmanifest',
      ...['.js','.wasm','.pck','.audio.worklet.js','.audio.position.worklet.js'].map(ext=>base+ext)];
  if (!required.every(s=>seen.has(s)) || manifest.base!=='/releases/'+version+'/')
    throw new Error('Incomplete release manifest.');
  return manifest;
}

// Bypass the worker's offline fallback even when the same version needs repair.
async function network(url) {
  const response = await fetch(url, {
    cache: 'no-store', mode: 'same-origin', redirect: 'error',
    headers: { 'X-Overdrive-Install': '1' }
  });
  if (response.status !== 200) throw new Error(`${url}: HTTP ${response.status}`);
  return response;
}

export async function check() {
  return validate(await (await network(metadata)).json());
}

async function digest(data) {
  const hash = await crypto.subtle.digest('SHA-256', data);
  return Array.from(new Uint8Array(hash), b => b.toString(16).padStart(2, '0')).join('');
}

async function cacheName(text) {
  return prefix + await digest(new TextEncoder().encode(text));
}

async function verified(cache, file) {
  try {
    const response = await cache.match(file.url, options);
    if (response?.status !== 200) return false;
    const bytes = await response.arrayBuffer();
    return bytes.byteLength === file.size && await digest(bytes) === file.sha256;
  } catch {
    return false;
  }
}

export async function inspect() {
  const state = { ready: false, version: null, bytes: 0, available: null };
  try {
    const { quota, usage } = await navigator.storage.estimate();
    if (Number.isFinite(quota - usage)) state.available = Math.max(0, quota - usage);
  } catch { /* Storage estimates are optional. */ }
  try {
    const active = await caches.match(metadata, { cacheName: index });
    if (!active) return state;
    const text = await active.text();
    const name = await cacheName(text);
    if (active.headers.get('X-Overdrive-Cache') !== name || !await caches.has(name))
      return state;
    const { files, version } = validate(JSON.parse(text));
    const cache = await caches.open(name);
    let complete = true;
    for (const file of files) {
      if (await verified(cache, file)) state.bytes += file.size;
      else complete = false;
    }
    if (complete) Object.assign(state, { ready: true, version, revision: JSON.parse(text).revision });
  } catch { /* Evicted or unreadable storage is never ready. */ }
  return state;
}

async function store(cache, file, report) {
  const response = await network(file.url);
  const data = new Uint8Array(file.size);
  const reader = response.body?.getReader();
  let offset = 0;
  while (reader) {
    const { value, done } = await reader.read();
    if (done) break;
    if (offset + value.length > file.size) {
      await reader.cancel();
      throw new Error(`Oversized download: ${file.url}`);
    }
    data.set(value, offset);
    offset += value.length;
    report(offset);
  }
  if (offset !== file.size || await digest(data) !== file.sha256)
    throw new Error(`Integrity check failed: ${file.url}`);
  // Fetch exposes decoded bytes. Keep MIME and cross-origin isolation headers.
  const headers = new Headers(response.headers);
  for (const key of ['content-encoding', 'transfer-encoding', 'vary']) headers.delete(key);
  headers.set('Content-Length', String(offset));
  await cache.put(file.url, new Response(data, { headers }));
}

function exclusive(task) {
  return navigator.locks ? navigator.locks.request(index, task) : task();
}

export async function download(progress = () => {}) {
  await register();
  return exclusive(async () => {
    const manifest = await check();
    const text = JSON.stringify(manifest);
    const name = await cacheName(text);
    const cache = await caches.open(name);
    const total = manifest.files.reduce((n, file) => n + file.size, 0);
    let done = 0;
    progress(done, total);
    for (const file of manifest.files) {
      if (!await verified(cache, file))
        await store(cache, file, n => progress(done + n, total));
      done += file.size;
      progress(done, total);
    }
    // One atomic put publishes both the metadata and its complete asset set.
    const active = await caches.open(index);
    await cache.put(metadata, new Response(text));
    await active.put(metadata, new Response(text, {
      headers: { 'Content-Type': 'application/json', 'X-Overdrive-Cache': name }
    }));
    return manifest;
  });
}

export async function remove() {
  return exclusive(async () => {
    await caches.delete(index);
    for (const name of await caches.keys())
      if (name.startsWith(prefix)) await caches.delete(name);
  });
}
