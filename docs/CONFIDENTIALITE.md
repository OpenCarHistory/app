# Privacy of the buyer journey

Search runs inside the page. To try the app, use a commercial name or a public type code. Do not enter a licence plate, VIN, sharing link, name or contact details. The host receives the usual loading requests, including the IP address, the requested path and information about the browser. The project does not control how long those logs are kept.

## Flows and lifetime

| Category | Input and processing | Destination and end of life |
|---|---|---|
| Current public resources | The browser loads HTML, the Flutter engine, fonts, code and the catalogue from the host. Search and comparison are local. | Public files in the repository and the build. The browser's HTTP cache may survive closing. No input may enter a resource URL or a cache key. |
| Registration certificate fields | Six technical fields (D.1, D.2, D.2.1, D.3, P.2, P.3), typed voluntarily and compared locally. No field for the holder, address, VIN or certificate number. | Memory of the open form only. "Effacer les cases" (clear the fields) or closing the form discards them. The results do not repeat them. |
| Current search and selection | Text in the field and its normalised form, results, references to ticked records in memory. | "Effacer" (clear) empties the search and its results. "Vider" (empty) removes the selections and keeps the search. A full reload resets both of these application states. |
| Car files | Voluntary input, provenance and date, observations separated by file. State on the page whether they are saved. | Page memory and the browser's local storage on this device, unless the user turns saving off ([details](DOSSIERS_ENREGISTRES.md)). Never sent. The VIN, plates and draft to the seller stay out of storage. When erasure is confirmed, remove the data, texts, selections, derived states, saved data and temporary resources of the target file only. Cancelling preserves everything. "Tout effacer" (erase everything) must cover every file. |
| Original documents, if import becomes available | File chosen explicitly. Check type, size and duration before local processing. Forbid active content and remote loading. A HistoVec sharing link stays outside the app. | Original stays with the user. Release references, stop processing and revoke temporary URLs after reading, rejection, error, cancellation and erasure. Keep only the confirmed facts. |
| Copied message, exported report or copy of the files | Show the content before the action. By default, exclude identifiers, free-form notes, documents and sensitive metadata. Use a generic file name. | Voluntary copy or download only. The clipboard, saved files and any synchronisation by the system remain under the user's control after erasure. Nothing is sent automatically. |

The page's memory may be restored when navigating back. Released objects may persist until garbage collection. The app guarantees neither physical erasure of memory nor removal of traces left by the keyboard, browser or extensions. On a shared device, turn saving off or erase the files, close the private session and delete local copies after use.

**Reload and exit.** Saved files come back, so nothing is asked. If saving is off or impossible while at least one file holds an entry or a choice, the app asks the browser to show its own confirmation before a reload, a close or an exit. The app checks this at that moment. The browser receives no input and writes the question itself. Without data, or after erasure, nothing is asked. A form that has not been saved yet and the draft message to the seller do not count. This is a warning, not a backup:

