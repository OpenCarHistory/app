"""Acceptance test without a system installation, on a temporary loopback origin."""
import json
import os
import shutil
import struct
import threading
from tempfile import TemporaryDirectory
from http.server import ThreadingHTTPServer
from urllib.parse import urljoin

from playwright.sync_api import sync_playwright

from check_offline import Handler, ROOT, require
from flutter_input import TAKEOVER, focus


def manifest(home):
    url = urljoin(home, "manifest.webmanifest")
    data = json.loads((ROOT / "manifest.webmanifest").read_text())
    for key in ("id", "start_url", "scope"):
        require(urljoin(url, data[key]) == home, key)
    require(data["display"] == "standalone", "Standalone display")
    sizes = set()
    for item in data["icons"]:
        path = urljoin(url, item["src"])
        require(path.startswith(home + "icons/"), "Icon scope")
        image = (ROOT / path.removeprefix(home)).read_bytes()
        width, height = struct.unpack(">II", image[16:24])
        require(image.startswith(b"\x89PNG\r\n\x1a\n"), "PNG format")
        require(item["sizes"] == f"{width}x{height}", "Dimensions")
        sizes.add(width)
    require({192, 512}.issubset(sizes), "Missing icons")
    return url


def run(browser, server):
    home = f"http://127.0.0.1:{server.server_port}/app/"
    url = manifest(home)
    page = browser.new_page(viewport={"width": 390, "height": 844}, is_mobile=True,
                            has_touch=True, locale="fr-FR")
    page.add_init_script(TAKEOVER + "window.open = (...args) => {window.destination = args}")
    session = page.context.new_cdp_session(page)
    session.send("Emulation.setSafeAreaInsetsOverride", {"insets": {"top": 38, "bottom": 26}})
    page.goto(home)
    page.locator("flt-semantics-placeholder").evaluate("node => node.click()")
    page.get_by_text("Comparer deux versions", exact=True).first.wait_for()
    info = session.send("Page.getAppManifest")
    require(info["url"] == url and not info["errors"], "Reading the manifest")
    require(page.locator("link[rel=apple-touch-icon]").evaluate("e => e.href")
            == home + "icons/icon-180.png", "Touch icon")

    def tap(label):
        page.get_by_role("button", name=label, exact=True).first.click()
        page.wait_for_timeout(500)

    def visible(name, height):
        box = page.get_by_role("button", name=name, exact=True).first.bounding_box()
        require(box and 38 <= box["y"] and box["y"] + box["height"] <= height - 26, name)

    visible("Hors ligne", 844)
    tap("Hors ligne")
    tap("Back")
    field = page.get_by_role("textbox").first
    focus(page, field)
    page.set_viewport_size({"width": 390, "height": 480})
    page.keyboard.insert_text("Megane dCi")
    page.get_by_role("checkbox", name="RENAULT MEGANE").first.wait_for()
    visible("Effacer", 480)
    page.set_viewport_size({"width": 390, "height": 844})
    page.get_by_role("checkbox", name="RENAULT MEGANE").first.click()
    tap("Voir la fiche")
    page.mouse.move(185, 600)
    page.mouse.wheel(0, 1500)
    page.wait_for_timeout(600)
    tap("Notice ADEME")
    tap("Annuler")
    require(not page.evaluate("window.destination"), "Left without consent")
    tap("Notice ADEME")
    tap("Ouvrir le site")
    destination = page.evaluate("window.destination")
    require(destination[0].startswith("https://www.data.gouv.fr/datasets/")
            and destination[1:] == ["_blank", "noopener,noreferrer"], "Public link")
    require(page.url == home, "Navigation outside the app")
    page.close()


def standalone(chromium, server):
    home = f"http://127.0.0.1:{server.server_port}/app/"
    with TemporaryDirectory() as profile:
        context = chromium.launch_persistent_context(
            profile, executable_path=os.getenv("CHROMIUM") or shutil.which("chromium"),
            headless=True, args=["--app=" + home], ignore_default_args=["about:blank"],
        )
        try:
            page = context.pages[0]
            page.wait_for_url(home)
            page.locator("flt-semantics-placeholder").evaluate("node => node.click()")
            page.get_by_text("Comparer deux versions", exact=True).first.wait_for()
            require(page.evaluate("matchMedia('(display-mode: standalone)').matches"),
                    "Standalone start")
            page.get_by_role("button", name="Mes dossiers", exact=True).first.click()
            page.get_by_role("button", name="Back", exact=True).first.click()
            page.get_by_text("Comparer deux versions", exact=True).first.wait_for()
        finally:
            context.close()


if __name__ == "__main__":
    with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
        server.online, server.leak, server.edition = True, False, "A"
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as pw:
                standalone(pw.chromium, server)
                browser = pw.chromium.launch(
                    executable_path=os.getenv("CHROMIUM") or shutil.which("chromium"),
                    headless=True,
                )
                try:
                    run(browser, server)
                    print("Manifest, simulated system areas and external destination verified.")
                finally:
                    browser.close()
        finally:
            server.shutdown()
