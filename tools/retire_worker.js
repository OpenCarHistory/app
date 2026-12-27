// Rescue script only for returning to a version WITHOUT offline mode.
// Serve at the worker's old URL as described in docs/LIVRAISON.md.
// Let open visits finish before removing their public copy.
self.addEventListener("activate", event => {
  event.waitUntil((async () => {
    const prefix = "och-public:" + self.registration.scope + ":";
    for (const key of await caches.keys()) {
      if (key.startsWith(prefix)) await caches.delete(key);
    }
    await self.registration.unregister();
  })());
});
