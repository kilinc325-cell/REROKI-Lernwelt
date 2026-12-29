const CACHE='rero-school-v2.0:'+self.registration.scope;const ASSETS=['./','./index.html','./manifest.webmanifest','./icon.png'];
self.addEventListener('install',event=>event.waitUntil(caches.open(CACHE).then(c=>c.addAll(ASSETS)).then(()=>self.skipWaiting())));
self.addEventListener('activate',event=>event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k!==CACHE&&(k.startsWith('rero-school-')||k.startsWith('rero-der-fuchs-'))&&k.endsWith(self.registration.scope)).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',event=>{let r=event.request;if(r.method!=='GET'||!r.url.startsWith(self.registration.scope))return;event.respondWith(fetch(r).then(async response=>{if(response.ok&&(r.mode==='navigate'||ASSETS.some(x=>new URL(x,self.registration.scope).href===r.url))){let c=await caches.open(CACHE);await c.put(r,response.clone())}return response}).catch(async()=>{let c=await caches.open(CACHE);return await c.match(r)||((r.mode==='navigate')?await c.match('./index.html'):null)||Response.error()}))});const CACHE='rero-school-v2.0:'+self.registration.scope;const ASSETS=['./','./index.html','./manifest.webmanifest','./icon.png'];
self.addEventListener('install',event=>event.waitUntil(caches.open(CACHE).then(c=>c.addAll(ASSETS)).then(()=>self.skipWaiting())));
self.addEventListener('activate',event=>event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k!==CACHE&&(k.startsWith('rero-school-')||k.startsWith('rero-der-fuchs-'))&&k.endsWith(self.registration.scope)).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',event=>{let r=event.request;if(r.method!=='GET'||!r.url.startsWith(self.registration.scope))return;event.respondWith(fetch(r).then(async response=>{if(response.ok&&(r.mode==='navigate'||ASSETS.some(x=>new URL(x,self.registration.scope).href===r.url))){let c=await caches.open(CACHE);await c.put(r,response.clone())}return response}).catch(async()=>{let c=await caches.open(CACHE);return await c.match(r)||((r.mode==='navigate')?await c.match('./index.html'):null)||Response.error()}))});const C='rero-der-fuchs-v2:'+self.registration.scope;
const ASSETS=['./','./index.html','./manifest.webmanifest','./icon.png'];
self.addEventListener('install',event=>{
  event.waitUntil(caches.open(C).then(cache=>cache.addAll(ASSETS)).then(()=>self.skipWaiting()));
});
self.addEventListener('activate',event=>{
  event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(key=>key.startsWith('rero-der-fuchs-')&&key.endsWith(self.registration.scope)&&key!==C).map(key=>caches.delete(key)))).then(()=>self.clients.claim()));
});
self.addEventListener('fetch',event=>{
  const request=event.request;
  if(request.method!=='GET'||!request.url.startsWith(self.registration.scope))return;
  event.respondWith(fetch(request).catch(async()=>{
    const cache=await caches.open(C);
    return (await cache.match(request))||(request.mode==='navigate'?(await cache.match('./index.html')):null)||Response.error();
  }));
});
