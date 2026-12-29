"""Chromium acceptance test on the local build with two fictional pairs, without traces."""
import os
import shutil
from pathlib import Path
from urllib.parse import unquote, urlsplit

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1] / "build/web"
HOME = "http://localhost/app/"
CASES = (
    ("VIN", "ZZZTEST0000000000", "ZZZTEST0000000001", "Écart"),
    ("Plaque", "SS-000-SS", "ss 000 ss", "Concordance"),
)


def run(browser):
    context = browser.new_context(
        viewport={"width": 360, "height": 760}, locale="fr-FR",
        service_workers="block", accept_downloads=False,
    )
    page = context.new_page()
    violations = set()
    loaded = False

    def inspect(value, category):
        text = unquote(str(value)).upper().replace(" ", "").replace("-", "")
        if any(marker in text for marker in ("ZZZTEST0000", "SS000SS")):
            violations.add(category)

    def serve(route):
        req = route.request
        inspect([req.url, req.headers, req.post_data], "request")
        url = urlsplit(req.url)
        path = (ROOT / (unquote(url.path[5:]) or "index.html")).resolve()
        if (loaded or req.method != "GET" or not req.url.startswith(HOME)
                or url.query or not path.is_relative_to(ROOT) or not path.is_file()):
            violations.add("unexpected request")
            route.abort()
            return
        route.fulfill(path=path)

    context.route("**/*", serve)
    context.on("console", lambda m: inspect(m.text, "console"))
    context.on("weberror", lambda _: violations.add("JavaScript error"))
    page.on("websocket", lambda _: violations.add("WebSocket"))
    page.on("download", lambda _: violations.add("download"))
    page.on("popup", lambda _: violations.add("external window"))
    page.on("framenavigated", lambda frame: inspect(frame.url, "navigation"))
    session = context.new_cdp_session(page)

    def check():
        inspect(session.send("Page.getNavigationHistory"), "history")
        inspect(page.evaluate("[location.href, history.state, document.title]"), "URL")
        # The result of a comparison is saved with the files, never the two values.
        inspect(page.evaluate("Object.entries(localStorage)"), "saved text")
        stored = page.evaluate("""async () =>
            Object.keys(localStorage).some(key => key !== 'och-files:/app/') || sessionStorage.length
            || (await indexedDB.databases()).length || (await caches.keys()).length""")
        if stored or context.cookies():
            violations.add("storage")
        if violations:
            raise RuntimeError("Failed · " + ", ".join(sorted(violations)))

    def click(name):
        page.get_by_role("button", name=name, exact=True).first.click()

    page.goto(HOME)
    page.locator("flt-semantics-placeholder").evaluate("el => el.click()")
    page.get_by_text("Comparer deux versions", exact=True).wait_for()
    loaded = True
    click("Mes dossiers")
    for kind, first, second, expected in CASES:
        click("Comparer · " + kind)
        for i, value in enumerate((first, second), 1):
            field = page.get_by_label("Document " + str(i), exact=True).first
            field.click()
            # DOM focus sometimes comes before the field is connected to Flutter.
            # Wait for the keyboard configuration before simulating a paste.
            page.wait_for_function("""el => el === document.activeElement
                && el.type === 'password' && el.getAttribute('autocapitalize') === 'off'""",
                arg=field.element_handle())
            page.keyboard.insert_text(value)
            check()
        click("Comparer")
        page.get_by_text(kind + " · " + expected, exact=False).first.wait_for()
        inspect(page.locator("body").aria_snapshot(), "result")
        inspect(page.evaluate("Array.from(document.querySelectorAll('input,textarea'), e => e.value)"),
                "leftover field")
        check()
        click("Retirer le résultat · " + kind)
        page.get_by_text(kind + " · " + expected, exact=False).first.wait_for(state="detached")
        check()
    context.close()


if __name__ == "__main__":
    with sync_playwright() as pw:
        browser = pw.chromium.launch(
            executable_path=os.getenv("CHROMIUM") or shutil.which("chromium"),
            headless=True,
        )
        try:
            run(browser)
            print("Local comparisons and removal of results verified.")
        finally:
            browser.close()
