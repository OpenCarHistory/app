"""Local acceptance test of the saved files: reload, switch, copy, second tab, blocked storage."""
import json

from check_dossier import MOCKS, Visit, verify
from check_identifiers import CASES
from dossier_audit import Audit, SAVED, require

FIRST, SECOND, DAY, READING = "ochfictifqxun", "ochfictifqxdeux", "18/04/2024", "148321"
NEVER_SAVED = [value for _, one, two, _ in CASES for value in (one, two)]
NAME = "OpenCarHistory.json"

BLOCKED = """for (const name of ['getItem', 'setItem', 'removeItem']) {
  Storage.prototype[name] = () => { throw new DOMException('Simulated refusal', 'SecurityError') };
}"""
# The only branch that differs in an app opened from the iPhone home screen.
IPHONE = """
window.shared = [];
Object.defineProperty(navigator, 'standalone', {value: true});
Object.defineProperty(navigator, 'canShare', {value: () => true});
Object.defineProperty(navigator, 'share', {value: async ({files}) => {
  shared.push([files[0].name, await files[0].text()]);
  if (shared.length === 1) throw new DOMException('Simulated cancellation', 'AbortError');
}});"""


class Keeper(Visit):
    def switch(self, state):
        self.page.get_by_role("switch", name="Garder mes dossiers").first.click()
        self.wait(state)

    def reload(self):
        self.audit.loading = True
        self.page.reload()
        self.page.locator("flt-semantics-placeholder").evaluate("el => el.click()")
        self.page.get_by_text("Comparer deux versions", exact=True).first.wait_for()
        self.audit.loading = False
        self.click("Mes dossiers")

    def enter(self):
        self.click("Mégane dCi", "checkbox")
        self.page.get_by_role("checkbox", name="RENAULT MEGANE").first.click()
        self.click("Mes dossiers")
        self.click("Associer une fiche")
        self.page.get_by_role("button", name="RENAULT MEGANE").first.click()
        self.wait("Fiche candidate")
        self.fill("Version annoncée", FIRST)
        self.identifiers()
        self.inspection()
        self.history()
        self.click("Préparer ma visite")
        self.click("Ajouter un entretien")
        self.fill("Date du fait", DAY)
        self.click("Enregistrer le relevé")
        self.page.get_by_role("button", name="Modifier").first.wait_for()
        self.click("Back")
        self.click("Voiture B")
        self.fill("Version annoncée", SECOND)

    def restored(self):
        self.value("Version annoncée", FIRST)
        self.wait("Fiche candidate")
        self.wait("RENAULT MEGANE")
        self.wait(READING + " km")
        for kind, _, _, expected in CASES:
            self.wait(kind + " · " + expected)
        self.page.get_by_role("button", name="Relevés HistoVec (1)").first.wait_for()
        self.click("Préparer ma visite")
        self.wait("Facture")
        self.click("Back")
        self.click("Voiture B")
        self.value("Version annoncée", SECOND)
        self.click("Voiture A")
        self.check()

    def ask_copy(self):
        self.click("Enregistrer une copie")
        self.click("Enregistrer")

    def choose(self, content, name=NAME):
        with self.page.expect_file_chooser() as chooser:
            self.page.get_by_role("button", name="Ouvrir une copie", exact=True).first.click()
        chooser.value.set_files({"name": name, "mimeType": "application/json", "buffer": content})


def journey(browser, server, script="", downloads=False):
    audit = Audit(server, [FIRST, SECOND, DAY, READING, *NEVER_SAVED], NEVER_SAVED)
    context = browser.new_context(viewport={"width": 390, "height": 844}, locale="fr-FR",
                                  accept_downloads=downloads)
    context.set_default_timeout(15000)
    context.add_init_script(MOCKS + script)
    audit.observe(context)
    return audit, context, Keeper(audit, audit.page(context))


def finish(audit, context):
    context.close()
    require(not audit.errors, ", ".join(sorted(audit.errors)))


def saving(browser, server):
    audit, context, first = journey(browser, server, downloads=True)
    first.enter()
    saved = first.saved()
    first.reload()
    first.restored()
    require(first.saved() == saved, "text changed by a reload")

    # A copy goes to the user only, through a fixed name and no request.
    audit.copy_allowed = True
    with first.page.expect_download() as download:
        first.ask_copy()
    audit.copy_allowed = False
    require(download.value.suggested_filename == NAME, "copy name")
    copy = download.value.path().read_bytes()
    require(copy.decode() == saved, "copy content")

    # Turning saving off removes the files from the device at once.
    first.switch("Rien n’est enregistré")
    require(first.saved() == "off", "saved text after turning off")
    first.reload()
    first.value("Version annoncée", "")
    first.absent([FIRST, SECOND, DAY, READING])
    first.switch("Dans ce navigateur, sans envoi")
    require(first.saved() is None, "saved text without data")

    # Refused files change nothing. The copy brings everything back.
    first.fill("Version annoncée", SECOND)
    for wrong in (b"", b"{}", copy[:-1], b"\xff\xfe", b" " * (1024 * 1024 + 1),
                  json.dumps({**json.loads(copy), "version": 2}).encode()):
        first.choose(wrong)
        first.wait("Rien n’a changé")
        first.value("Version annoncée", SECOND)
    first.choose(copy)
    first.click("Annuler")
    first.value("Version annoncée", SECOND)
    first.choose(copy)
    first.click("Remplacer les dossiers")
    first.wait("Copie ouverte")
    first.restored()
    require(first.saved() == saved, "copy not saved again")

    # A second tab never overwrites the first one without a choice.
    session = audit.session
    second = Keeper(audit, audit.page(context))
    second.click("Mes dossiers")
    second.fill("Version annoncée", SECOND)
    first.fill("Version annoncée", FIRST + "bis")
    first.wait("dans un autre onglet")
    require(FIRST not in first.saved(), "other tab overwritten")
    first.click("Reprendre les dossiers enregistrés")
    first.click("Reprendre")
    first.value("Version annoncée", SECOND)
    second.page.close()
    audit.session = session
    first.click("Effacer les deux dossiers")
    first.click("Confirmer l’effacement")
    first.page.wait_for_function("!localStorage.length")
    first.check()
    finish(audit, context)


def blocked(browser, server):
    audit, context, visit = journey(browser, server, BLOCKED)
    visit.click("Mes dossiers")
    visit.wait("ne sont pas enregistrés dans ce navigateur")
    visit.fill("Version annoncée", FIRST)
    finish(audit, context)


def iphone(browser, server):
    audit, context, visit = journey(browser, server, IPHONE)
    visit.click("Mes dossiers")
    visit.fill("Version annoncée", FIRST)
    visit.ask_copy()
    visit.page.wait_for_function("shared.length === 1")
    require(not visit.page.get_by_text("Copie transmise").count(), "cancelled copy announced")
    visit.ask_copy()
    visit.wait("Copie transmise")
    require(visit.page.evaluate("shared")[1] == [NAME, visit.saved()], "shared copy")
    finish(audit, context)


def run(browser, server):
    saving(browser, server)
    blocked(browser, server)
    iphone(browser, server)


if __name__ == "__main__":
    verify(run)
    print("Verified · saved files after a reload, switch, copy, second tab, blocked storage")
    print("Verified · simulated iPhone sheet · neither VIN nor plate in " + SAVED.split(":")[0])
