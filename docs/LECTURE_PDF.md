# Reading supporting documents on a phone

**Decision of 25 December 2026 · keep guided entry.** Test #23 shows that a local reader can recover simple text. It cannot reliably tie a result or an odometer reading to the right date and the right vehicle. A scanned page still yields no text. Import and preview (#24) remain disabled. No file enters the app. This decision concerns reading documents, independently of whether a summary can be created.

## Two approaches assessed

| Criterion | Guided transcription | Text extraction with PDF.js |
| --- | --- | --- |
| Scope | The buyer chooses and rereads the useful entries. Works with a legible paper document. | Reads the text layer only. No page rendering, OCR, interactive forms or execution of document actions. |
| Dependencies and licence | Existing Flutter interfaces, no new library. Project code licence unchanged. | [pdfjs-dist 6.5.438](https://www.npmjs.com/package/pdfjs-dist/v/6.5.438) from Mozilla, Apache-2.0 verified in the package. Keep the applicable licence and notices before any redistribution. No module shipped. |
| Additional size | No PDF module. | Minified module and worker alone, 1,746,199 raw bytes or 514,516 bytes gzipped. Excludes integration, font resources and any auxiliary files. |
| Network | Entry after loading with the network off. | Modules provided locally before the test. No request observed during offline processing. |
| Memory | Temporary fields and events, without a document buffer. Any reader used alongside has its own consumption. | Overhead of the worker, the file, its conversion and the reader's structures. Increase of up to 77.2 MiB observed from an empty page on the bench below. |
| Maintenance | Keep labels, units and rules consistent with the documents. | Follow [PDF.js](https://github.com/mozilla/pdf.js) updates, test module and worker together, reassess every format and the Web permissions. |
| Mobile | Manual journey replayed at 360 px in Chromium. | Simulated Chromium test at 360 px. The bench uses Web modules, a worker and Uint8Array.fromBase64. Compatibility with real Safari and Android unknown. |

## Entry without transferring the document

Journey from proposals [#39](https://github.com/OpenCarHistory/app/pull/39), [#40](https://github.com/OpenCarHistory/app/pull/40), [#41](https://github.com/OpenCarHistory/app/pull/41) and [#43](https://github.com/OpenCarHistory/app/pull/43). Check the installed version. Never copy a sharing link into the app.

1. Open "Mes dossiers" (my files), choose A or B and keep this page open. Reloading erases both files. If the document is missing, prepare a request to the seller. Leave unknown values empty.
2. In "Ajouter un contrôle" (add an inspection), choose "Déclaration" (statement) if the seller has only announced the inspection. After reading the report, choose "PV consulté" (report seen). Fictional example of 09/03/2026, favourable result, 143,800 km. Check the unit and leave the re-inspection unspecified if it is illegible. Reread, save and check the line. Use "Modifier" (edit) to correct an error.
3. View HistoVec outside the app, only after voluntary sharing. In "Relevés HistoVec" (HistoVec records), add a viewing. Distinguish the report date (11/03/2026) from the date seen (12/03/2026). For a change of registered keeper or an accident mentioned, create a separate record. Keep the number of owners unknown unless explicitly stated.
4. Tick the transcription check only after comparing it with the document. A correction requires a new confirmation. If in doubt, leave the record to be verified, cancel or delete it. Missing information does not prove the absence of an accident.
5. In "Préparer ma visite" (prepare my visit), review the sources, timeline and questions. Check that B stays intact after a test on A. Erase the chosen file and confirm. Originals viewed outside the app remain under their holder's control.

Tested on the local assembly of PRs #33 to #46, offline after loading. The inspection was saved, then the confirmed viewing, without any additional request or entry in Web storage or IndexedDB. On this journey, the total resident memory of the Chromium processes rose by 60.3 MiB in the form, 64.6 MiB after saving and 68.1 MiB after HistoVec, relative to the loaded home page. These points include the Flutter screens and the browser. They are not directly comparable with the isolated bench.

## Reproducing the isolated bench

Environment observed on Linux, Python 3.12.14, Chromium 156.0.8078.79, Playwright for Python 1.62.0, ReportLab 4.4.9, Pillow 13.0.0, psutil 7.2.2. Prepare the tools separately from the project. If necessary, install the JavaScript package once in a temporary folder with npm. The first two commands are not part of the offline test.

```bash
workshop="$(mktemp -d)"
npm install --prefix "$workshop" --ignore-scripts --omit=optional --no-audit --no-fund --no-save pdfjs-dist@6.5.438
python3 -B tools/pdf/bench.py "$workshop/node_modules/pdfjs-dist"
```

To replay offline, pass the path of the local package directly to the last command. The CHROMIUM variable selects the executable. The [Python bench](../tools/pdf/bench.py) generates every case in memory. It accepts no document path. The [test module](../tools/pdf/probe.mjs) looks only for a fictional marker. Browser responses are served from memory on an intercepted local origin. The network is cut before the bytes are passed. Unexpected requests fail the test. Each context is closed after a single case. No PDF, entered password or extracted text is logged.

| Synthetic case | Bytes | Result | Observed duration |
| --- | ---: | --- | ---: |
| Simple text | 1,368 | Marker read | 43 ms |
| Image only | 3,489 | No text | 43 ms |
| Protected | 1,832 | Rejected without asking for a password | 23 ms |
| Truncated | 16 | Invalid | 19 ms |
| Five pages | 3,216 | Marker read | 71 ms |
| Six pages | 3,678 | Rejected before extraction | 23 ms |
| Dense image | 1,944,996 | No text | 38 ms |
| Above the cap | 3,933,885 | Rejected before transfer to the browser | Not read |
| Simulated wait | 1,368 | Worker stopped | 3,009 ms |

One pass per case. Duration after the modules load, byte conversion included. The last row simulates an operation that does not respond. It checks the timer without claiming to measure a slow document. The peak is estimated by sampling the resident memory of the Chromium processes about every 20 ms. Shared pages may be counted several times and brief peaks missed. For the dense image, the variation after reader initialisation reaches 25.1 MiB, including the base64 test transport. These measurements do not predict consumption on a phone.

## Conditions for revisiting the decision

- Keep **2 MiB**, **5 pages** and **3 seconds** of processing as experimental caps. The dense case already has a measurable memory cost despite having no text. These limits reduce exposure without bounding the decompressed size or guaranteeing browser responsiveness.
- Replay on a physical iPhone and Android phone, with limited memory, cancellations, backgrounding and repeated failures. Check that processing can be interrupted and resources released. Measure start-up, memory and latency with the resources actually needed.
- Limit the first format to a documented fictional inspection report. Require per-page provenance, separation of dates and units, rejection of ambiguities and explicit confirmation before each addition. Exclude identity data and any free text.
- Verify the absence of actions, external resources, transmission, traces or document storage. For a rejected, unreadable or text-free file, let the user continue manually without creating a fact. Never download a share or use remote OCR.
