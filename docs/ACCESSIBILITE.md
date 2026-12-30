# Mobile and accessibility acceptance

The app's interface is in French, so labels are quoted as they appear on screen.

In the catalogue, both search modes remain reachable in landscape. With less than 400 px of available height, or with 16 px text enlarged to 24 px or more, use the "Mode de recherche" (search mode) button to the left of the field. Changing mode clears the query and keeps the ticked records. Close the keyboard to show the comparison bar.

## Reproducible tests

Use only the catalogue examples and fictional values. Run `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh`. To replay the targeted tests, use `flutter --no-version-check test --no-pub test/accessibility_test.dart`.

- At widths of 320, 360 and 390 px, search for a version with a long label, tick it, rotate and switch to CNIT search. Check that "Voir la fiche" (view record) remains reachable. Return to portrait, enlarge the text to 200% and simulate 310 px taken up by the keyboard. Try "Effacer" (clear), close the keyboard, open the record and go back with Escape.
- Compare two versions and swap the columns. The accessible name of a value includes the field and its position. Check that the position follows the value after the swap. A comparison remains readable without colour thanks to the signs on the differences and the left and right labels.
- Inject an incomplete row. The message "Catalogue indisponible" (catalogue unavailable) must be announced as an update. Open "Mes dossiers" (my files), then use Tab and Enter to return to the message. The test checks the live region and navigation, without assessing speech output.

## Erasing a file at 200%

Before the fix, the erase confirmations overflowed at all three simulated widths. At 320 px, the vertical overflow reached 360 px. After rotation, "Annuler" (cancel) or "Confirmer l’effacement" (confirm erasure) could be out of reach. The title, message and buttons now scroll together. The same layout is used to delete an inspection, a HistoVec record or a service entry, and to confirm a grouping in the timeline.

Replay the three tests with `flutter --no-version-check test --no-pub test/accessibility_test.dart --plain-name "Confirmer"`. The tests use two distinct fictional versions, at widths of 320, 360 and 390 px with text at 200%.

1. Open "Effacer ce dossier" (erase this file) in B. Check that the confirmation does refer to B. Rotate to landscape and scroll to "Annuler". B must stay intact.
2. Start again and confirm. B is empty. Return to portrait and check that A has kept its input.
3. From A, choose "Effacer les deux dossiers" (erase both files). Close with Escape, then start again with a simulated keyboard height of 310 px. Tab must reach "Annuler" before the confirmation button. Enter must close the dialog and keep A.
4. Check that only the explicit choice "Confirmer l’effacement" empties both files. The records ticked in the catalogue remain available.

## Comparing two documents and confirming an action

Replay the tests with `flutter --no-version-check test --no-pub test/dialog_test.dart`. The app adapts scrolling to the height available after the keyboard opens and to the text size. In a tall window with normal text, the buttons remain reachable at the bottom of the dialog while reading a long address.

1. In "Mes dossiers", open "Comparer · VIN" (compare VIN) and use only the [fictional strings from the acceptance test](../tools/check_identifiers.py). At 200%, rotate to landscape, leave the keyboard open and scroll the dialog. Both fields must remain reachable and masked. Cancel, start again and compare. Only the comparison result stays in the file.
2. At the usual text size, enter a fictional licence plate. Check that opening the keyboard keeps the input masked and the focus on the same field. Cancel to close the dialog.
3. At 200%, shrink the window while reading the warnings in "Notice ADEME", "Enregistrer en PDF" (save as PDF) and "Supprimer la copie publique" (delete the public copy). Scroll to "Annuler". No site may open, no printing may start and the public copy must remain available. The tests then simulate each confirmation and check that only the chosen action runs, once.

Before the fix, at 640 × 320 px with a simulated 180 px keyboard, the first masked field stayed out of reach. At 320 × 260 px, the print and link confirmations overflowed by 52 and 12 px respectively. Deletion of the public copy is covered as a precaution. Widget tests validate neither system keyboards nor the browser's native dialogs.

## Reading the licence

Replay the tests with `flutter --no-version-check test --no-pub test/licences_test.dart`. They use synthetic notices, a width of 320 px and text at 200%.

