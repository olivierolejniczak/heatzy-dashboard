const CACHE='heatzy-v23';
const ASSETS=['./index.html','./manifest.json','https://cdnjs.cloudflare.com/ajax/libs/Chart.js/4.4.1/chart.umd.js'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(CACHE).then(c=>c.addAll(ASSETS)).then(()=>self.skipWaiting()));});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim()));});
self.addEventListener('fetch',e=>{
  const url=new URL(e.request.url);
  // API, meteo et CSV du collecteur : toujours reseau (pas de cache)
  if(url.hostname.includes('gizwits.com')||url.hostname.includes('open-meteo.com')||url.pathname.endsWith('heatzy_history.csv')){e.respondWith(fetch(e.request));return;}
  // Tout le reste : cache-first avec fallback reseau
  e.respondWith(caches.match(e.request).then(r=>r||fetch(e.request).then(resp=>{if(resp.ok){const cl=resp.clone();caches.open(CACHE).then(c=>c.put(e.request,cl));}return resp;})));
});
