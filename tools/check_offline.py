"""Local acceptance test of the Web version. Real service worker, isolated origin, no screenshots."""
import hashlib
import mimetypes
import os
import shutil
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import Error, sync_playwright

from flutter_input import TAKEOVER, focus
from offline import PUBLIC

ROOT = Path(__file__).resolve().parents[1] / "build/web"
MARKER = "ochfictiflocal"
PREFIX = "/app/"


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def updated(index):
    return index.replace(b"<head>", b"<head><!--B-->", 1)


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        server = self.server
        if MARKER in (self.path + str(self.headers)).lower():
            server.leak = True
        if not server.online:
            return self.send_error(503)
        if self.path == "/":
            self.send_response(200)
            self.send_header("Content-Type", "text/html")
            self.end_headers()
            self.wfile.write(b"<!doctype html><title>Observation</title>")
            return
        name = self.path.removeprefix(PREFIX) or "index.html"
        if not self.path.startswith(PREFIX) or name not in (*PUBLIC, "och-worker.js"):
            return self.send_error(404)
        data = (ROOT / name).read_bytes()
        if server.edition == "outage" and name == "main.dart.js":
            return self.send_error(503)
        if server.edition == "retirement":
            if name == "och-worker.js":
                data = Path(__file__).with_name("retire_worker.js").read_bytes()
        elif server.edition != "A":
            if name == "och-worker.js":
                # Simulate a new release, with a different page and its
                # expected checksum. The broken version serves an outdated page.
                index = (ROOT / "index.html").read_bytes()
                old = hashlib.sha256(index).hexdigest().encode()
                new = hashlib.sha256(updated(index)).hexdigest().encode()
                data = data.replace(old, new).replace(b'VERSION = "', b'VERSION = "B', 1)
            if name == "index.html" and server.edition != "incomplete":
                data = updated(data)
        self.send_response(200)
        self.send_header("Content-Type", mimetypes.guess_type(name)[0] or "application/octet-stream")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


