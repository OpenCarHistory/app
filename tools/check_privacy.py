"""Recette locale de la recherche Flutter Web. Aucune capture ni serveur."""
import os
import shutil
from pathlib import Path
from urllib.parse import unquote, urlsplit

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1] / "build/web"
HOME = "http://localhost/app/"
MARKER = "ochtestlocalqx"
CHROMIUM = os.getenv("CHROMIUM") or shutil.which("chromium")


def require(ok, category):
    if not ok:
        raise RuntimeError(f"Vérification en échec · {category}")


def run(browser):
    context = browser.new_context(service_workers="block", locale="fr-FR")
    page = context.new_page()
    violations = set()
    requests = []

    def inspect(value, category):
        if MARKER in unquote(str(value)).lower():
            violations.add(category)

    def serve(route):
        req = route.request
        requests.append(req.method)
        inspect([req.url, req.headers, req.post_data], "requête")
        url = urlsplit(req.url)
        path = (ROOT / (unquote(url.path[5:]) or "index.html")).resolve()
        if (req.method != "GET" or not req.url.startswith(HOME) or url.query
                or not path.is_relative_to(ROOT) or not path.is_file()):
            violations.add("ressource inattendue")
            route.abort()
            return
        route.fulfill(path=path)

    context.route("**/*", serve)
    context.on("console", lambda msg: inspect(msg.text, "console"))
    context.on("weberror", lambda _: violations.add("erreur JavaScript"))
    page.on("websocket", lambda _: violations.add("WebSocket"))
    page.on("framenavigated", lambda frame: inspect(frame.url, "navigation"))
    session = context.new_cdp_session(page)

    def state():
        snapshot = page.evaluate("""async () => ({
            url: location.href,
            history: JSON.stringify(history.state),
            local: Object.entries(localStorage),
            session: Object.entries(sessionStorage),
            databases: await indexedDB.databases(),
            caches: await caches.keys()
        })""")
        inspect(snapshot, "stockage ou URL")
        inspect(session.send("Page.getNavigationHistory"), "historique")
        require(snapshot["url"] == HOME, "chemin")
        require(not any(snapshot[k] for k in ("local", "session", "databases", "caches")),
                "stockage persistant ou de session")
        require(not context.cookies(), "cookies")
        require(not violations, ", ".join(sorted(violations)))

    def ready():
        page.locator("flt-semantics-placeholder").evaluate("el => el.click()")
        page.get_by_text("Comparer deux versions", exact=True).wait_for()

    page.goto(HOME)
    ready()
    state()
    field = page.get_by_role("textbox").filter(visible=True).first

    def search():
        # Une insertion en bloc peut viser un ancien champ pendant que
        # Flutter rétablit la saisie après effacement. Rejouer les frappes.
        field.click()
        field.press_sequentially(MARKER, delay=45)
        require(field.input_value() == MARKER, "saisie complète")
        page.get_by_text("Aucune version trouvée", exact=True).wait_for()

    for offline in (False, True):
        context.set_offline(offline)
        before = len(requests)
        search()
        state()
        page.get_by_role("button", name="Effacer").click()
        page.get_by_text("Comparer deux versions", exact=True).wait_for()
        state()
        require(len(requests) == before, "requête pendant la saisie ou l’effacement")

    context.set_offline(False)
    search()
    page.reload()
    ready()
    state()
    require(MARKER not in page.locator("body").aria_snapshot().lower(), "réinitialisation")
    context.close()
    print("Recherche locale, effacement et rechargement vérifiés en contexte vierge.")


if __name__ == "__main__":
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=CHROMIUM, headless=True)
        try:
            run(browser)
        finally:
            browser.close()
