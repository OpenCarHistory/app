"""Monitoring of a local Chromium acceptance test. Keep only categories."""
from http.server import ThreadingHTTPServer
import hashlib
import re
from urllib.parse import unquote

from check_offline import Handler, PREFIX, ROOT
from offline import PUBLIC

# The only storage key the app may write, see web/files.js.
SAVED = "och-files:" + PREFIX


class AuditFailure(Exception):
    """Message limited to a fixed category, never the observed content."""


def require(ok, category):
    if not ok:
        raise AuditFailure(category)


def normalized(value):
    return re.sub(r"[\s/-]", "", unquote(str(value))).upper()


class LocalHandler(Handler):
    def do_GET(self):
        # Includes service worker requests that bypass page routing.
        self.server.audit.request(self.path, self.headers)
        super().do_GET()


class LocalServer(ThreadingHTTPServer):
    def handle_error(self, *args):
        self.audit.errors.add("local server")


class Audit:
    def __init__(self, server, markers, never_saved=()):
        server.audit = self
        self.home = f"http://127.0.0.1:{server.server_port}{PREFIX}"
        self.errors = set()
        self.markers = [normalized(v) for v in markers]
        self.never_saved = [normalized(v) for v in never_saved]
        self.copy_allowed = False
        self.loading = True
        self.prepared = False
        self.allowed = {PREFIX + name for name in (*PUBLIC, "och-worker.js", "")}

    def inspect(self, data, surface):
        text = normalized(data)
        if any(m in text for m in self.markers):
            self.errors.add(surface)

    def request(self, path, headers):
        self.inspect((path, headers), "request")
        # Once a worker is installed, Chromium rereads its script a few seconds after
        # each navigation, even offline. The page does not ask for it (see calls.updates).
        if (self.prepared and path == PREFIX + "och-worker.js"
                and headers.get("Sec-Fetch-Dest") == "serviceworker"):
            return
        if not self.loading or path not in self.allowed:
            self.errors.add("unexpected request")

    def observe(self, context):
        def permitted(req):
            return (req.method == "GET" and not req.post_data_buffer
                    and req.url.startswith(self.home)
                    and PREFIX + req.url[len(self.home):] in self.allowed)

        def network(req):
            if not permitted(req):
                self.errors.add("destination or method")
            self.inspect((req.url, req.post_data_buffer), "request")
            self.request(PREFIX + req.url[len(self.home):], req.headers)

        def route_request(route):
            if permitted(route.request) and self.loading:
                route.continue_()
            else:
                self.errors.add("blocked request")
                route.abort()

        context.on("request", network)
        context.route("**/*", route_request)
        context.on("console", lambda msg: self.inspect(msg.text, "console"))
        context.on("weberror", lambda _: self.errors.add("Web error"))
        context.on("serviceworker", lambda w: self.inspect(w.url, "worker"))

    def page(self, context):
        page = context.new_page()
        for name in ("websocket", "popup"):
            page.on(name, lambda _, key=name: self.errors.add(key))
        page.on("download", lambda _: self.copy_allowed or self.errors.add("download"))
        page.on("framenavigated", lambda frame: self.inspect(frame.url, "navigation"))
        self.session = context.new_cdp_session(page)
        self.session.send("DOMStorage.enable")
        for event in ("domStorageItemAdded", "domStorageItemUpdated"):
            self.session.on("DOMStorage." + event, self.written)
        self.loading = True
        page.goto(self.home)
        page.locator("flt-semantics-placeholder").evaluate("el => el.click()")
        page.get_by_text("Comparer deux versions", exact=True).first.wait_for()
        self.loading = False
        self.check(page)
        return page

    def written(self, event):
        """Every write is read, even if the item is deleted before the next check."""
        if not event["storageId"]["isLocalStorage"] or event["key"] != SAVED:
            self.errors.add("Web write")
        text = normalized(event["newValue"])
        if any(marker in text for marker in self.never_saved):
            self.errors.add("saved text")

    def check(self, page):
        self.inspect(self.session.send("Page.getNavigationHistory"), "history")
        self.inspect(page.evaluate("[location.href, history.state, document.title]"), "URL or title")
        if page.context.cookies() or page.evaluate("""async saved =>
                Object.keys(localStorage).some(key => key !== saved)
                || sessionStorage.length || (await indexedDB.databases()).length""", SAVED):
            self.errors.add("storage")
        require(not self.errors, ", ".join(sorted(self.errors)))

    def public_cache(self, page):
        # The content of every response must be identical to the local build.
        records = page.evaluate("""async () => {
          const result = [];
          for (const key of await caches.keys()) {
            const cache = await caches.open(key);
            for (const req of await cache.keys()) {
              const res = await cache.match(req);
              const bytes = await crypto.subtle.digest('SHA-256', await res.arrayBuffer());
              const hash = Array.from(new Uint8Array(bytes),
                  b => b.toString(16).padStart(2,'0')).join('');
              result.push([req.url, hash, [...req.headers], [...res.headers]]);
            }
          }
          return [await caches.keys(), result,
             (await navigator.serviceWorker.getRegistrations()).map(r => r.active?.scriptURL)];
        }""")
        names, resources, workers = records
        self.inspect((names, workers, [(url, headers) for url, _, *headers in resources]), "cache")
        version = (ROOT / "och-worker.js").read_text().split('"')[1]
        require(names == ["och-public:" + self.home + ":" + version]
                and workers == [self.home + "och-worker.js"], "cache scope")
        expected = {self.home + name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest()
                    for name in PUBLIC}
        require(len(resources) == len(expected)
                and {url: digest for url, digest, *_ in resources} == expected, "modified cache")
        self.prepared = True
        self.check(page)
