"""Local measurement of the Web build under /app/ with Chromium and Playwright."""
import gzip
import json
import mimetypes
import os
import platform
import re
import shutil
import statistics
import threading
from functools import lru_cache
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from importlib.metadata import version
from pathlib import Path
from urllib.parse import unquote, urlsplit

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1] / "build/web"
TRIALS = 5
RATE = 4_000_000 // 8
LATENCY_MS = 100
CHROMIUM = os.getenv("CHROMIUM") or shutil.which("chromium")
SIZES = {}


@lru_cache(maxsize=64)
def compressed(name):
    path = (ROOT / name).resolve()
    if not path.is_relative_to(ROOT) or not path.is_file():
        raise FileNotFoundError
    data = path.read_bytes()
    body = gzip.compress(data, compresslevel=6, mtime=0)
    SIZES[name] = [len(data), len(body)]
    return body


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        path = unquote(urlsplit(self.path).path)
        if not path.startswith("/app/"):
            return self.send_error(404)
        name = path[5:] or "index.html"
        try:
            body = compressed(name)
        except FileNotFoundError:
            return self.send_error(404)
        self.send_response(200)
        self.send_header("Content-Type", mimetypes.guess_type(name)[0] or "application/octet-stream")
        self.send_header("Content-Encoding", "gzip")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "public, max-age=3600")
        self.end_headers()
        self.wfile.write(body)


def measure(page, url):
    page.goto(url, wait_until="commit")
    page.locator("flt-semantics-placeholder").evaluate("el => el.click()")
    page.get_by_text("Comparer deux versions", exact=True).wait_for()
    page.get_by_role("checkbox", name="Mégane dCi", exact=True).click()
    # March 2015 alone gives 20 results, both editions give 40.
    # Flutter exposes the counter as the name of a group.
    page.get_by_label(re.compile(r"^[24]0 résultat\(s\)")).first.wait_for()
    result = page.evaluate("Math.round(performance.now())")
    page.get_by_label(re.compile(r"^40 résultat\(s\)")).first.wait_for()
    return page.evaluate("""result => ({
        frame_ms: Math.round(window.firstFrame),
        result_ms: result,
        all_editions_ms: Math.round(performance.now()),
        transfers: performance.getEntriesByType('resource').concat(
          performance.getEntriesByType('navigation')).filter(r =>
            r.name.startsWith(location.origin + '/app/') && r.transferSize > 0
          ).length
    })""", result)


def run(url):
    results = []
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=CHROMIUM, headless=True)
        for _ in range(TRIALS):
            context = browser.new_context(
                viewport={"width": 360, "height": 800}, device_scale_factor=2,
                is_mobile=True, has_touch=True, locale="fr-FR", service_workers="block")
            page = context.new_page()
            page.set_default_timeout(60000)
            page.add_init_script("""addEventListener('flutter-first-frame', () => {
                window.firstFrame = performance.now();
            }, {once: true})""")
            session = context.new_cdp_session(page)
            session.send("Network.enable")
            session.send("Network.emulateNetworkConditions", {
                "offline": False, "latency": LATENCY_MS,
                "downloadThroughput": RATE, "uploadThroughput": RATE})
            cold = measure(page, url)
            page.goto("about:blank")
            warm = measure(page, url)
            context.close()
            if not all(r["frame_ms"] and r["result_ms"] >= r["frame_ms"] for r in (cold, warm)):
                raise RuntimeError("First render not measured")
            if warm["transfers"] >= cold["transfers"]:
                raise RuntimeError("Warm cache not demonstrated")
            results.append({"cold": cold, "warm": warm})
            print(json.dumps(results[-1]), flush=True)
        print(browser.version, platform.platform(), "Playwright", version("playwright"))
        browser.close()
    for mode in ("cold", "warm"):
        print(mode, {key: statistics.median(r[mode][key] for r in results)
                     for key in ("frame_ms", "result_ms", "all_editions_ms", "transfers")})
    print(json.dumps(SIZES, indent=2, sort_keys=True))
    print("Raw total, gzip", [sum(values) for values in zip(*SIZES.values())])


if __name__ == "__main__":
    if '<base href="/app/">' not in (ROOT / "index.html").read_text(encoding="utf-8"):
        raise SystemExit("Compile for OpenCarHistory/app before measuring.")
    with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            run(f"http://127.0.0.1:{server.server_port}/app/")
        finally:
            server.shutdown()
