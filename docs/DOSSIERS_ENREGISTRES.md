# Saved car files

The app keeps both car files on the user's device and brings them back when it opens again, including without a network. Nothing is sent and there is no account. The maintainer chose automatic saving on 29 December 2026 ([#111](https://github.com/OpenCarHistory/app/issues/111)).

## For the user

- **Automatic.** Each change to a file is saved in the browser. A form counts once its "Enregistrer" button has been pressed.
- **Switch.** "Garder mes dossiers sur cet appareil" (keep my files on this device), at the top of "Mes dossiers", turns saving off. The saved files are deleted at once and only this choice is kept. The files on screen stay until the page is reloaded.
- **Erase.** "Effacer ce dossier" and "Effacer les deux dossiers" also erase the saved data.
- **Copy.** "Enregistrer une copie" writes both files to `OpenCarHistory.json`. "Ouvrir une copie" replaces both files with such a copy, after a confirmation if they hold data. The copy is not encrypted and stays on the device after erasure.
- **Shared device.** Anyone who uses the same browser profile can open the saved files. Turn saving off or erase the files.

## What is saved

| Saved | Never saved |
|---|---|
| Statement of the listing or seller, as typed | VIN and plates typed in the comparison. Only the result is saved |
| Inspections, HistoVec records and services | Catalogue search, filters and ticked records |
| Reference of the associated catalogue record: edition, row and CNIT | Draft message to the seller |
| "CT favorable" criterion | Forms not validated yet, grouping of identical entries |

"Version annoncée" is free text. A VIN or name typed there would be saved, so the page asks the user not to.

## Limits

- **Safari.** WebKit deletes a site's stored data after seven days of Safari use without an interaction with the site. It does not expect this for an app opened from the home screen, which has its own count of days ([WebKit, March 2020](https://webkit.org/blog/10218/full-third-party-cookie-blocking-and-more/)). This is why the page offers a copy.
- **Any browser.** Clearing site data, private browsing or a lack of space can remove the files. Uninstalling the app may do so too.
- **Two places on iPhone.** Safari and the app added to the home screen may have separate storage. Use a copy to move the files.
- **Copy from the iPhone home screen.** Downloads from there have been unreliable ([WebKit bug 209407](https://webkit.org/b/209407)), so the app opens the system sheet instead. Choose "Enregistrer dans Fichiers" (save to Files). The sheet also offers to send the file to someone, which is the user's decision.
- **Same domain.** The browser shares storage between all sites published under the same domain, such as other GitHub Pages projects of the same account. Their pages could technically read the files. Publish only trusted projects there.

Not tested on a real iPhone or Android phone. The iPhone sheet is only simulated.

## When saving stops

The page says so, and the browser asks for confirmation before leaving where it supports this.

| Situation | Behaviour |
|---|---|
| Storage blocked or full | Files stay in memory. Each change tries again. |
| Files changed in another tab | Nothing is overwritten. The user takes the saved files or keeps the ones on screen. |
| Saved text damaged, or from a newer version | It stays intact until the user replaces or erases it. |

## Format

[saved_format.dart](../lib/saved_format.dart) writes the same JSON text for the browser and the copy. The browser holds it in `localStorage` under `och-files:` followed by the path of the app. Values are neutral names and ISO dates, not the labels on screen, so the text does not depend on the interface language. The exception is `date` in a file, the statement date kept as typed, day first.

- Empty values are left out, so an older text stays readable when a field is added.
- An unknown field or value is refused. An older version, such as an outdated offline copy, then reports the text as unreadable instead of losing part of it.
- Renaming an enum value or changing the meaning of a field breaks saved files. Keep the old name readable, or raise `version` and convert.
- The catalogue record is found again by edition, row and CNIT. If the edition is missing, the reference is kept and the page says that the record is not available.
- A copy larger than 1 MiB is refused.

A new field needs three changes: `hasData` in [purchase_file.dart](../lib/purchase_file.dart), both directions in `saved_format.dart`, and `test/saving_test.dart`.

## Check

After `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh`, run:

```bash
python3 -B tools/check_saving.py
```

The GitHub `verify` check also runs it. It uses fictional values in Chromium: reload, switch, copy, refused files, second tab, blocked storage and the simulated iPhone sheet. It also checks that no VIN or plate is written and that no request carries file data.
