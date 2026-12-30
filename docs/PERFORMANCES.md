# Mobile loading before extending the catalogue

On the reference build `57a71cd` of 24 December 2026, the first search for "Mégane dCi" completes in a median of **9.14 s cold** and **2.61 s warm** on the profile below. The CanvasKit engine accounts for 64.9% of the compressed initial size, the catalogue for 8.4%. Reducing the catalogue alone will have a limited effect on the initial volume. Also measure the cost of decoding it before adding datasets.

## What is measured

Both durations start at the beginning of navigation. The first stops at the Flutter event `flutter-first-frame`, which may still show the loading state. The second includes the display of the catalogue, an automated click on the "Mégane dCi" suggestion and the appearance of the result counter in the accessibility tree, 20 results with March 2015 alone and 40 with both editions. It includes Playwright's waiting time. **This is not the isolated computation time of the filter.**

| Pair | First render, cold (ms) | Result, cold (ms) | First render, warm (ms) | Result, warm (ms) |
|---|---:|---:|---:|---:|
| 1 | 8,110 | 10,077 | 1,249 | 2,731 |
| 2 | 7,529 | 9,200 | 1,255 | 2,571 |
| 3 | 7,399 | 9,104 | 1,203 | 2,617 |
| 4 | 7,439 | 9,014 | 1,164 | 2,534 |
| 5 | 7,498 | 9,137 | 1,092 | 2,614 |
| **Median** | **7,498** | **9,137** | **1,203** | **2,614** |

Each pair starts with a blank Chromium context. The second navigation returns to the same address in that context after a blank page. The five cold measurements each count nine HTTP transfers of positive size and the five warm ones zero. The page and its data are rebuilt each time. A warm cache does not guarantee offline operation.

## Resources requested at start-up

Content bytes, without HTTP headers. One entry per requested path, gzip level 6 applied independently. The other engine variants, symbols and files in the build directory play no part in this navigation.

| Resource | Raw | Gzip |
|---|---:|---:|
| index.html | 695 | 433 |
| flutter_bootstrap.js | 14,055 | 5,544 |
| main.dart.js | 2,604,666 | 768,579 |
| canvaskit/chromium/canvaskit.js | 86,270 | 27,336 |
| canvaskit/chromium/canvaskit.wasm | 5,463,539 | 2,076,847 |
| assets/FontManifest.json | 158 | 115 |
| assets/fonts/MaterialIcons-Regular.otf | 1,552 | 966 |
| assets/fonts/fallback/Roboto-Regular.ttf | 171,676 | 90,416 |
| assets/assets/ademe.json | 2,754,744 | 271,737 |
| **Total** | **11,097,355** | **3,241,973** |

## With the March 2014 edition

Measured on 27 December 2026 for [#4](https://github.com/OpenCarHistory/app/issues/4), on the same machine and with the same settings, before and after adding the 55,044 rows of March 2014. Medians of five pairs with headless Chromium 159.0.8154.112, on four processors, so the times do not compare with the table above.

| Median | One edition | Two editions | Difference |
|---|---:|---:|---:|
| First render, cold (ms) | 7,401 | 7,377 | −0.3% |
| First result, cold (ms) | 8,293 | 8,283 | −0.1% |
| Results from both editions, cold (ms) | — | 9,789 | — |
| First render, warm (ms) | 589 | 600 | +1.9% |
| First result, warm (ms) | 1,293 | 1,566 | +21.1% |
| Initial size, gzip (bytes) | 3,368,120 | 3,930,468 | +16.7% |

- **Deferred loading** — March 2015 is shown first, then March 2014 is read. On a slow connection the first result does not wait for the second file. The screen says when an edition is still loading.
- **First result, warm** — just above the 20% threshold, by 273 ms. Both files are then local, so the first search covers 3.6 times as many rows. It was 1,828 ms (+41%) before text normalisation was rewritten as a single pass. Individual values, one edition: 1,293, 1,219, 1,322, 1,304 and 1,216 ms. Two editions: 1,494, 1,605, 1,441, 1,566 and 1,568 ms.
- **Size** — `ademe-2014-03.json` adds 6,894,471 bytes, 561,383 with gzip. The total is 1.0% above the threshold of 3,890,368 bytes set from the December 2026 reference. The version with one edition was already 3.9% above that reference. The offline copy grows from about 20 to 27 MB.

## With the recall notices

Measured on 29 December 2026 for [#21](https://github.com/OpenCarHistory/app/issues/21), before and after adding `assets/recalls.json`, one after the other on the same machine and with the same settings as the two editions above. Medians of five pairs.

| Median | Without the notices | With the notices | Difference |
|---|---:|---:|---:|
| First render, cold (ms) | 7,321 | 7,305 | −0.2% |
| First result, cold (ms) | 8,188 | 8,122 | −0.8% |
| Results from both editions, cold (ms) | 9,700 | 9,412 | −3.0% |
| First render, warm (ms) | 501 | 504 | +0.6% |
| First result, warm (ms) | 1,319 | 1,316 | −0.2% |
| Initial size, gzip (bytes) | 3,935,945 | 3,937,590 | +0.04% |

The notices, 418,796 bytes raw and about 70,400 with gzip, are requested only when "Vérifier les rappels" (check recalls) opens. Only the code that reads them adds to the initial size, which is 1.2% above the threshold of 3,890,368 bytes. It was already 1.2% above without them. The offline copy grows from 27.3 to 27.7 MB.

## Reproducing without telemetry

From the [prepared root](../README.md), use Chromium and the Playwright Python package installed in the test environment. The `CHROMIUM` variable can give the executable. The measurement needs no external service and no change to the Flutter dependencies.

```bash
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 tools/measure_mobile.py
```

[The script](../tools/measure_mobile.py) serves the production build on an ephemeral loopback port under `/app/`. It does not log requests. It stops when the measurement ends. Only the catalogue's public data is involved.

- Reference profile on Linux x86_64, limited to two processors and 8 GiB, Flutter 3.50.4, Python 3.12, Playwright 1.62.0, headless Chromium 156.0.8078.79.
- Mobile window of 360 × 800 CSS pixels, density 2, touch, French language, Flutter accessibility enabled, service workers disabled and a one-hour local HTTP cache.
- Slow connection simulated through Chromium, 4 Mbit/s in each direction, configured latency of 100 ms. No artificial processor slowdown. The server's initial compression and engine warm-up effects may influence the first pair.
- The local server emulates neither TLS, nor the GitHub Pages cache, nor the hardware of an iPhone or Android phone. Do not extrapolate these times to a physical device. If the catalogue or the counter text changes, check the new search and explicitly adapt the expected result before comparing.

## Proposed review thresholds

1. Above **+20% gzipped initial size** relative to this reference (from 3,890,368 bytes), ask for a justification in the PR and study deferred loading of editions.
2. If a median render or first-result time increases by more than **20%**, replay five pairs on the base and the branch on the same idle machine, with the same versions and settings. If the difference is confirmed, explain or fix the regression before approval. Keep the individual values. Do not derive a reliable percentile from five trials.
3. To assess a future filter optimisation, separately measure at least 30 searches after loading. The proposed target of 300 ms at the 95th percentile does not apply to the navigation timing above.
