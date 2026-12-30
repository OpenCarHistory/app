"""Purchase journey online, then from a new offline window."""
from playwright.sync_api import expect

from check_dossier import MOCKS, REPORT, Visit, verify
from dossier_audit import Audit, require

# Public type shared by two rows of March 2015, without an individual identifier.
CNIT = "M10LEXVP000Y688"
MISSING = "modeleabsentfictif"
A, B = "Fictive alpha", "Fictive beta"
FIRST, LAST = "11/03/2024", "09/03/2026"


class Buyer(Visit):
    def search(self):
        box = self.page.get_by_role("textbox").first
        self.focus(box)
        box.press_sequentially(MISSING, delay=45)
        self.wait("Aucune version trouvée")
        self.wait("Cette archive couvre")
        self.click("Mes dossiers")
        self.model("")
        self.fill("Version annoncée", A)
        self.click("Back")
        self.click("Effacer")
        self.click("CNIT (D.2.1)")
        self.focus(box)
        box.press_sequentially(CNIT, delay=45)
        self.wait("2 résultat(s)")
        choices = self.page.get_by_role("checkbox", name="LEXUS RC F")
        expect(choices).to_have_count(2)
        for i in (0, 1):
            choices.nth(i).click()
        self.click("Comparer les 2")
        self.wait("Comparatif")
        self.page.get_by_role("group", name="Version · gauche").first.wait_for()
        view = self.page.locator("body").aria_snapshot()
        require("UXC1(EU,M)" in view and "UXC1(EU.M)" in view, "CNIT variants")
        require("ADEME · Mars 2015" in view, "edition")
        self.page.keyboard.press("Escape")
        self.click("Mes dossiers")
        self.model(A)
        self.click("Voiture B")
        self.model("")
        self.fill("Version annoncée", B)
        self.click("Voiture A")
        self.model(A)

    def control(self, day, value):
        self.click("Ajouter un contrôle")
        self.click("Origine Déclaration")
        self.click("PV consulté", "menuitem")
        self.fill("Date du contrôle", day)
        self.click("Résultat indiqué Non renseigné")
        self.click("Favorable", "menuitem")
        self.fill("Relevé du compteur", value)
        self.click("Unité unité inconnue")
        self.click("km", "menuitem")
        self.click("Enregistrer le contrôle")
        self.wait(value + " km")

    def readings(self, corrected):
        self.click("Préparer ma visite")
        delta = "+1 100 km" if corrected else "−3 400 km"
        meter = self.tab("Compteur", delta)
        require(delta in meter and meter.count("PV consulté") >= 2, "difference and sources")
        questions = self.tab("Questions", "HistoVec · aucun relevé")
        require("partager le rapport HistoVec" in questions, "report to request")
        require(("Baisse de compteur" in questions) != corrected, "decrease refreshed")
        require(("vérifier ces deux lectures" in questions) != corrected, "odometer question")
        self.click("Back")

    def same_day(self):
        self.click("Préparer ma visite")
        self.click("Ajouter un entretien")
        self.fill("Date du fait", LAST)
        self.fill("Compteur relevé", "148500")
        self.click("Unité unité inconnue")
        self.click("km", "menuitem")
        self.page.get_by_role("checkbox").first.click()
        self.click("Enregistrer le relevé")
        meter = self.tab("Compteur", "Lectures différentes le même jour")
        require("148 300 km" in meter and "148 500 km" in meter
                and "Aucune paire de relevés comparable" in meter, "same-day conflict")
        self.click("Chronologie", "tab")
        self.click("Modifier")
        self.fill("Compteur relevé", "148300")
        self.page.get_by_role("checkbox").first.click()
        self.click("Enregistrer le relevé")
        meter = self.tab("Compteur", "+1 100 km")
        require("Lectures différentes" not in meter, "conflict corrected")
        self.click("Back")

    def scenario(self):
        self.search()
        self.click("Préparer ma visite")
        initial = self.tab("Questions", "Contrôle technique · aucun PV consulté")
        require("fournir le dernier PV" in initial, "document to request")
        self.click("Back")
        self.page.get_by_role("switch", name="CT favorable").first.click()
        self.click("Ajouter un contrôle")
        self.click("Enregistrer le contrôle")
        self.page.get_by_role("switch", name="demander le dernier PV").first.wait_for()
        self.control(FIRST, "147200")
        self.control(LAST, "143800")
        self.page.get_by_role("switch", name="Critère satisfait").first.wait_for()
        self.readings(False)
        self.click("Modifier")
        self.value("Date du contrôle", LAST)
        self.fill("Relevé du compteur", "148300")
        self.click("Enregistrer le contrôle")
        self.wait("148300 km")
        self.readings(True)
        self.same_day()
        self.history()
        self.click("Associer une fiche")
        self.page.get_by_role("button", name="LEXUS RC F").first.click()
        self.click("Relire la synthèse")
        self.wait("LEXUS RC F")
        self.wait("Version à confirmer")
        self.wait("ne permet pas d’exclure un sinistre")
        self.wait("Dernier PV favorable")
        self.click("Back")
        self.click("Voiture B")
        self.model(B)
        self.wait("Aucun PV consulté")
        self.page.get_by_role("button", name="Relevés HistoVec (0)").first.wait_for()
        self.absent([A, FIRST, LAST, REPORT, "148300"])
        self.click("Back")


def run(browser, server):
    audit = Audit(server, [MISSING, A, B, FIRST, LAST, REPORT, "147200", "143800", "148300", "148500"])
    context = browser.new_context(viewport={"width": 390, "height": 844}, locale="fr-FR",
                                  accept_downloads=False)
    context.set_default_timeout(12000)
    context.add_init_script(MOCKS)
    audit.observe(context)
    page = audit.page(context)
    buyer = Buyer(audit, page)
    buyer.scenario()
    buyer.click("Hors ligne")
    audit.loading = True
    buyer.click("Préparer hors ligne")
    page.get_by_text("Prêt hors ligne", exact=False).first.wait_for(timeout=90000)
    audit.public_cache(page)
    require(page.evaluate("calls.updates") == 1, "update requested by the page")
    page.close()
    server.online = False
    context.set_offline(True)
    page = audit.page(context)
    buyer = Buyer(audit, page)
    # The files come back in a new window without a network. Then start again from empty ones.
    buyer.click("Mes dossiers")
    buyer.model(A)
    buyer.wait("Fiche candidate")
    buyer.page.get_by_role("button", name="Relevés HistoVec (1)").first.wait_for()
    buyer.click("Effacer les deux dossiers")
    buyer.click("Confirmer l’effacement")
    buyer.click("Back")
    page.get_by_role("button", name="Effacer les deux dossiers").first.wait_for(state="detached")
    buyer.scenario()
    audit.public_cache(page)
    require(page.evaluate("calls.updates") == 0, "update requested by the page")
    context.close()
    require(not audit.errors, ", ".join(sorted(audit.errors)))


if __name__ == "__main__":
    verify(run)
    print("Buyer journey verified under /app/ online, then offline.")
