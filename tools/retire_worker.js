// Secours pour un retour à une version SANS mode hors ligne uniquement.
// Servir à l'ancienne URL du worker selon docs/LIVRAISON.md.
// Laisser finir les visites ouvertes avant de retirer leur copie publique.
self.addEventListener("activate", event => {
  event.waitUntil((async () => {
    const prefix = "och-public:" + self.registration.scope + ":";
    for (const key of await caches.keys()) {
      if (key.startsWith(prefix)) await caches.delete(key);
    }
    await self.registration.unregister();
  })());
});
