/* CDP — cache offline
   REGRA: o HTML é sempre buscado na rede primeiro. Antes ele vinha do cache,
   e o aparelho ficava preso numa versão antiga do app para sempre — mesmo com
   uma versão nova publicada. Ícones e manifest podem vir do cache. */
const CACHE = 'cdp-v16';
const ASSETS = ['./manifest.webmanifest', './icon.svg', './icon-192.png', './icon-512.png'];

self.addEventListener('install', e => {
  e.waitUntil(
    caches.open(CACHE)
      .then(c => Promise.all(ASSETS.map(a => c.add(a).catch(() => {}))))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', e => {
  e.waitUntil(
    caches.keys()
      .then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('message', e => { if (e.data === 'atualizar') self.skipWaiting(); });

self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  const url = new URL(e.request.url);
  if (url.origin !== location.origin) return; /* nuvem sempre online */

  const ehHTML = e.request.mode === 'navigate' ||
                 (e.request.headers.get('accept') || '').includes('text/html') ||
                 /\.html?$/.test(url.pathname) || url.pathname.endsWith('/');

  if (ehHTML) {
    /* rede primeiro: pega sempre a versão publicada; cache só se estiver offline */
    e.respondWith(
      fetch(e.request, { cache: 'no-store' })
        .then(res => {
          const copy = res.clone();
          caches.open(CACHE).then(c => c.put(e.request, copy)).catch(() => {});
          return res;
        })
        .catch(() => caches.match(e.request).then(hit => hit || caches.match('./index.html')))
    );
    return;
  }

  e.respondWith(
    caches.match(e.request).then(hit => hit || fetch(e.request).then(res => {
      const copy = res.clone();
      caches.open(CACHE).then(c => c.put(e.request, copy)).catch(() => {});
      return res;
    }))
  );
});
