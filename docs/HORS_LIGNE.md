# Preparing a visit without a network

1. While online, open the app at its usual HTTPS address, or locally at `http://127.0.0.1:3030/app/`. A first launch without a network or a copy cannot display the app.
2. Choose "Hors ligne" (offline), then "Préparer hors ligne" (prepare offline). Allow about 28 MB of public resources on the device, excluding browser overhead. Leave the page open until the message "Prêt hors ligne" (ready offline). The dates shown are those of the ADEME catalogues. The date of the recall notices is in "Vérifier les rappels" (check recalls).
3. Before travelling, check availability and try reopening the same address without a network in the same browser. Do this before you start entering data. The system may evict the cache, particularly if storage is full or private browsing has ended. If the copy is incomplete, reconnect and choose "Réparer la copie" (repair the copy).
4. Search, records, comparison and the file tools work within the page. External sites need a connection. No input is sent when the network returns.
5. Finish reviewing before closing the tabs. **Reopening does not bring the files back.** To delete the app's copy, go to "Hors ligne", choose "Supprimer la copie publique" (delete the public copy) and confirm. Files in the current page and PDFs already saved are not deleted. The ordinary HTTP cache is managed separately by the browser.

## Updating

Preparation is voluntary. After that, the browser may look for a new version of the service worker during navigation. "Rechercher une mise à jour" (check for an update) also triggers this check. During preparation, allow temporary space for two editions. If it is interrupted, check availability and try again online. If an update is ready, close every tab and window of the app once you have finished entering data. The new version takes effect the next time it is opened. No forced reload.

## Web build contract

After the notices are checked and the font credits added, the last step of `bash tools/check.sh` uses [a closed list](../tools/offline.py) to calculate the SHA-256 checksums of the build's public files and generate `och-worker.js`. A Flutter build alone does not prepare the service worker. Any change to the resources after compilation requires regenerating the file and replaying the acceptance test. The scope follows the app's base tag, which is `/app/` for the current repository.

- The version combines the resource checksums and the worker's code. Only the interface files, catalogue, fonts, licence notices, shaders and the two necessary CanvasKit variants are eligible. No caching of arbitrary requests, parameterised URLs, input, reports or documents.
- [The worker](../tools/worker.js) downloads resources without credentials or a referrer. It rejects redirects, responses other than 200 and contents whose checksum differs. The checksum verifies that the delivery is consistent. The HTTPS origin remains responsible for its authenticity.
- The new cache stays separate until installation is complete. A download error rejects the candidate. The browser keeps the previous worker. After normal activation, older copies in this scope are removed. The availability check rereads the keys present, without downloading the contents.
- A purge affects only this worker and its caches, identified by origin and path. It changes neither other applications nor the site's permissions. On a shared device, also erase the files and local copies you no longer need.

## Reproducible test

From the prepared repository, with Chromium and Playwright for Python, run the following two commands.

```bash
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 -B tools/check_offline.py
```

The test starts a temporary server limited to the loopback interface and a blank Chromium profile. It uses a real service worker, a fictional marker and a neighbouring control cache. It covers a cold start without a network, voluntary preparation, reopening offline without a file, viewing a record, an inconsistent page, an HTTP outage during the update, recovery, deferred activation, an eviction, repair and purge. No new data edition is downloaded. The version change is simulated on the public page.


The test also goes back from version B to version A, opens a record without a network, then simulates [removing offline mode](LIVRAISON.md) with two tabs. A control cache from the same origin, under another path, must survive the transitions. This test changes no public site.
