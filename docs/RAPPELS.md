# Checking recalls before buying

From the home page, a search with no result, a record or the comparison, choose "Vérifier les rappels" (check recalls). The guide works offline. It shows the variants of the open record to help prepare the discussion with the seller. No recall notice is bundled and opening the guide triggers no external search.

Look up notices by hand if necessary. After confirmation, the browser opens the chosen public page in another tab, without a referrer, input or added identifier. The third-party site then receives the usual connection information and applies its own rules. Cancelling keeps you in the app.

For a specific vehicle, ask the manufacturer or an authorised repairer to check the applicable campaigns, the work still outstanding and the precautions to take before driving. Use the make's official contact details. If work is said to have been done, ask for dated evidence and its reference. The absence of a notice supports no conclusion.

## Decision of 25 December 2026

Provisional desk assessment for issues #20 to #22, following on from the [source inventory](https://github.com/OpenCarHistory/app/pull/34). Neither service could be viewed from the development environment. No campaign examined, no licence or coverage assumed. The viewing links are fixed and their availability remains to be checked online.

| Source considered | Checks to make before reuse | Current decision |
| --- | --- | --- |
| DGCCRF · [RappelConso V2](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits) | Confirm the rights applying to the data and texts, the editions available, the update frequency and the handling of corrected or withdrawn notices. Measure the presence of cars, manufacturer references, variants and manufacturing dates distinct from sale dates. | [Manual viewing in France](https://rappel.conso.gouv.fr/) only. Import suspended. |
| European Commission · [Safety Gate](https://ec.europa.eu/safety-gate/screen/home) | Check the conditions for the export and translations, the history, frequency, corrections and withdrawals. Record the country, alert reference, manufacturer reference, vehicle, production period and any French duplicates. | Manual viewing only. Coverage of the French market to be established for each notice. Import suspended. |

**Update of 27 December 2026.** RappelConso V2 is published under Licence Ouverte 2.0 and updated continuously. Its car notices give production dates as free text, no sale dates, and often VIN ranges. The [measurements](SOURCES.md#test-on-public-samples) show that a name match is mostly wrong. The decision above stays in force until #20.

## Conditions for future matching

1. First check the provenance and currency of the dataset. A withdrawn publication, an unknown update date or a missed update cycle requires referring the user to the up-to-date source. Never present an outdated dataset as the current state.
2. Compare manufacturer, model, generation, variant and market on documented fields. A namesake, a similar name or a shared CNIT is not enough. If in doubt, leave the situation undetermined and ask the make for confirmation.
3. Compare the documented manufacture with the notice's explicit production bounds. Marketing dates concern sale. Neither the ADEME edition nor the registration dates the manufacture. A missing or partial date that overlaps a bound is undecidable. Outside the period, rule out only that lead.
4. Even when everything matches, present a lead with its source, dataset date, period, matching elements, uncertainties, risk and official instruction. Only the make's network can confirm that it applies to the vehicle and what work remains. Distinguish this confirmation from evidence of work done.

## Conditions for resuming the import

After checking the rights, examine the first ten automotive notices in each dataset by sorted reference, or all of them if there are fewer. Record the earliest and latest dates, missing fields and uncertainties by source without collecting individual data. Compare manufacturer references and markets between sources. Keep both provenances when a duplicate is confirmed. A simple translation or a similar name justifies no automatic grouping.

Before activation, document the dataset's edition, licence, attribution, checksum and check date. Use fictional data to test corrections, withdrawals, translated duplicates, scope conflicts, destination domains, expiry and recovery of the last valid dataset after a failure. While these checks are missing, no recall download or update task may start.
