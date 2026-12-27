# Sources for preparing a purchase in France

**Status on 24 December 2026 · partial study, issue [#1](https://github.com/OpenCarHistory/app/issues/1).**
To compare types, the ADEME dataset of March 2015 is available. To check a specific car, you have to go back to the documents the seller agrees to show. No row in the catalogue can be used to find a registered keeper, certify a mileage or rule out an accident.

## What was checked

Offline check of the repository at revision `57a71cd` on 24 December 2026. The setup network did not allow the official portals to be viewed. The links are starting points for the review, not proof of access. The date the repository was checked does not apply to any remote page.

| Criterion | ADEME · vehicles sold in France |
|---|---|
| References | [data.gouv.fr dataset page](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) · [ZIP of edition 40](https://static.data.gouv.fr/resources/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france/20151015-121340/fic_etiq_edition_40-mars-2015.zip) · [converter](../tools/catalog.py) |
| Scope and period | French catalogue of March 2015. A row describes an approved type. Neither a manufacturing range nor a registration date can be inferred from this edition. |
| Access, frequency, cost | ZIP during explicit preparation, Windows-1252 CSV separated by semicolons according to the converter. Frozen snapshot, no synchronisation. Free local reading, with no key or application quota. Upstream frequency, availability and download quotas to be confirmed. |
| Provenance | SHA-256 of the ZIP expected by the converter `ffd87cbcb91392e4892bb514414234bfe4ddd83c52302e12f3434110ddcd315f`. ZIP not downloaded again. SHA-256 measured on [the JSON](../assets/ademe.json) `f390fb0b4ee60872915341a000a532ac32b6232c38476f72ab54b3343214043d`. |
| Reuse | [Licence Ouverte](https://www.etalab.gouv.fr/licence-ouverte-open-licence/) (French open licence) declared in the [README](../README.md). Keep the ADEME credit, edition, link and description of the transformations. On the dataset page, record the exact version, the conditions for transformation and redistribution and the required notices before any extension. No code licence follows from it. |
| Decision | Keep the existing local dataset. Eleven strings per row, leading and trailing spaces removed. Keep every CNIT match and also compare TVV, fuel, power and gearbox. Never aggregate by commercial name. |

### Risk measured on the full dataset

Out of 20,880 rows, 20,819 distinct CNIT codes. **61 CNIT codes each have two rows**. For 57 pairs the fuel code changes, for 4 the TVV changes. The commercial name is identical in each of the 61 pairs. Even adding this name to the CNIT, 61 rows would be lost by keeping only one result per key. The fact that CNIT, TVV and fuel distinguish the rows here guarantees nothing about another dataset.

The same 56 rows have empty power, consumption and CO₂ fields. Do not replace them with zero. These counts describe the bundled file and measure no coverage of the cars on French roads.

Reproduce from the root, without a download, with Python 3.

```bash
python3 tools/catalog.py
python3 - <<'PY'
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path

data = Path('assets/ademe.json').read_bytes()
rows = json.loads(data)
groups = defaultdict(list)
for row in rows:
    groups[row[2]].append(row)
print(sha256(data).hexdigest(), Counter(map(len, rows)))
print(len(groups), Counter(map(len, groups.values())))
pairs = [g for g in groups.values() if len(g) == 2]
for i in (1, 3, 10):
    print(i, sum(a[i] != b[i] for a, b in pairs))
print(len({(r[2], r[10], r[3]) for r in rows}))
print([sum(not r[i] for r in rows) for i in (4, 7, 8)])
print(sum(not (r[4] or r[7] or r[8]) for r in rows))
PY
```

## Register of options to check at the source

For **every row** below, the remote viewing date, exact period, update frequency, licence, rights to download, transform and redistribute, price and quotas remain **unverified**. No import, automatic call or right to republish is assumed. Territories, formats and keys are targets to check. For each dataset, complete these fields on the exact resource, including any exceptions and withdrawal dates. For a manual journey, record the viewing conditions and keep no document.

| Provider or service to examine | Target territory, period and granularity | Access, format and keys to check | Proposed decision and risk |
|---|---|---|---|
| ADEME · [archives](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) | France, 2014 edition to be identified, type | Record the dataset URL, edition date, file, encoding, CNIT and TVV columns, units and cycle | Check before #4. The 2015 checksum and licence do not validate 2014. |
| ADEME · [Car Labelling](https://carlabelling.ademe.fr/) and [data portal](https://data.ademe.fr/) | France, more recent catalogues, version | Distinguish viewing from a documented export. Look for a dictionary, stable identifier, CNIT, TVV, fuel, gearbox, hybrid power and cycle | Defer to #6. Check whether torque and engine speeds are really available. Do not compare NEDC and WLTP directly. |
| European Environment Agency · [catalogue](https://www.eea.europa.eu/en/datahub) | Europe, CO₂ monitoring of new cars by year and country, look for France | Find the final dataset and format, type, variant, version, country and cycle. Discard any individual data | Study for #6. A statistical registration demonstrates neither trim level nor history. Do not assume that a European identifier is equivalent to the CNIT. |
| Ministry of the Interior · [HistoVec for buyers](https://histovec.interieur.gouv.fr/histovec/acheteur) · [Service Public](https://www.service-public.gouv.fr/particuliers/vosdroits/R68264) | France, individual car, events visible when viewed | Voluntary sharing by the seller. Check the sections, dates, scope of accidents and limits of the history in the public notice | Link, then voluntary entry of only the facts observed. Never scrape or save a sharing link. A registered-keeper event does not give a count of owners. |
| Ministry of the Interior · [France Titres, registration](https://immatriculation.ants.gouv.fr/) · [CNIL](https://www.cnil.fr/) | France, SIV (vehicle registration system), individual administrative record | Look for the processing notice, authorised recipients and access conditions. Exclude plate and VIN from requests | Exclude SIV queries. Ask the seller only for the technical fields needed. No search for a person. |
| [Service Public, roadworthiness inspection](https://www.service-public.gouv.fr/particuliers/vosdroits/F2878) · [UTAC-OTC](https://www.utac-otc.com/) | France, passenger car, dated inspection | Distinguish regulatory information, statistics and the report shown by the seller. Check the result, unit, date and re-inspection | Information link and voluntary entry of the report. "CT passé" (inspection passed) remains to be verified. No diagnosis from a statistic. |
| DGCCRF · [RappelConso V2](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits) | France, notices and revisions, automotive category to be isolated | Examine the formats offered, campaign reference, make, model, batches, manufacturing and sale dates | Defer the import to #20. A model with the same name or a sales period is not enough. |
| European Commission · [Safety Gate](https://ec.europa.eu/safety-gate/screen/home) | Europe, alerts by product and country | Check the export, alert identifier, manufacturer references, countries concerned, production dates, corrections and withdrawals | Study the overlap with RappelConso. Two notices may describe a single campaign. Do not count two repairs. |
| Manufacturers · [Renault France](https://www.renault.fr/) and [Peugeot France](https://www.peugeot.fr/) | French market, model and campaign, specific vehicle to be confirmed | Look for the "campagnes de rappel" (recall campaigns) page by make and its scope, or the dealer network procedure. Check the data required and how to interpret the result | Simple link after validating the domain and procedure. The user makes the check outside the app. No prefilled VIN. Ask for evidence of the work. |
| Manufacturer · technical sheet or certificate of conformity shown by the seller | Exact market, variant and period | Check the document version, TVV, engine code, gearbox, unit and engine speed. Record the page viewed | Voluntary entry. No copy of a commercial catalogue. A brochure may cover several engines. |

### Accident statistics, outside individual history

| Provider to consult | Scope and access to check | Decision |
|---|---|---|
| ONISR · [national road safety observatory](https://www.onisr.securite-routiere.gouv.fr/) · look for the BAAC files | France, yearly series, accidents involving injury, files and definitions to be checked. Same pending documentary and legal status as above. | Exclude from the file. A statistical accident key, place, model or date allows no attribution to an individual car. No cross-referencing with the seller's documents. |

## Which evidence should you ask for?

"Missing" refers to the eleven columns of March 2015. Any other source still has to be qualified before being presented as open. A statement from the seller and a document you have seen are two distinct origins.

| Information | Local catalogue or calculation | To ask the seller | Limit, restricted access or unknown |
|---|---|---|---|
| Licence plate | Missing | Useful technical fields from the certificate | No SIV lookup by plate |
| VIN | Missing | Visual check on site that it matches | No transmission or storage in the app |
| CNIT | Type code | Field D.2.1 if filled in | Several rows possible |
| Variant | TVV, make, name | Type, variant and version on the certificate | Trim level and options to be confirmed |
| Engine | Fuel code, name | Engine code, variant's technical sheet | Fuel is not enough to identify the engine |
| Gearbox | Raw ADEME code | Type and number of gears | Decoding to be checked for each edition |
| Power | kW, metric horsepower ≈ kW × 1.3596216173 | Engine technical sheet | Neither fiscal power nor necessarily a hybrid's combined power |
| Torque and engine-speed range | Missing | Value in Nm and range in rpm for this engine | Cannot be inferred from maximum power alone |
| Mass | Minimum and maximum in running order, kg | Specifications of the version | Actual load unknown |
| ch/t ratio | Metric horsepower × 1,000 / minimum mass in kg, if positive and power known | Confirm the variant | Theoretical calculation, depends on the bound |
| Consumption | Type-approved combined, L/100 km | Cycle and version | Real use unknown, do not rank incompatible cycles |
| Emissions | Combined CO₂, g/km | Value and cycle in the document | Other pollutants missing from the extract |
| Recalls | Missing, public notices to be studied | Manufacturer confirmation, dated evidence | Applicability and completion to be confirmed separately |
| Roadworthiness inspection | Missing | Latest report and any re-inspection | Result unknown without a legible document |
| Mileage | Missing | Dated readings with unit, inspection reports and servicing | Point-in-time reading, continuity not guaranteed |
| Changes of registered keeper | Missing | Events actually visible in the shared report | Do not infer a number of owners |
| Accidents | Missing | Visible entries, expert assessments and documented repairs | An empty or partial record rules out no accident |

## Protocol before selecting a new dataset

1. On the primary page, record the producer, exact resource, date viewed, version, territory, period covered, frequency and corrections. Archive the reference of the applicable conditions, including attribution, download, modification, redistribution, quotas and cost. Stop if the necessary rights remain uncertain or if payment is required.
2. On an authorised public dataset without individual identifiers, freeze the SHA-256, encoding, separator and dictionary. Convert twice offline and compare the outputs. Measure the counts, missing values, units and collisions on the whole dataset.
3. For each edition, examine in source order the first ten unique keys, the first ten ambiguous keys and the first ten incomplete rows, or all of them if there are fewer. Compare the original rows with the fields read. Count confirmed, contradictory and undecidable matches separately. This targeted sample does not give a coverage rate.
4. For recalls, take the first ten automotive notices by sorted reference from each authorised dataset. Manually check the reference, version, country and manufacturing window. Include synthetic counter-examples of a model with the same name, manufacture outside the period, an unknown date, a translated duplicate and a withdrawn notice. A result remains a lead to check with the make.
5. For individual procedures, use only public notices and fictional offline records. Test a missing document, an ambiguous result and two contradictory readings. Never submit a plate, VIN or document to a portal for testing. Publish only aggregated findings and limits.

## Three recommended integrations

1. **HistoVec request and latest inspection report** — Helps the buyer immediately without exact identification. Local text and official link after checking, high feasibility, no application cost. Whether documents are shared and legible remains uncertain.
2. **Dated manual inspection readings** — Compare odometer readings and prepare the questions. Medium feasibility, free local calculation, with handling of corrections, units and uncertain dates. No PDF extraction needed.
3. **Second ADEME edition** — Broadens the searchable variants. Feasibility depends on the review of the 2014 dataset, its rights and its mobile size. Static import with no paid service, only if these checks succeed. Preserve ambiguities between editions.
