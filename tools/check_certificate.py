"""Registration certificate form: nothing typed leaves the page or outlives it."""
from playwright.sync_api import expect

from check_dossier import MOCKS, Visit, verify
from dossier_audit import Audit, require

# Public type shared by two rows of March 2015, without an individual identifier.
CNIT = "M10LEXVP000Y688"
MAKE, TYPE, NAME, POWER, FUEL = (
    "ochfictifqxg", "ochfictifqxh", "ochfictifqxi", "987654", "ochfictifqxj",
)
FIELDS = {
    "D.1 · Marque": MAKE,
    "D.2 · Type, variante et version": TYPE,
    "D.3 · Dénomination commerciale": NAME,
    "P.2 · Puissance nette maximale en kW": POWER,
    "P.3 · Type de carburant ou source d’énergie": FUEL,
}
MARKERS = [MAKE, TYPE, NAME, POWER, FUEL]


class Buyer(Visit):
    def open(self):
        self.click("Carte grise ou plaque seule ?")
        self.click("Chercher avec ces cases")
        expect(self.page.get_by_role("textbox")).to_have_count(6)

    def scenario(self):
        self.open()
        for label, value in FIELDS.items():
            self.fill(label, value)
        self.click("Chercher les versions")
        self.wait("Aucune version trouvée")
        self.wait("Recherche dans ADEME · Mars 2015 et ADEME · Mars 2014.")
        # Results never repeat what was typed.
        view = self.page.locator("body").aria_snapshot().lower()
        require(not any(marker in view for marker in MARKERS), "typed value on the results")
        self.click("Modifier les cases")
        self.click("Effacer les cases")
        self.absent(MARKERS)
        self.fill("D.2.1 · Code national d’identification du type (CNIT)", CNIT)
        self.click("Chercher les versions")
        self.wait("2 fiches possibles")
        self.wait("Version à confirmer")
        choices = self.page.get_by_role("checkbox", name="LEXUS RC F")
        expect(choices).to_have_count(2)
        for i in (0, 1):
            expect(choices.nth(i)).not_to_be_checked()
        self.click("Modifier les cases")
        self.fill("D.1 · Marque", MAKE)
        self.click("Back")
        self.open()
        self.absent([*MARKERS, CNIT])
        self.click("Back")


def run(browser, server):
    audit = Audit(server, MARKERS)
    context = browser.new_context(viewport={"width": 390, "height": 844}, locale="fr-FR",
                                  accept_downloads=False)
    context.set_default_timeout(12000)
    context.add_init_script(MOCKS)
    audit.observe(context)
    page = audit.page(context)
    buyer = Buyer(audit, page)
    buyer.wait("Comparer deux versions")
    buyer.scenario()
    # The page needs no network once it is loaded.
    server.online = False
    context.set_offline(True)
    buyer.scenario()
    require(page.evaluate("calls.copies.length + calls.links.length + calls.prints") == 0,
            "extra output")
    context.close()
    require(not audit.errors, ", ".join(sorted(audit.errors)))


if __name__ == "__main__":
    verify(run)
    print("Certificate form verified online and offline: no request, storage or leftover value.")
