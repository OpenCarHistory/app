// VERSION and PUBLIC come from tools/offline.py. One cache per content and
// scope, including when several projects share the same origin.
const scope = self.registration.scope;
const prefix = "och-public:" + scope + ":";
const name = prefix + VERSION;
const resources = new Map(
  Object.entries(PUBLIC).map(([file, digest]) => [new URL(file, scope).href, digest])
);

async function verified(url, expected) {
  const response = await fetch(url, {
    credentials: "omit", cache: "no-store", redirect: "error", referrerPolicy: "no-referrer",
  });
  if (response.status !== 200) throw new Error("Resource unavailable");
  const bytes = await response.arrayBuffer();
  const hash = await crypto.subtle.digest("SHA-256", bytes);
  const actual = Array.from(new Uint8Array(hash), b => b.toString(16).padStart(2, "0")).join("");
  if (actual !== expected) throw new Error("Inconsistent edition");
  // Do not keep client-specific request or server headers.
  const headers = new Headers();
  for (const key of ["content-type", "content-security-policy"]) {
    if (response.headers.has(key)) headers.set(key, response.headers.get(key));
  }
  return new Response(bytes, {headers});
}

async function availability() {
  const keys = new Set();
  if (await caches.has(name)) {
    const cache = await caches.open(name);
    for (const request of await cache.keys()) keys.add(request.url);
  }
  // These names are shown in the French interface.
  const missing = new Set();
  for (const url of resources.keys()) {
    if (keys.has(url)) continue;
    const path = url.slice(scope.length);
    if (path.startsWith("assets/assets/ademe")) missing.add("catalogue ADEME");
    else if (path.startsWith("canvaskit/")) missing.add("moteur graphique");
    else if (path.startsWith("assets/fonts/")) missing.add("polices");
    else if (path === "assets/assets/recalls.json") missing.add("avis RappelConso");
    else missing.add("fichiers de l’application");
  }
  return missing.size ? "incomplete:" + [...missing].join(", ") : "ready";
}

async function prepare() {
  const cache = await caches.open(name);
  for (const [url, hash] of resources) {
    if (!await cache.match(url)) await cache.put(url, await verified(url, hash));
  }
  if (await availability() !== "ready") throw new Error("Incomplete cache");
}

self.addEventListener("install", event => {
  // The browser keeps the active worker if installation of its successor
  // fails. No skipWaiting, even if an offline visit is in progress.
  event.waitUntil(prepare().catch(async error => {
    await caches.delete(name);
    throw error;
  }));
});

self.addEventListener("activate", event => {
  event.waitUntil((async () => {
    if (await availability() !== "ready") return;
    await self.clients.claim();
    for (const key of await caches.keys()) {
      if (key.startsWith(prefix) && key !== name) await caches.delete(key);
    }
  })());
});

self.addEventListener("fetch", event => {
  const request = event.request;
  if (request.method !== "GET" || request.headers.has("range")) return;
  const url = request.url === scope ? scope + "index.html" : request.url;
  if (!resources.has(url)) return;
  // Never write opportunistically, particularly for search parameters.
  event.respondWith(caches.match(url, {cacheName: name}).then(hit => hit || fetch(request)));
});

self.addEventListener("message", event => {
  const port = event.ports[0];
  if (!port || !["status", "repair"].includes(event.data)) return;
  event.waitUntil((async () => {
    try {
      if (event.data === "repair") await prepare();
      port.postMessage(await availability());
    } catch {
      port.postMessage("incomplete");
    }
  })());
});