def run(browser, server):
    home = f"http://127.0.0.1:{server.server_port}{PREFIX}"
    context = browser.new_context(viewport={"width": 360, "height": 760},
                                  is_mobile=True, has_touch=True, locale="fr-FR")
    context.set_default_timeout(30000)
    context.add_init_script(TAKEOVER)

    def connect(online):
        server.online = online
        context.set_offline(not online)

    def page_for_test():
        page = context.new_page()
        page.goto(home)
        page.locator("flt-semantics-placeholder").evaluate("node => node.click()")
        page.get_by_text("Comparer deux versions", exact=True).first.wait_for()
        return page

    def status(page, action="status"):
        return page.evaluate("action => window.ochOffline(action)", action)

    def button(page, label):
        page.get_by_role("button", name=label, exact=True).first.click()

    def open_sheet(page):
        page.get_by_role("checkbox", name="Mégane dCi", exact=True).first.click()
        page.get_by_role("checkbox", name="RENAULT MEGANE").first.wait_for()
        page.get_by_role("checkbox", name="RENAULT MEGANE").first.click()
        button(page, "Voir la fiche")
        page.get_by_text("Fiche technique", exact=True).first.wait_for()

    neighbour = "och-public:" + home + "neighbour/:control"

    def public_only(page):
        names = page.evaluate("""async neighbour => {
          const names = await caches.keys();
          const owned = names.filter(n => n.startsWith('och-public:' + document.baseURI + ':'));
          if (!names.includes(neighbour) || owned.length !== 1) return [];
          const cache = await caches.open(owned[0]);
          return (await cache.keys()).map(r => r.url);
        }""", neighbour)
        require(sorted(names) == sorted(home + f for f in PUBLIC), "Cache scope")
        require(not server.leak, "Marker transmitted")
        # The files have their own storage, outside the public copy.
        require(not page.evaluate("""async () =>
                    Object.keys(localStorage).some(key => key !== 'och-files:/app/')
                    || sessionStorage.length
                    || (await indexedDB.databases()).length"""), "Private storage")

    connect(False)
    cold = context.new_page()
    try:
        cold.goto(home)
    except Error as exc:
        if "ERR_INTERNET_DISCONNECTED" not in str(exc):
            raise
    else:
        raise RuntimeError("Unexpected cold start")
    cold.close()

    connect(True)
    page = page_for_test()
    require(status(page) == "absent", "Unsolicited copy")
    # Same origin and naming convention, different path.
    page.evaluate("async key => {await caches.open(key)}", neighbour)
    button(page, "Hors ligne")
    button(page, "Préparer hors ligne")
    page.get_by_text("Prêt hors ligne", exact=False).first.wait_for(timeout=90000)
    public_only(page)
    button(page, "Back")
    button(page, "Mes dossiers")
    field = page.get_by_role("textbox", name="Version annoncée").first
    focus(page, field)
    page.keyboard.insert_text(MARKER)
    require(field.input_value() == MARKER, "Marker input")
    public_only(page)
    page.close()

    connect(False)
    page = page_for_test()
    require(status(page) == "ready", "Offline restart")
    button(page, "Mes dossiers")
    field = page.get_by_role("textbox", name="Version annoncée").first
    focus(page, field)
    require(field.input_value() == MARKER, "Saved file missing after restart")
    button(page, "Back")
    open_sheet(page)
    public_only(page)

    connect(True)
    for failure in ("incomplete", "outage"):
        server.edition = failure
        result = page.evaluate("() => window.ochOffline('prepare').catch(() => 'failed')")
        require(result == "failed", "Incomplete update accepted")
        require(status(page) == "ready", "Last version lost")
        public_only(page)
    page.close()
    connect(False)
    page = page_for_test()
    require(status(page) == "ready", "Catalogue lost after interruption")

    connect(True)
    # Observe transitions without keeping a client in scope.
    observer = context.new_page()
    observer.goto(home.removesuffix("app/"))

    def wait_for_transition(expected):
        deadline = time.monotonic() + 30
        while time.monotonic() < deadline:
            state = observer.evaluate("""async scope => {
                const regs = await navigator.serviceWorker.getRegistrations();
                const reg = regs.find(r => r.scope === scope);
                if (!reg) return 'absent';
                return reg.waiting ? 'waiting' : reg.active?.state;
            }""", home)
            if state == expected:
                return
            time.sleep(0.1)
        raise RuntimeError("Service worker transition not completed")

    def switch_edition(page, target):
        previous = server.edition
        server.edition = target
        require(status(page, "prepare") == "waiting", "Activated during a visit")
        require(("<!--B-->" in page.content()) == (previous == "B"), "Page replaced")
        page.close()
        wait_for_transition("activated")
        connect(False)
        page = page_for_test()
        require(("<!--B-->" in page.content()) == (target == "B"), "Wrong edition")
        require(status(page) == "ready", "Copy unavailable after the change")
        public_only(page)
        return page

    server.edition = "A"
    page = switch_edition(page, "B")
    connect(True)
    page = switch_edition(page, "A")
    open_sheet(page)
    connect(True)
    page.evaluate("""async () => {
      const key = (await caches.keys()).find(n => n.startsWith('och-public:' + document.baseURI + ':'));
      await (await caches.open(key)).delete(new URL('assets/assets/ademe.json', document.baseURI));
    }""")
    require(status(page) == "incomplete:catalogue ADEME", "Eviction not detected")
    require(status(page, "prepare") == "ready", "Repair failed")
    public_only(page)
    require(status(page, "purge") == "absent", "Deletion failed")
    require(page.evaluate("caches.keys()") == [neighbour], "Purge outside scope")
    page.close()

    # Return to a version that predates offline support.
    # Keep another tab open to check deferred retirement.
    page = page_for_test()
    require(status(page, "prepare") == "ready", "New preparation failed")
    other = page_for_test()
    server.edition = "retirement"
    page.evaluate("async () => {await (await navigator.serviceWorker.getRegistration()).update()}")
    wait_for_transition("waiting")
    page.close()
    connect(False)
    require(status(other) == "waiting", "Retired during a visit")
    open_sheet(other)
    public_only(other)
    other.close()
    wait_for_transition("absent")
    require(observer.evaluate("caches.keys()") == [neighbour], "Retirement outside scope")
    connect(True)
    page = page_for_test()
    require(status(page) == "absent", "Copy found after retirement")
    require(not server.leak, "Marker transmitted")
    context.close()


if __name__ == "__main__":
    with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
        server.online, server.leak, server.edition = True, False, "A"
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as pw:
                browser = pw.chromium.launch(
                    executable_path=os.getenv("CHROMIUM") or shutil.which("chromium"),
                    headless=True,
                )
                try:
                    run(browser, server)
                    print("Offline use, recovery, rollback, eviction, purge and retirement verified.")
                finally:
                    browser.close()
        finally:
            server.shutdown()
