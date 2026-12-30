# Replaying a purchase before release

This acceptance test exercises the production build under `/app/` with a blank Chromium profile. It uses no individual vehicle. The temporary server listens only on 127.0.0.1. No personal file, screenshot, video or raw log may be attached to the results.

## Local procedure

Use the prerequisites of the [privacy acceptance test](RECETTE_CONFIDENTIALITE.md). From the prepared repository, run the following checks.

```bash
set -e
CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh
python3 -B tools/test_dossier_audit.py
python3 -B tools/check_dossier.py
python3 -B tools/check_visit.py
```

The last script plays the same scenario twice. The first pass uses the online server. After preparing the public copy, the script closes the page, makes the server unavailable, cuts the network in Chromium and opens a new page. The second pass must first find the saved files, then erases them and starts from empty ones. Both journeys check requests, storage and the contents of the public cache. The script stops as soon as a step fails. The GitHub `verify` check runs both scripts on every PR, with the [other browser checks](LIVRAISON.md#browser-checks-in-verify).

## Expected results in both modes

| Case | Steps | Observable result |
|---|---|---|
| R02 · Missing model | Search for the script's fictional model. Open A without a record and fill in the advertised version. | The coverage limit is visible. Manual entry remains possible and survives returning to the catalogue. |
| R01 · Shared code | In CNIT mode, search for the public type `M10LEXVP000Y688`, then compare the two rows. | Two LEXUS RC F rows, ADEME edition of March 2015. Check the distinct entries `UXC1(EU,M)` and `UXC1(EU.M)`. This punctuation does not prove a mechanical difference. |
| R03 · Roadworthiness inspection | With no inspection, open the questions. Enable the favourable criterion and add a simple statement without a result. | The latest report must be requested. The criterion stays pending until a favourable report is documented. |
| R04 and R06 · Missing documents | Add two favourable reports, in km, at 147,200 on 11/03/2024 then 143,800 on 09/03/2026. Correct the second to 148,300. | The odometer view shows both sources. The decrease of 3,400 km becomes an increase of 1,100 km. The question about the decrease disappears. The HistoVec request remains. |
| R05 · Same day | Add a confirmed invoice at 148,500 km on 09/03/2026. Correct it to 148,300 and confirm again. | The two different values are visible with no imposed order and the calculation is suspended. After the correction, the calculation resumes without counting the same reading twice. |
| R07 · Two files | Add the fictional HistoVec viewing, confirm the transcription, associate a record and review A's summary. Go back to B. | The version remains to be confirmed and the incomplete history cannot rule out an accident. B keeps its own version, with none of A's inspections or HistoVec entries. Erasure is tested separately by `check_dossier.py`. |

## Additional checks

- **R08** · Automatic document import unavailable. Continue with manual entry.
- **R09 and R12** · Replay `python3 -B tools/check_offline.py` for an interruption during the update, recovery and purge. Manually check the warnings about external destinations.
- **R10** · Follow the [mobile acceptance test](ACCESSIBILITE.md). Repeat the actions with a keyboard and a screen reader on a physical iPhone and Android phone. The simulated window in the purchase scenario measures 390 × 844 px.
- **R11** · Complete the summary check with `python3 -B tools/check_print.py` and the local print dialog on a device. Cancel and check the return to the file.

Record the revision, environment, cases run, discrepancies and references of the fixes. Do not authorise a release if the acceptance test fails. Replay after integration on the target chosen by the maintainer.
