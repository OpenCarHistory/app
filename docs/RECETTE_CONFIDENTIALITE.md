# Privacy acceptance test for files

This check covers the production Web build served on the loopback interface, under `/app/`. It contacts neither the public site nor the organisations mentioned. All input is fictional. Use a test machine without extensions or synchronisation. Do not enable Playwright's traces, videos, screenshots or detailed logs.

## Running it

From the root of the prepared repository, use Python 3 with Playwright, Chromium and pypdf available locally. The `CHROMIUM` variable can point to the installed binary. The acceptance tools stay outside the build.

```bash
set -e
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 -B tools/test_dossier_audit.py
python3 -B tools/check_dossier.py
```

The first Python script tests the tooling itself with four simulated anomalies, including a different cache response at an unchanged path. The second starts a temporary server on 127.0.0.1 and a blank Chromium context. The commands return a non-zero code on failure. The browser acceptance test remains an explicit step in addition to the GitHub `verify` check.

**Decision before release.** If a check fails or is missing, suspend approval. Reproduce it locally using only the synthetic data, fix it, then replay on the candidate revision. If a leak is suspected, inform the maintainer privately. Publish no sensitive value, document, trace or reproduction procedure. None of these scripts deploys the site.

## Journey and expected observations

| Surface | Check |
|---|---|
| Input and correction | Missing model then cleared, listing edited, two separate files, comparison of two fictional documents in masked fields. Impossible inspection date rejected then corrected. |
| Navigation and removal | Internal return to file A, cancellation then confirmation of its deletion. B keeps its own version. Both erased, return to each file, closing with new input then reopening without a network. The fields and accessibility tree are checked. |
| Network | Only the expected GET requests for public resources are allowed during loading and preparation. No request carrying input, spontaneous window, WebSocket connection or download. Checked again when back online. |
| Address, history and logs | Inspection of the URL, title, navigation state, Chromium history entries, console and errors. Search for markers after decoding and normalisation. |
| Storage | No cookie, no IndexedDB database and no local or session storage at the checkpoints. Listening for additions and changes to Web storage, even if an item is later deleted. |
| Public copy | Voluntary preparation with a file filled in. Check of the scope, URLs, headers and checksums of every cache response before the network is cut, after erasure and after reconnection. |
| Voluntary outputs | Simulated clipboard, refusal then copy of only the draft on request. The HistoVec guide is intercepted and its fixed public address checked, without actually being opened. |
| Summary and PDF | HistoVec record confirmed offline. Cancellation then confirmation of printing. The expected dates and mileages remain present. Free-form markers, identifiers and B's mileage are excluded. Check of the title, author, annotations, attachments and removal of the temporary document. The PDF stays in memory. |

## Scope

The input fields ask for autofill and personalised keyboard learning to be disabled. A Web app does not control the behaviour of every system. Exported dates and readings may still be sensitive. The saved file and system clipboard may outlive the page.

The observations cover the steps and markers tested. They prove neither the physical erasure of memory nor the absence of every possible transformation of the values. The check when back online covers one second of observation, then a reread of the cache. The internal HTTP cache, the host's logs and browser synchronisation are not inspected.

Complete the test on a real device with a blank profile, fictional values, system back navigation and the virtual keyboard. Check print cancellation and local saving under a generic name, without a browser header or remote printer. Do not attach the file to the report.

## Reference result

On Linux x86-64 with Flutter 3.50.4, Python 3.12, Playwright 1.62, Chromium 156 and pypdf 6.21.4, the four simulated anomalies were detected. The eight surfaces in the table passed the local scenario at 390 × 844 px on the acceptance branch. No physical device tested. Replay this procedure on the integrated target before any release decision.
