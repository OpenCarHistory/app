"""Impression simulée de la table Web. Aucun fichier ni serveur de test requis."""
from io import BytesIO
import os
from pathlib import Path
import shutil

from playwright.sync_api import sync_playwright
from pypdf import PdfReader

SCRIPT = Path(__file__).resolve().parents[1] / "build/web/print.js"


def check(browser):
    page = browser.new_page(service_workers="block")
    unexpected = []
    page.route("**/*", lambda route: (unexpected.append("requête"), route.abort()))
    page.on("pageerror", lambda _: unexpected.append("erreur"))
    page.context.set_offline(True)
    page.set_content("<title>OpenCarHistory</title><main>MARQUEURPRIVE</main>")
    page.add_script_tag(content=SCRIPT.read_text())
    page.evaluate("window.print = () => { window.requested = true }")
    for count in (1, 80):
        page.evaluate("data => window.ochPrint(JSON.stringify(data))", {
            "date": "15/06/2026", "model": "Étoile fictive",
            "warning": "Version à confirmer",
            "sections": [
                {"heading": "Fiche candidate", "lines": [
                    ["ADEME · Mars 2015", "Licence Ouverte · 90 kW"],
                ]},
                {"heading": "Lectures du compteur", "lines": [
                    [f"Relevé {i:03d}", "09/03/2026 · 143 800 km\nÉcart à vérifier"]
                    for i in range(count)
                ]},
            ],
        })
        if not page.evaluate("window.requested"):
            raise RuntimeError("Commande d’impression absente")
        pdf = PdfReader(BytesIO(page.pdf(format="A4", display_header_footer=False)))
        texts = [" ".join(p.extract_text().split()) for p in pdf.pages]
        if (len(texts) == 1) != (count == 1):
            raise RuntimeError("Pagination inattendue")
        if not all("Version à confirmer" in s and "Étoile fictive" in s for s in texts):
            raise RuntimeError("En-tête manquant")
        full = " ".join(texts)
        if any(s not in full for s in ("90 kW", "ADEME · Mars 2015", "Licence Ouverte")):
            raise RuntimeError("Attribution manquante")
        if any(full.count(s) != count for s in ("143 800 km", "09/03/2026", "Écart à vérifier")):
            raise RuntimeError("Relevé manquant ou répété")
        if pdf.metadata.title != "OpenCarHistory" or pdf.metadata.author:
            raise RuntimeError("Propriétés inattendues")
        if "MARQUEURPRIVE" in full + str(pdf.metadata) or unexpected:
            raise RuntimeError("Confidentialité")
        page.evaluate("window.dispatchEvent(new Event('afterprint')); window.requested = false")
        if page.locator("#och-report").count():
            raise RuntimeError("Document temporaire conservé")
        print(f"{count} ligne(s), {len(texts)} page(s) vérifiée(s)")
    page.close()


if __name__ == "__main__":
    with sync_playwright() as pw:
        browser = pw.chromium.launch(
            executable_path=os.getenv("CHROMIUM") or shutil.which("chromium"),
            headless=True,
        )
        try:
            check(browser)
        finally:
            browser.close()
