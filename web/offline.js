(() => {
  const scope = new URL("./", document.baseURI).href;
  const script = scope + "och-worker.js";

  async function registration() {
    const current = await navigator.serviceWorker.getRegistration(scope);
    if (!current || current.scope !== scope) return null;
    const workers = [current.installing, current.waiting, current.active].filter(Boolean);
    if (workers.some(worker => worker.scriptURL !== script)) {
      throw new Error("Autre service worker");
    }
    return current;
  }

  function query(worker, action) {
    return new Promise((resolve, reject) => {
      const channel = new MessageChannel();
      const timer = setTimeout(() => {
        channel.port1.close();
        reject(new Error("Délai dépassé"));
      }, action === "status" ? 5000 : 120000);
      channel.port1.onmessage = event => {
        clearTimeout(timer);
        channel.port1.close();
        resolve(event.data);
      };
      worker.postMessage(action, [channel.port2]);
    });
  }

  function installed(worker) {
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => finish(false), 120000);
      function finish(ok) {
        clearTimeout(timer);
        worker.removeEventListener("statechange", check);
        if (ok) resolve();
        else reject(new Error("Préparation interrompue"));
      }
      function check() {
        if (worker.state === "redundant") finish(false);
        if (["installed", "activated"].includes(worker.state)) finish(true);
      }
      worker.addEventListener("statechange", check);
      check();
    });
  }

  window.ochOffline = async action => {
    if (!window.isSecureContext || !navigator.serviceWorker || !window.caches) return "unsupported";
    let current = await registration();
    if (action === "purge") {
      if (current?.installing) return "busy";
      if (current) await current.unregister();
      for (const key of await caches.keys()) {
        if (key.startsWith("och-public:" + scope + ":")) await caches.delete(key);
      }
      return "absent";
    }
    if (action === "prepare") {
      if (!current) {
        current = await navigator.serviceWorker.register(script, {scope, updateViaCache: "none"});
      } else if (!current.installing && !current.waiting) {
        await current.update();
      }
      if (current.installing) await installed(current.installing);
      if (!current.active || current.active.state === "activating") {
        current = await navigator.serviceWorker.ready;
      }
    }
    if (!current) return "absent";
    if (current.installing) return "busy";
    if (current.waiting) return "waiting";
    if (!current.active) return "absent";
    return query(current.active, action === "prepare" ? "repair" : "status");
  };
})();