1. On the home screen, clear the search and scroll to "Licence et code source" (licence and source code). The licence, the absence of warranty and the separate licence of the ADEME data must be readable without a network.
2. Using only Tab and Enter, open "Code source sur GitHub" (source code on GitHub). The warning must appear before anything opens. Escape closes it.
3. Open "Voir les mentions" (view the notices), choose a component, then scroll its text with Page Down. If the notices cannot be read within 30 seconds, a message is announced and "Réessayer" (try again) starts a new attempt.

## Registration certificate form

Replay the tests with `flutter --no-version-check test --no-pub test/certificate_page_test.dart`. They use the catalogue sample and fictional values. At 320 px with text at 200%, the six labels must be fully readable above their fields and announced as the name of each field. Using only Tab and Enter, go from D.2.1 to "Chercher les versions" (search for versions) and open the results. The summary is announced, and each record reads its agreements and differences in words, without relying on colour.

## Contrast

sRGB relative luminance ratios calculated on the catalogue's opaque colours, rounded to two decimals. The reference threshold for normal text is 4.5 to 1.

| Foreground | Background | Ratio |
|---|---|---|
| Ink #112F35 | White #FFFFFF | 14.17 |
| Ink #112F35 | Mint #B4F1D5 | 11.12 |
| Green #006857 | White #FFFFFF | 6.74 |
| Green #006857 | Paper #F3F5F2 | 6.14 |

This record covers the colours listed. System themes, disabled states and focus outlines need a separate check.

## Correcting an entry on a small screen

In "Mes dossiers", choose A and use only the fictional examples below. Enlarge the text to 200% if the system allows it. Each time saving is refused, check that the form shows the field to correct and its message. After correction, check the saved value.

1. Choose "Ajouter un contrôle" (add an inspection), then "PV consulté" (report seen). Select "Défavorable · critique" (unfavourable, critical). Enter 31/02/2024 and save. Check the requested format and correct it to 29/02/2024. The result must remain readable and unchanged.
2. In the HistoVec records, add a "Situation administrative" (administrative status) and select "Aucun gage ni opposition signalé" (no lien or transfer block reported). Date the observation 05/04/2024 and the date seen 03/04/2024. Save, read the error, correct the date seen to 08/04/2024, then confirm the transcription and save.
3. In "Préparer ma visite" (prepare my visit), add a service entry. Choose "Carnet d’entretien" (service book), leave "unité inconnue" (unknown unit) and check that both labels are readable. Enter 03/2024 for the event and 01/01/2024 for the date seen. Save, then rotate to landscape. Correct the date seen to 03/04/2024 and save. The month of the event must stay unchanged.
4. Return to the file and check that B is still empty.

The nine tests in `flutter --no-version-check test --no-pub test/record_accessibility_test.dart` simulate 320, 360 and 390 px with text at 200%. They check the height the values need, untruncated messages and their position after validation. For service entries, they also simulate rotation with a 150 px keyboard. Measurements of the test font do not predict character height on a real device.

## To check on a phone

Widget tests simulate the window, the keyboard and the text size. They do not reproduce a physical phone. Reading the Web accessibility tree does not validate what a screen reader announces.

1. On an iPhone with VoiceOver, then on Android with TalkBack, reach the search by swiping, change mode, enter a fictional query with no result and clear it.
2. Search for "Mégane dCi", select two versions, open the comparison and swap. Listen for the field, value and position of each column, then for the return of focus on closing.
3. Open "Mes dossiers", enter a fictional version, correct an invalid mileage and review the summary at 200%. Check the scope of messages, focus visibility and access to actions in portrait and landscape, with the keyboard open then closed.
4. Record the device, OS, browser, screen reader, step and discrepancy. Attach no document, identifier or screenshot of personal input.

## Local results

On Linux x86-64, Flutter 3.50.4 and headless Chromium 156, the catalogue and erasure widget tests pass. With simulated touch interactions and the accessibility tree enabled, the model → CNIT → model switches were replayed at 640 × 320, 720 × 360 and 844 × 390 after rotation. Before the fix, these three views lost the selector. The empty home screen, the loading error, a record with missing fields and two compared versions were also checked at 320 px.

Speech output and the virtual keyboard on a physical phone remain to be tested. Returning with Tab and Enter is covered on the file → error path. The full focus order on a phone remains to be walked through.