- **iPhone and iPad.** Safari does not support this confirmation ([WebKit bug 219102](https://webkit.org/b/219102), still marked as unsupported in MDN's browser compatibility data 8.1.14 of December 2026). Without saving, reloading or leaving erases the files without a question.
- **Android.** Chrome, Firefox and Samsung Internet support it. Closing the browser from the list of recent apps, or the system stopping it to free memory, may skip it.
- **Everywhere.** The browser asks only after a tap or a key press in the page. It may offer to stop asking. A crash or a power cut gives no warning.

Only desktop Chromium has been tested. The behaviour on a real iPhone and a real Android phone remains to be checked.

**Offline.** After loading, search needs no remote access. Never queue input to be sent when the network returns. Offline restart remains to be tested when the application cache is added. Allow only identified public resources in it. An update or outage must not export the file.

**External services.** Open only a verified official destination, after an explicit action, with no personal parameter, referrer or access to the originating window. Announce the change of site. Do not import the report from a personal URL. Missing information does not prove the absence of an accident.

## Automated search test

Requires the [setup](../README.md), Chromium and Playwright for Python (tested with Chromium 159 and Playwright 1.62). Use an isolated development environment. The `CHROMIUM` variable can point to the system browser. No package is added to the app.

```bash
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 tools/check_privacy.py
```

[The script](../tools/check_privacy.py) reads the local build and intercepts the test context's resources. It refuses unexpected requests, uses a fictional marker and checks navigations, history, the console and storage. It replays the input and its erasure with the network simulated as unavailable, then checks the reset after a reload. Service workers are blocked to isolate this test. It validates neither the host's logs, nor a start without a network, nor future features. The additional test below remains necessary, particularly on a phone.

`python3 -B tools/check_certificate.py` does the same for the [registration certificate form](RECHERCHE.md#searching-with-the-certificate-fields), online then without a network: fictional markers in the fields, no request, storage or console output, no typed value on the results, and empty fields when the form is opened again.

[Another script](../tools/check_exit.py) uses a real local server and fictional values. It checks that Chromium asks before a reload, an exit and a close when a file holds data, that refusing keeps the input, and that nothing is asked with saved, empty or erased files. Storage and requests stay under watch.

A further script checks the [saved files and copies](DOSSIERS_ENREGISTRES.md#check).

```bash
python3 -B tools/check_exit.py
python3 -B tools/check_saving.py
```

## Reproducible review checklist

Use a blank temporary profile, without extensions or synchronisation, on the PR's build. Turn off the collection of screenshots, videos, traces and exported network logs. Prepare a distinct synthetic marker for each field and file, for example `ochtestlocalqx` and `ochtestlocalqy`. Never reproduce a problem with a personal document.

1. **Baseline.** Open the browser tools and record only the origins and categories of resources loaded when empty. Turn on preservation of navigation events in the inspector, without exporting traces. Note the revision, browser, features present and scenario.
2. **Journey.** Enter, edit, compare, close and reopen the views. Try an empty result, an error and a cancellation. Cut the network after loading, repeat, restore the connection and wait for deferred tasks. Go back and forward, then reload. For files, erase A, check B, then erase everything and reopen each view. Repeat with saving turned off, then with a saved copy opened again.
3. **URL and history.** Examine the address, fragment, parameters, titles, navigation state and history before and after each transition. No raw, encoded or derived marker, including when navigating back. Check that no erased state reappears.
4. **Network and console.** Check requests, bodies, headers, referrer, redirects, beacons, persistent connections and errors. No transmission related to the values entered, even to the same origin. No marker in the console or error reports. An external link opens only after voluntary confirmation, with a fixed destination.
5. **Storage.** Compare cookies, localStorage, sessionStorage, IndexedDB, Cache Storage and workers before and after each step. Also check the keys and responses of the offline cache. Only the saved files may appear, under the single key `och-files:` and the app's path, and nothing after both are erased. No VIN, plate, search or draft anywhere. Repeat the offline test with the real worker as soon as it is enabled.
6. **Outputs.** Test clipboard refusal, voluntary copying and removal of identifiers. For a report, also examine the name, extractable text, metadata, attachments and links. Check that temporary resources are released even after an error.
7. **Git and CI.** Reread the diff, test data, job configuration, logs and the list of files in the build and artifacts. No original document, private screenshot, raw trace or session value. Only the synthetic examples explicitly provided for are allowed in tests. Attach only a report by surface with "passed", "failed" or "not tested" and the reason.

## If a leak is suspected

Block the release concerned, stop reproducing the problem and close the test profile. Post nothing in a public issue, discussion or PR. Attach no file, sharing link, token, screenshot or raw log.

Use [GitHub private reporting](https://github.com/OpenCarHistory/app/security/advisories/new) only if GitHub offers it for this repository. When checked on 24 December 2026, this feature was disabled. Otherwise, send a summary to the maintainer through a private channel that is already established and verified, for example the project's private conversation for its owner. If no private channel is available, wait for a confirmed private contact. Never make the details public to get a reply.

State only the revision, browser, data category, action, surface affected and a minimal fictional reproduction. The maintainer coordinates the removal of exposed artifacts and any necessary follow-up. Replay the regression test and record a redacted result before resuming.
