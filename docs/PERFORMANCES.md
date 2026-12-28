# Mobile loading before extending the catalogue

On the reference build `57a71cd` of 24 December 2026, the first search for "Mégane dCi" completes in a median of **9.14 s cold** and **2.61 s warm** on the profile below. The CanvasKit engine accounts for 64.9% of the compressed initial size, the catalogue for 8.4%. Reducing the catalogue alone will have a limited effect on the initial volume. Also measure the cost of decoding it before adding datasets.

## What is measured

Both durations start at the beginning of navigation. The first stops at the Flutter event `flutter-first-frame`, which may still show the loading state. The second includes the display of the catalogue, an automated click on the "Mégane dCi" suggestion and the appearance of the 20-result counter in the accessibility tree. It includes Playwright's waiting time. **This is not the isolated computation time of the filter.**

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

The recall notices (`assets/recalls.json`, 418,796 bytes raw, about 70,400 with gzip) are not in this table. They are requested only when "Vérifier les rappels" (check recalls) opens, and by the offline copy.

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
