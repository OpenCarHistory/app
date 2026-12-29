"""Local acceptance test of the Web build. No value, trace or screenshot in the report."""
from io import BytesIO
import os
import shutil
import threading

from playwright.sync_api import expect, sync_playwright
from pypdf import PdfReader

from check_identifiers import CASES
from dossier_audit import (Audit, AuditFailure, LocalHandler, LocalServer, SAVED,
                           normalized, require)

SEARCH, DRAFT, FIRST, CORRECTED, SECOND = (
    "ochfictifqxa", "ochfictifqxb", "ochfictifqxc", "ochfictifqxd", "ochfictifqxe",
)
PRIVATE = [SEARCH, DRAFT, FIRST, CORRECTED, SECOND,
           *(v for _, one, two, _ in CASES for v in (one, two))]
MISMATCH = "VIN · les deux saisies diffèrent"
MILEAGE = "156789"
READING = "148321"
OTHER_MILEAGE = "165432"
INVALID = "31/02/2024"
DECLARATION = "23/06/2025"
DAY = "18/04/2024"
REPORT = "15/06/2025"
# The comparison, the search and the draft never reach the saved files.
NEVER_SAVED = [SEARCH, DRAFT, *(v for _, one, two, _ in CASES for v in (one, two))]
ALL_MARKERS = PRIVATE + [DECLARATION, DAY, INVALID, REPORT, MILEAGE, READING, OTHER_MILEAGE]

# Explicit outputs are observed in memory, without touching the system.
MOCKS = """
window.calls = {copies: [], links: [], prints: 0, updates: 0};
window.print = () => { calls.prints++ };
window.open = (...args) => { calls.links.push(args) };
Object.defineProperty(navigator, 'clipboard', {value: {
  writeText: async text => {
    calls.copies.push(text);
    if (calls.copies.length === 1) throw new Error('Simulated refusal');
  }
}});
for (const [type, name] of [[window.ServiceWorkerContainer, 'register'],
                            [window.ServiceWorkerRegistration, 'update']]) {
  const original = type?.prototype[name];
  if (original) type.prototype[name] = function (...args) {
    calls.updates++;
    return original.apply(this, args);
  };
}
// Flutter takes over a field a few milliseconds after DOM focus. It then writes its
// configuration, the value and the cursor in one go. Only this step touches autocorrect.
window.attached = null;
addEventListener('focusout', () => { attached = null }, true);
new MutationObserver(records => { attached = records.at(-1).target }).observe(
  document, {subtree: true, attributeFilter: ['autocorrect']});
"""


