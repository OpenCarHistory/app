# OpenCarHistory · Private test of the buyer journey

Use only the fictional values in this guide and the public types in the catalogue. Do not enter any vehicle identifier, sharing link or personal document. No account is needed and nothing is sent to the seller. Files are saved in the browser and come back after a reload. Erase them at the end of the test.

The app's interface is in French. This guide quotes its labels as they appear on screen, with an English gloss.

## Open the app

1. Unpack the archive into a new empty folder. It must contain this guide and the `app` subfolder. Do not start the server from your downloads folder.
2. In this new folder, open a terminal and, with Python 3, run `python3 -m http.server 3040 --bind 127.0.0.1`. The temporary server is limited to this computer.
3. In a private Chrome or Chromium window, open [the local app](http://127.0.0.1:3040/app/). Keep the trailing slash. Opening the HTML file directly does not let you prepare the offline copy.

## Compare two variants

- Search for `modeleabsentfictif`. Check that the app explains the catalogue's limit and lets you open "Mes dossiers" (my files). In B, write "Fictive beta" as the advertised version. Go back to A, then to the catalogue.
- Clear the search. In CNIT mode, enter the public type code `M10LEXVP000Y688`. Tick both LEXUS RC F rows and compare them. The entries `UXC1(EU,M)` and `UXC1(EU.M)` must remain distinct. The punctuation does not prove any mechanical difference.

## Prepare the visit for A

1. In "Mes dossiers", enable the favourable inspection criterion. Add a statement without a result. In "Préparer ma visite" (prepare my visit), then "Questions", check that the latest inspection report and the HistoVec report are still to be requested.
2. Add two fictional "PV consulté" (report seen) inspections with the result "Favorable" and the unit km. Enter 147200 on 11/03/2024, then 143800 on 09/03/2026. The criterion is met. In "Compteur" (odometer), check the 3,400 km decrease and its two sources.
3. Correct the second reading to 148300. The odometer view now shows +1,100 km. The question about the decrease disappears and the HistoVec request stays visible.
4. In the timeline, add a service entry confirmed by invoice on 09/03/2026 at 148500 km. Check that the two readings for that day need clarifying. Correct the service entry to 148300 km and confirm again. The calculation resumes.
5. Go back to the file, then open "Relire la synthèse" (review the summary). Check the caveats about the version and the history. If you open the print dialog, cancel without saving. Check that B still holds "Fictive beta" and none of A's inspections.

## Check offline reopening and finish

From the catalogue, open "Hors ligne" (offline), then "Préparer hors ligne" (prepare offline). Wait for "Prêt hors ligne" (ready offline). Keep a private window open on an empty tab and close the app's tabs. Stop the server with Ctrl+C. Reopen the same address in the private session. The catalogue must work and both files must be empty.

Close the private session and stop the server if it is still running. A PDF you deliberately saved stays on the device. The local test validates neither the behaviour of the system keyboard nor screen readers on a phone.

## Sources and limits

ADEME France catalogues, March 2015 and March 2014 editions, eleven fields extracted and leading and trailing spaces removed. Rounding noise removed from the decimals of March 2014. [Dataset page](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) and [Licence Ouverte 1.0](https://www.etalab.gouv.fr/wp-content/uploads/2014/05/Licence_Ouverte.pdf) (French open licence), confirmed on the dataset page on 27 December 2026. This dataset provides no individual history. Transcriptions are manual. No conclusion about mechanical condition or the legal validity of the inspection.

Third-party component notices are in `app/assets/NOTICES`. The code licence is still to be decided separately. This copy is intended for private acceptance testing.
