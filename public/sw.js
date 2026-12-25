/* Little Bean service worker — Version 5.0, Family Cloud Edition.
 * Caches ONLY the public, same-origin application shell and static assets
 * (JS/CSS bundles that contain the public educational curriculum, icons, illustrations).
 * It NEVER caches cross-origin requests (Supabase API, Auth, Realtime, Storage / signed photo URLs),
 * so private family records and photographs never enter the Cache Storage.
 */
const VERSION = 'little-bean-v5.0.0-2';
const SHELL = ['./', './index.html', './manifest.webmanifest', './icons/icon.svg', './icons/apple-touch-icon.png', './icons/icon-192.png'];

self.addEventListener('install', (event) => {
  event.waitUntil(caches.open(VERSION).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) => Promise.all(keys.filter((k) => k !== VERSION).map((k) => caches.delete(k)))).then(() => self.clients.claim()),
  );
});

function isPublicStatic(url) {
  return /\/assets\/|\/icons\/|\.(?:js|css|svg|png|webmanifest|woff2?)$/.test(url.pathname);
}

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  // Never touch cross-origin traffic (Supabase, signed URLs, external references).
  if (url.origin !== self.location.origin) return;
  // Never cache anything that carries credentials or query-string tokens (e.g. auth ?code=).
  if (req.headers.get('authorization') || url.search.includes('code=') || url.search.includes('token')) return;

  if (req.mode === 'navigate') {
    event.respondWith(
      fetch(req)
        .then((res) => {
          const copy = res.clone();
          caches.open(VERSION).then((c) => c.put('./index.html', copy));
          return res;
        })
        .catch(() => caches.match('./index.html')),
    );
    return;
  }
  if (isPublicStatic(url)) {
    event.respondWith(
      caches.match(req).then(
        (hit) =>
          hit ||
          fetch(req).then((res) => {
            if (res.ok && res.type === 'basic') {
              const copy = res.clone();
              caches.open(VERSION).then((c) => c.put(req, copy));
            }
            return res;
          }),
      ),
    );
  }
});