class Visit:
    def __init__(self, audit, page):
        self.audit, self.page = audit, page

    def check(self):
        self.audit.check(self.page)

    def click(self, label, role="button"):
        self.page.get_by_role(role, name=label, exact=True).first.click()
        self.check()

    def wait(self, text):
        self.page.get_by_text(text).or_(self.page.get_by_label(text)).first.wait_for()
        self.check()

    def field(self, label):
        return self.page.get_by_label(label).first

    def focus(self, field, *, tab=False):
        if tab:
            self.page.keyboard.press("Tab")
        else:
            field.click()
        expect(field).to_be_focused()
        # Before this, the DOM field is empty whatever the file holds, and Flutter
        # overwrites any key pressed or selection made.
        self.page.wait_for_function("attached && attached === document.activeElement")

    def value(self, label, expected):
        field = self.field(label)
        self.focus(field)
        expect(field).to_have_value(expected)

    def tab(self, name, fragment):
        self.click(name, "tab")
        self.wait(fragment)
        # The previous panel stays in the page until the end of the transition.
        panel = self.page.get_by_role("tabpanel")
        expect(panel).to_have_count(1)
        return panel.aria_snapshot()

    def fill(self, label, text, *, tab=False):
        field = self.field(label)
        self.focus(field, tab=tab)
        self.page.keyboard.press("Control+a")
        self.page.keyboard.insert_text(text)
        require(field.input_value() == text, "input")
        self.check()

    def absent(self, markers):
        # Include unlabelled fields and those that are not visible.
        fields = self.page.evaluate("""Array.from(document.querySelectorAll(
            'input,textarea'), field => field.value)""")
        view = normalized((fields, self.page.locator("body").aria_snapshot()))
        require(not any(normalized(v) in view for v in markers), "leftover value")

    def seller(self):
        search = self.page.get_by_role("textbox").first
        self.focus(search)
        search.press_sequentially(SEARCH, delay=45)
        self.wait("Aucune version trouvée")
        require(search.input_value() == SEARCH, "search")
        self.click("Effacer")
        self.click("Demander les documents")
        self.fill("Message à personnaliser", DRAFT)
        require(not self.page.evaluate("calls.copies.length || calls.links.length"), "premature output")
        self.click("Copier le message")
        self.wait("Copie indisponible")
        self.click("Copier le message")
        self.wait("Message copié")
        require(self.page.evaluate("calls.copies") == [DRAFT, DRAFT], "voluntary copy")
        self.click("Guide acheteur HistoVec")
        require(self.page.evaluate("calls.links") == [[
            "https://histovec.interieur.gouv.fr/histovec/acheteur",
            "_blank", "noopener,noreferrer"]], "external destination")
        self.click("Back")
        self.click("Demander les documents")
        self.field("Message à personnaliser").wait_for()
        self.absent([DRAFT, SEARCH])
        self.click("Back")

    def folders(self):
        self.click("Mégane dCi", "checkbox")
        self.page.get_by_role("checkbox", name="RENAULT MEGANE").first.click()
        self.click("Mes dossiers")
        self.click("Associer une fiche")
        self.page.get_by_role("button", name="RENAULT MEGANE").first.click()
        self.wait("Fiche candidate")
        self.fill("Version annoncée", FIRST)
        self.fill("Version annoncée", CORRECTED)
        self.fill("Date de déclaration", DECLARATION)
        # Off screen, Playwright DOM scrolling can shift the targets
        # relative to the Flutter canvas and click on « Retirer la fiche ».
        self.fill("Kilométrage annoncé", MILEAGE, tab=True)
        self.wait("Fiche candidate")
        self.click("Voiture B")
        self.model("")
        self.fill("Version annoncée", SECOND)
        self.fill("Kilométrage annoncé", OTHER_MILEAGE)
        self.click("Voiture A")
        self.model(CORRECTED)
        self.wait("Fiche candidate")

    def saved(self):
        return self.page.evaluate("key => localStorage.getItem(key)", SAVED)

    def model(self, value):
        self.value("Version annoncée", value)
        if not value:
            self.value("Date de déclaration", "")
            self.value("Kilométrage annoncé", "")
        self.check()

    def identifiers(self):
        for kind, one, two, expected in CASES:
            self.click("Comparer · " + kind)
            for i, value in enumerate((one, two), 1):
                label = "Document " + str(i)
                require(self.field(label).get_attribute("type") == "password", "unmasked field")
                self.fill(label, value)
            self.click("Comparer")
            self.wait(kind + " · " + expected)
            require(not self.page.locator("input[type=password]").count(), "leftover field")

    def inspection(self):
        self.click("Ajouter un contrôle")
        self.click("Origine Déclaration")
        self.click("PV consulté", "menuitem")
        self.fill("Date du contrôle", INVALID)
        self.fill("Relevé du compteur", READING)
        self.click("Enregistrer le contrôle")
        self.wait("Date attendue")
        self.fill("Date du contrôle", DAY)
        self.click("Unité unité inconnue")
        self.click("km", "menuitem")
        self.click("Enregistrer le contrôle")
        self.wait(READING + " km")

    def history(self):
        self.click("Relevés HistoVec (0)")
        self.click("Ajouter un relevé")
        self.fill("Date du rapport", REPORT)
        self.page.get_by_role("checkbox").first.click()
        self.click("Enregistrer le relevé")
        self.page.get_by_role("group", name="Transcription confirmée").first.wait_for()
        self.click("Back")

    def questions(self):
        self.click("Préparer ma visite")
        self.tab("Questions", MISMATCH)
        self.absent(PRIVATE + ["Plaque ·", "Concordance"])
        self.click("Back")

    def export(self):
        self.click("Relire la synthèse")
        self.page.get_by_role("button", name="Enregistrer en PDF").first.wait_for()
        self.page.get_by_role("button", name="Relire la synthèse").first.wait_for(state="detached")
        self.absent(PRIVATE + [INVALID, OTHER_MILEAGE])
        self.click("Enregistrer en PDF")
        self.click("Annuler")
        require(not self.page.evaluate("calls.prints || document.querySelector('#och-report')"),
                "printing without consent")
        self.click("Enregistrer en PDF")
        self.click("Ouvrir l’impression")
        self.page.wait_for_function("calls.prints === 1 && !!document.querySelector('#och-report')")
        html = self.page.locator("#och-report").text_content()
        pdf = PdfReader(BytesIO(self.page.pdf(format="A4", display_header_footer=False)))
        text = normalized(" ".join(p.extract_text() for p in pdf.pages))
        require(all(normalized(v) in text for v in (DECLARATION, DAY, REPORT, READING, MILEAGE, "ADEME")),
                "incomplete summary")
        require(not any(normalized(v) in normalized((text, html, pdf.metadata))
                        for v in PRIVATE + [INVALID, OTHER_MILEAGE, "M10REN", "BZ0R02"]), "unredacted export")
        require(normalized(MISMATCH) in text and normalized("Plaque ·") not in text
                and "CONCORDANCE" not in text, "document comparison")
        require(pdf.metadata.title == "OpenCarHistory" and not pdf.metadata.author
                and not pdf.attachments and not any(p.get("/Annots") for p in pdf.pages),
                "properties or attachments")
        require(not self.page.locator("#och-report").count(), "temporary table")
        self.click("Back")

    def clear(self):
        self.click("Effacer ce dossier")
        self.click("Annuler")
        self.model(CORRECTED)
        self.click("Effacer ce dossier")
        self.click("Confirmer l’effacement")
        self.model("")
        self.wait("Aucun PV consulté")
        self.absent(ALL_MARKERS)
        # B keeps its saved entries, A leaves none.
        saved = normalized(self.saved())
        require(normalized(SECOND) in saved and not any(
            normalized(marker) in saved for marker in ALL_MARKERS
            if marker not in (SECOND, OTHER_MILEAGE)), "saved text after erasure")
        self.page.get_by_role("button", name="Relevés HistoVec (0)").first.wait_for()
        require(not self.page.get_by_role("button", name="Retirer la fiche").count(),
                "record kept")
        require(not self.page.get_by_role("button", name="Retirer le résultat").count(),
                "comparison kept")
        self.click("Voiture B")
        self.model(SECOND)
        self.click("Effacer les deux dossiers")
        self.click("Confirmer l’effacement")
        self.model("")
        require(self.saved() is None, "saved text after erasure")
        for label in ("Voiture A", "Voiture B"):
            self.click(label)
            self.model("")
            self.absent(ALL_MARKERS)
        self.click("Back")
        self.click("Mes dossiers")
        self.model("")


