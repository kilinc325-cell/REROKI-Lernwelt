const C='rero-der-fuchs-v2:'+self.registration.scope;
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
