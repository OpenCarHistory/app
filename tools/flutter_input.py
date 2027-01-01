"""Wait for Flutter to take over a field before a browser check types in it or reads it."""

# Flutter takes over a field a few milliseconds after DOM focus. It then writes its
# configuration, the value and the cursor in one go. Only this step touches autocorrect.
TAKEOVER = """
window.attached = null;
addEventListener('focusout', () => { attached = null }, true);
new MutationObserver(records => { attached = records.at(-1).target }).observe(
  document, {subtree: true, attributeFilter: ['autocorrect']});
"""


def taken_over(page, field):
    # Before this, the DOM field is empty whatever the app holds, and Flutter
    # overwrites any key pressed or selection made.
    page.wait_for_function("el => attached === el && el === document.activeElement",
                           arg=field.element_handle())


def focus(page, field):
    """Click on a field. The page or its context must have TAKEOVER as an init script."""
    field.click()
    taken_over(page, field)
