"""Local acceptance test of the confirmation asked before a reload or an exit."""
from check_dossier import MOCKS, Visit, verify
from dossier_audit import Audit, require

MODEL, MILEAGE = "ochfictifqxsortie", "156789"


def run(browser, server):
    audit = Audit(server, [MODEL, MILEAGE])
    context = browser.new_context(viewport={"width": 390, "height": 844}, locale="fr-FR")
    context.set_default_timeout(15000)
    context.add_init_script(MOCKS)
    audit.observe(context)
    page = audit.page(context)
    visit = Visit(audit, page)
    asked = []
    leaving = False

    def answer(dialog):
        audit.inspect(dialog.message, "confirmation")
        asked.append(dialog.type)
        if leaving:
            dialog.accept()
        else:
            dialog.dismiss()

    page.on("dialog", answer)

    def reloaded():
        """The page is replaced without a question."""
        audit.loading = True
        with page.expect_event("load"):
            page.evaluate("setTimeout(() => location.reload())")
        page.locator("flt-semantics-placeholder").evaluate("el => el.click()")
        page.get_by_text("Comparer deux versions", exact=True).first.wait_for()
        audit.loading = False
        visit.check()

    def kept(action, surface):
        """The browser asks, and refusing keeps the page and its input."""
        asked.clear()
        page.evaluate("window.sameDocument = true")
        with page.expect_event("dialog"):
            action()
        page.wait_for_timeout(300)
        require(asked == ["beforeunload"], surface + " without confirmation")
        require(page.evaluate("window.sameDocument === true"), surface + " not cancelled")
        visit.check()

    # Saved files need no question. They come back after the reload.
    visit.click("Mes dossiers")
    visit.fill("Version annoncée", MODEL)
    reloaded()
    require(not asked, "question although the files are saved")
    visit.click("Mes dossiers")
    visit.value("Version annoncée", MODEL)
    visit.click("Effacer ce dossier")
    visit.click("Confirmer l’effacement")

    # From here on, the user has turned saving off. Chromium only asks after a click
    # or a key press.
    page.get_by_role("switch", name="Garder mes dossiers").first.click()
    visit.wait("Rien n’est enregistré")
    visit.value("Version annoncée", "")
    reloaded()
    require(not asked, "question without data")

    visit.click("Mes dossiers")
    visit.click("Voiture B")
    visit.fill("Version annoncée", MODEL)
    visit.fill("Kilométrage annoncé", MILEAGE)
    visit.click("Voiture A")
    kept(lambda: page.evaluate("setTimeout(() => location.reload())"), "reload")
    # The question must not depend on the open screen.
    visit.click("Back")
    kept(lambda: page.evaluate("setTimeout(() => location.assign('about:blank'))"), "exit")
    kept(lambda: page.close(run_before_unload=True), "closing")
    visit.click("Mes dossiers")
    visit.click("Voiture B")
    visit.value("Version annoncée", MODEL)
    visit.value("Kilométrage annoncé", MILEAGE)

    asked.clear()
    visit.click("Effacer ce dossier")
    visit.click("Confirmer l’effacement")
    visit.value("Version annoncée", "")
    reloaded()
    require(not asked, "question after erasure")

    visit.click("Mes dossiers")
    visit.fill("Version annoncée", MODEL)
    leaving = True
    reloaded()
    require(asked == ["beforeunload"], "accepted reload")
    visit.click("Mes dossiers")
    visit.value("Version annoncée", "")
    visit.absent([MODEL, MILEAGE])
    context.close()
    require(not audit.errors, ", ".join(sorted(audit.errors)))


if __name__ == "__main__":
    verify(run)
    print("Verified · confirmation before reload, exit and closing · none without data or with saved files")
