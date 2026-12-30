# Comparing two documents in a file

In "Mes dossiers" (my files), choose the car, then "Comparer · VIN" (compare VIN) or "Comparer · Plaque" (compare plate). Copy the same type of identifier from two documents into the masked fields. For testing, use only the fictional strings in the [local test](../tools/check_identifiers.py).

- **Concordance** (match) means that the two entries are the same apart from case, ordinary spaces and simple hyphens. It proves neither the vehicle's identity nor the authenticity of the documents.
- **Écart** (difference) prompts the user to reread both documents. A transcription error is possible.
- **Comparaison impossible** (comparison not possible) flags an empty or badly formatted value. The formats covered are 17-character alphanumeric VINs without I, O or Q, and plates in the French format of two letters, three digits and two letters without I, O or U. Older formats and ambiguous characters are not corrected. The comparison checks neither allocation nor reserved series.

Each confirmation replaces the previous result of that type in the active file. Cancelling keeps it. The app keeps only the result, without either value. The result is [saved with the file](DOSSIERS_ENREGISTRES.md) on the device. Removing it or erasing the file deletes it. No registry is called. The keyboard, the system clipboard and browser extensions remain outside the app's control.

## Preparing the visit

In "Préparer ma visite" (prepare my visit), then "Questions", a difference prompts the user to reread both documents before asking for an explanation. If the comparison is not possible, check the format and legibility. A match or a comparison that was not made adds neither a question nor evidence to the file.

The summary and voluntary printout include only the type of comparison to review, the reason and the suggested next step. Neither value appears in the report. The draft for the seller remains generic. After a correction or removal, reopen the questions and the summary. A copy already saved does not change.

### Fictional test

1. In A, open "Comparer · Plaque" and use the fictional values `SS-000-SS` and `SS-000-XX`. Check that "Plaque · les deux saisies diffèrent" (plate, the two entries differ) appears among the discrepancies, then in the summary, without the values. B remains independent.
2. Start again with the second field empty. The comparison moves to "À demander" (to ask for). The first discrepancy disappears.
3. Use `SS-000-SS` and `ss 000 ss`. Check that the question disappears without adding a documented fact. Remove the result from the file.

## Checking privacy

After `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh`, run `python3 tools/check_identifiers.py` with Playwright for Python and Chromium available locally. The `CHROMIUM` variable can give the path to the browser.

The test uses the Web build at 360 px in a blank context. It intercepts resources on the test machine and refuses any additional request after loading. It watches for the fictional markers in the console, navigations and fields after confirmation, Web storage and downloads. It tests the removal of each result. To check the questions and the in-memory PDF offline, also run `python3 -B tools/check_dossier.py`. Keyboard behaviour on real phones remains to be tested.
