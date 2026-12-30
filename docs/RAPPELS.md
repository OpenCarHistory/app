# Checking recalls before buying

From the home page, a search with no result, a record or the comparison, choose "Vérifier les rappels" (check recalls). The guide works offline. It shows the variants of the open record to help prepare the discussion with the seller. The app contains a dated copy of the RappelConso car notices. The guide shows how many there are, the day they were copied and a warning once that copy is more than 30 days old. It does not compare them with the car yet, and opening the guide triggers no external search.

Look up notices by hand if necessary. After confirmation, the browser opens the chosen public page in another tab, without a referrer, input or added identifier. The third-party site then receives the usual connection information and applies its own rules. Cancelling keeps you in the app.

For a specific vehicle, ask the manufacturer or an authorised repairer to check the applicable campaigns, the work still outstanding and the precautions to take before driving. Use the make's official contact details. If work is said to have been done, ask for dated evidence and its reference. The absence of a notice supports no conclusion.

## Decision of 27 December 2026

Issue [#20](https://github.com/OpenCarHistory/app/issues/20). It replaces the provisional decision of 25 December. The two sources are not independent: RappelConso's car notices are the Safety Gate alerts that concern France, under the same alert number.

| Source | Verdict | Reason |
|---|---|---|
| DGCCRF · [RappelConso V2](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits) | **Imported** in #21, under the [conditions below](#conditions-for-the-import) | Clear licence, updated continuously, follows corrections, and 95% of car notices give an EU type-approval number |
| European Commission · [Safety Gate](https://ec.europa.eu/safety-gate/screen/home) | **Only link** | Importing it too would mostly add alerts with no known link to France, and its weekly files keep the uncorrected text |
| French commercial version, from the ADEME catalogue | **No automatic match** | The catalogue has neither a type-approval number nor a manufacturing date |

Until #22 is done, the app compares no notice with a car and only links to both sites. Even after it, a match is a lead: only the make's network can confirm that a campaign applies to a car.

## What each source offers

| | RappelConso V2 | Safety Gate |
|---|---|---|
| Reuse | [Licence Ouverte 2.0](https://www.etalab.gouv.fr/wp-content/uploads/2017/04/ETALAB-Licence-Ouverte-v2.0.pdf), with credit to the DGCCRF and the date | Allowed if the meaning is not distorted and the source is credited, according to the [portal's disclaimer](https://webgate.ec.europa.eu/safety/consumers/consumers_safety_gate/menu/documents/New_disclaimer_EN.pdf), read through search results only |
| Access | Free export, no key | Free [list of weekly XML reports](https://ec.europa.eu/safety-gate-alerts/api/download/weeklyReport/list/xml/en), no key |
| Frequency | Declared continuous. The export had changed on the day it was read | A report every Friday, according to the list |
| History | Declared from April 2021. Car notices dated from January 2018, but few before 2020 | Reports from 2005 |
| Language | French, with some fields left in English | English prevails. The 24 other languages are machine translations, according to the disclaimer |
| Vehicle fields | Make, model and type (one free text), type-approval numbers (free text), production period (free text) | Make, model, type-approval numbers, production period, notifying country and measures, in separate fields |
| Missing for cars | Sale dates, sales area, instructions to the owner, end of the recall: columns exist but are always empty | Sale dates |
| Corrections | Text updated without a trace: the version number is 0 on every car notice | A note on the alert's page. The weekly file is not updated |
| Withdrawals | No field | The page of a withdrawn alert is replaced by a message. The Commission may also publish a corrigendum, according to its [2019 guidelines](https://eur-lex.europa.eu/eli/dec/2019/417/oj/eng), read through search results only |

**Manufacturing or sale.** The period written in both sources is the production period. Neither gives sale dates for cars. The publication date is neither: half of the notices are dated at least 56 days later in RappelConso than in Safety Gate, up to 6 years for older alerts, and 104 are dated earlier.

## Measurements

Made on 27 December 2026 on all 1,870 RappelConso car and motorcycle notices and the 3,890 vehicle alerts in the Safety Gate weekly reports from 2018 to 2026.

| Question | Result |
|---|---|
| Is a RappelConso notice a Safety Gate alert? | Yes for 1,869 of 1,870, by alert number. The last one, `SR/00652/26`, is in no weekly report. The reason is unknown |
| Which alerts reach RappelConso? | In a random sample of 40, all were notified by France (11) or list France among the countries where the product was also found (29). In 40 alerts from 2021 on that are missing from it, 37 were neither and 3 were notified by France |
| Is RappelConso complete for France? | No. 48 of the 692 alerts notified by France are missing |
| Do both say the same thing? | The make differs for 1 shared alert, the type-approval numbers for 1 and the full production dates for 32. For 31 of these 32, RappelConso has the dates shown today on the alert's page, and the weekly file has older ones |
| Can the type be matched? | 1,776 RappelConso notices give at least one type-approval number |
| Can the period be matched? | 1,440 give at least two full dates, 199 a single one, 197 only a month or a year, 34 nothing |
| Can both be matched? | 1,398 notices, or 75% |
| How precise is a type-approval number? | It covers a family, not a version: 694 of the 1,270 numbers appear in several notices, up to 85 |
| Are there individual identifiers? | 156 RappelConso notices and 185 Safety Gate alerts contain a string with the shape of a VIN |

These counts describe the published notices. They do not measure how many cars are recalled, or how many recalls are published.

**First ten notices by sorted reference.** The ten RappelConso notices are all in Safety Gate, all have a type-approval number and a production period, and one carries a correction note. The ten oldest-numbered Safety Gate alerts, from 2005 to 2011, have no type-approval number, no production period and no link to France. They cannot be matched to a car.

To reproduce, download the [RappelConso car notices](https://data.economie.gouv.fr/api/explore/v2.1/catalog/datasets/rappelconso-v2-gtin-espaces/exports/json?where=sous_categorie_produit%3D%22automobiles%2C%20motos%2C%20scooters%22) and the weekly reports listed above into a folder outside the repository, because of the VIN ranges. Keep each report's full address, including the `search` part, or the site answers with an error. The totals change every day.

```bash
python3 -B tools/compare_recalls.py --rappelconso recalls.json --safety-gate weekly-reports/
```

The tool downloads nothing and prints only totals. The two random samples and the 32 differences were checked by hand on the alert pages and are not part of it.

## Conditions for future matching

1. First check the provenance and currency of the dataset. A withdrawn publication, an unknown update date or a missed update cycle requires referring the user to the up-to-date source. Never present an outdated dataset as the current state.
2. Compare the EU type-approval number without its extension (the last group of digits), then manufacturer, model, generation, variant and market on documented fields. The number must come from the car's documents, since the catalogue does not have it. It should be field K of the French registration certificate, to be confirmed in the official text before #22. A namesake, a similar name or a shared CNIT is not enough, and a shared type-approval number only points to a family. If in doubt, leave the situation undetermined and ask the make for confirmation.
3. Compare the documented manufacture with the notice's explicit production bounds. Marketing dates concern sale. Neither the ADEME edition nor the registration dates the manufacture. A missing or partial date that overlaps a bound is undecidable. Outside the period, rule out only that lead.
4. Even when everything matches, present a lead with its source, dataset date, period, matching elements, uncertainties, risk and official instruction. Only the make's network can confirm that it applies to the vehicle and what work remains. Distinguish this confirmation from evidence of work done.

### Undecidable cases

Leave the result undetermined and refer the user to the make when:

- the notice or the car has no EU type-approval number;
- the notice has no full production dates, or the car's manufacturing date is unknown. The first registration date does not replace it;
- the notice lists several periods without saying which model each one covers;
- the edition in the app is outdated, or no notice matches. 48 alerts notified by France are missing from RappelConso, so an empty result proves nothing.

## Conditions for the import

For #21, from RappelConso only:

1. **Keep a closed list of fields** · Alert number, publication date, make, model, risk, type-approval numbers, production period and the notice's address. Extract the type-approval numbers and dates instead of copying the free text, then refuse the whole file if any string with the shape of a VIN remains.
2. **Give no instruction in the notice's name** · The field is empty for cars. Send the user to the notice and to the make.
3. **Freeze each edition** · Record the download date, checksum, licence and credit. Check that every address leads to `rappel.conso.gouv.fr`.
4. **Detect changes between editions** · Compare the fields, because the version number does not change. A notice that disappears must leave the app and be reported, since it may have been withdrawn.
5. **Use the alert number as the key** · It is the same in both sources, so no grouping by name or translation is needed.

Fictional data tests corrections, withdrawals, scope conflicts, destination domains, expiry and recovery of the last valid dataset after a failure, in [the import tests](../tools/test_recalls.py) and [the reader tests](../test/recall_edition_test.dart).

## The bundled edition

[`assets/recalls.json`](../assets/recalls.json) comes from the RappelConso V2 export of 28 December 2026. Credit to keep with every copy:

> Source: DGCCRF, "RappelConso V2 - Rappels de produits", copied on 28 December 2026, Licence Ouverte 2.0. Eight fields kept for cars and motorcycles, type-approval numbers and production dates extracted from the text.

| Measured on this edition | Notices |
|---|---:|
| Total, published from 19 January 2018 to 25 December 2026 | 1,870 |
| With at least one type-approval number | 1,774 |
| With complete production ranges | 1,388 |
| With both | 1,344 |
| Without a make | 1 |

### Schema v1

The header gives the source, credit, licence, dataset page, day of the copy, SHA-256 of the export and SHA-256 of the edition itself, calculated on everything else in the file. Each notice is an array on its own line, sorted by alert number, so that a review shows exactly what changed.

| Index | Field | Rule |
|---|---|---|
| 0 | reference | Alert number in capitals. It is the key |
| 1 | published | Publication date. It says nothing about manufacture |
| 2 | make | As published. Empty if the notice names none |
| 3 | model | The notice's short label. The longer model text is not kept, because it contains VIN ranges |
| 4 | risk | Published values from a closed list, separated by a vertical bar |
| 5 | approvals | Type-approval numbers without extension or leading zeros. Numbers whose directive cannot be read are left out |
| 6 | periods | Production ranges as pairs of full dates |
| 7 | url | Address of the notice on `rappel.conso.gouv.fr` |

**An empty period or type-approval list means unknown**, never "not concerned". Periods are kept only if the ranges explain every date in the text. A single date, a month, a typing error or a model name that looks like a year, such as 2008, leaves the list empty. That is why 1,388 notices have a period here, while 1,440 give at least two full dates. When a notice has several ranges, the model that each one covers is not kept.

The app also has no instruction to show, because the source leaves that field empty for cars. The guide sends the user to the notice and the make.

### Update

Nothing is automatic. Check the licence on the [dataset page](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits), then run from the root:

```bash
python3 -B tools/recalls.py --download
```

To import an export already downloaded, keep it outside the repository because of the VIN ranges, and use `--export path/to/export.json --retrieved 2026-12-28`. Without an option, the tool checks the bundled file offline.

The report lists the notices added, corrected (with the fields that changed) and withdrawn. Copy it into the pull request, check the withdrawn notices on the official site, and update the date and the measurements above.

The whole import is refused, and the current file stays in place, in any of these cases:

- the export is unreadable, empty, from another category or missing a column;
- an address leads anywhere other than a notice on `rappel.conso.gouv.fr`;
- a kept field contains a VIN, a long part of one or a licence plate;
- two rows with the same alert number differ, since nothing says which one is right;
- the risk is not in the known list;
- the export is older than the current edition;
- more than 10 notices disappear at once, which looks like a truncated export. After checking them, add `--allow-withdrawals`.

The message gives the rule and a count, never the text of a notice. To go back to an earlier edition, revert the commit.

## What could not be checked

- **Safety Gate disclaimer and Commission guidelines** · Read through search results, not at the source. Open the disclaimer before reusing any Safety Gate content.
- **RappelConso website** · It refuses automated reading, so no published notice was compared with the export.
- **Withdrawn alerts** · None was found in the samples. Whether RappelConso removes them, and how fast, is unknown.
- **Field K** · Its official definition was not opened for this issue.