def run(browser, server):
    audit = Audit(server, ALL_MARKERS, NEVER_SAVED)
    context = browser.new_context(viewport={"width": 390, "height": 844}, locale="fr-FR",
                                  accept_downloads=False)
    context.set_default_timeout(12000)
    context.add_init_script(MOCKS)
    audit.observe(context)
    page = audit.page(context)
    visit = Visit(audit, page)
    visit.seller()
    visit.folders()
    visit.identifiers()
    visit.inspection()
    visit.click("Back")
    require(not page.evaluate("caches.keys().then(keys => keys.length)"), "premature cache")
    visit.click("Hors ligne")
    audit.loading = True
    visit.click("Préparer hors ligne")
    page.get_by_text("Prêt hors ligne", exact=False).first.wait_for(timeout=90000)
    audit.loading = False
    audit.public_cache(page)
    server.online = False
    context.set_offline(True)
    visit.click("Back")
    visit.click("Mes dossiers")
    visit.model(CORRECTED)
    visit.history()
    visit.questions()
    visit.export()
    visit.clear()
    require(page.evaluate("calls.copies.length === 2 && calls.links.length === 1 "
                          "&& calls.prints === 1"), "extra output")
    require(page.evaluate("calls.updates") == 1, "update requested by the page")
    audit.public_cache(page)
    visit.fill("Version annoncée", FIRST)
    page.close()
    page = audit.page(context)
    visit = Visit(audit, page)
    visit.click("Mes dossiers")
    visit.click("Voiture B")
    visit.model(FIRST)
    # Nothing erased earlier may come back with the saved file.
    visit.absent([marker for marker in ALL_MARKERS if marker != FIRST])
    visit.click("Effacer les deux dossiers")
    visit.click("Confirmer l’effacement")
    visit.model("")
    require(visit.saved() is None, "saved text after erasure")
    server.online = True
    context.set_offline(False)
    page.wait_for_timeout(1000)
    audit.public_cache(page)
    require(page.evaluate("calls.updates") == 0, "update requested by the page")
    context.close()
    require(not audit.errors, ", ".join(sorted(audit.errors)))


def serve(scenario):
    with LocalServer(("127.0.0.1", 0), LocalHandler) as server:
        server.online, server.edition, server.leak = True, "A", False
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as pw:
                browser = pw.chromium.launch(
                    executable_path=os.getenv("CHROMIUM") or shutil.which("chromium"),
                    headless=True, args=["--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1"],
                )
                try:
                    scenario(browser, server)
                finally:
                    browser.close()
        finally:
            server.shutdown()


def verify(scenario):
    try:
        serve(scenario)
    except AuditFailure as exc:
        raise SystemExit(f"Release blocked · {exc}") from None
    except Exception as exc:
        # Playwright exceptions may include the value of a field.
        raise SystemExit("Release blocked · " + type(exc).__name__) from None


if __name__ == "__main__":
    verify(run)
    print("Verified · file input, return and erasure · network and history")
    print("Verified · log and storage · public cache and offline reopening")
    print("Verified · simulated copy and link · in-memory PDF printing")
