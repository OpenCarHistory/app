# Sources for preparing a purchase in France

**Checked on 27 December 2026, issue [#1](https://github.com/OpenCarHistory/app/issues/1).** To compare types, the ADEME dataset of March 2015 is available and may be redistributed with credit. To check a specific car, you have to go back to the documents the seller agrees to show. No open dataset gives the history of an individual car, and no row in the catalogue can be used to find a registered keeper, certify a mileage or rule out an accident.

In short:

- **Integrate** the ADEME archives only: March 2015 and March 2014, as separate editions.
- **Only link** to HistoVec, Safety Gate and the manufacturers.
- **Exclude** the SIV (the French vehicle registration system) and accident or registration statistics.
- **Exclude** ADEME Car Labelling from imports, and **defer** the Dutch type-approval register and the European CO₂ data. See [Recent catalogues](CATALOGUES_RECENTS.md) (#6).
- **Import** recalls from RappelConso only, in #21, under the [conditions set in #20](RAPPELS.md#conditions-for-the-import).

## Licence of the ADEME archives

The [dataset page](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) declares "Licence Ouverte / Open Licence" for the whole dataset, so for the March 2015 archive and for the editions from 2001 to 2014. Its link leads to [this PDF](https://www.etalab.gouv.fr/wp-content/uploads/2014/05/Licence_Ouverte.pdf), dated October 2011, which describes itself as version 1.0. The [platform's API](https://www.data.gouv.fr/api/1/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france/) confirms it with the code `fr-lo`. Version 2.0 has a separate code, `lov2`. **The applicable text is therefore Licence Ouverte 1.0, not 2.0.**

| Question | What version 1.0 says |
|---|---|
| Transformation | Allowed: adapt, modify, extract and transform, including to create derived information |
| Redistribution | Allowed: reproduce, publish, transmit and redistribute, including in a product or for commercial use, worldwide, free of charge and without a time limit |
| Required notice | The source, with at least the producer's name, and the date of the last update. A link to the data can satisfy this if it really credits the source |
| Prohibited | Suggesting that ADEME or another public body endorses the app, or misleading people about the content, source or date |
| Guarantees | The producer guarantees that the data contains no third-party intellectual property. It does not guarantee the absence of errors or continued supply |

Credit to keep with every copy of the data:

> Source: ADEME, "Emissions de CO2 et de polluants des véhicules commercialisés en France", edition 40, March 2015, Licence Ouverte 1.0. Eleven fields extracted, leading and trailing spaces removed.

> Source: ADEME, "Emissions de CO2 et de polluants des véhicules commercialisés en France", March 2014, Licence Ouverte 1.0. Eleven fields extracted, leading and trailing spaces removed, rounding noise removed from decimals.

Keep the link to the dataset page with them. Each record in the app shows its edition, such as "ADEME · Mars 2015", "Licence Ouverte" and a link to that page. The file inside the March 2015 archive is dated 31 March 2015 and was published on 15 October 2015. The page now shows an update on 15 December 2025, but the archive downloaded on 27 December 2026 still has the SHA-256 expected by the [converter](../tools/catalog.py), `ffd87cbcb91392e4892bb514414234bfe4ddd83c52302e12f3434110ddcd315f`. The data has not changed, so the date to credit remains March 2015.

This is a reading of the published terms, not legal advice. It gives no licence for the code.

## Matrix by source

"Checked" gives what was opened on 27 December 2026. Everything else is listed under [What could not be checked](#what-could-not-be-checked).

### Coverage and matching key

| Source | Territory and period | One row is | Matching key | Checked |
|---|---|---|---|---|
| ADEME · [March 2015 archive](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) | France, cars on sale in March 2015 | An approved type | CNIT, TVV | Page, licence, file |
| ADEME · [archives 2001 to 2014](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) | France, one edition per year | An approved type | CNIT, TVV (2014) | Page, licence, 2014 file and dictionary |
| ADEME · [Car Labelling](https://www.data.gouv.fr/datasets/ademe-car-labelling) | France, new cars currently on sale | A commercial version, 3,604 rows of which 2,309 are distinct | None. No CNIT, TVV or type-approval number | Page, file of 15 December 2026 |
| European Environment Agency · [new-car CO₂ monitoring](https://www.eea.europa.eu/en/datahub/datahubitem-view/fa8b1229-3db6-495d-b18e-9c9b3267c02b) | EU reporting countries, 2010 to 2025 (2025 provisional) | A new registration | Type-approval number, type, variant, version. No CNIT mentioned | Page only |
| DGCCRF · [RappelConso V2](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits) | France, declared from April 2021. Car notices dated from January 2018 | A recall notice, 1,870 for cars and motorcycles out of 19,571 | Make and model as free text, often an EU type-approval number. No CNIT | Page, dictionary, car notices |
| European Commission · [Safety Gate](https://ec.europa.eu/safety-gate/screen/home) | European single market, weekly reports from 2005 | An alert, 3,890 for vehicles from 2018 to 2026 | EU type-approval number for 85% of them. No CNIT | Weekly reports from 2018, a sample of alerts |
| Ministry of the Interior · [HistoVec](https://histovec.interieur.gouv.fr/histovec/acheteur) | France, cars in the SIV | One car | None for the app: only the holder of the registration certificate can create a report | Public pages, help and legal notice. No report opened |
| Ministry of the Interior · SIV | France | One car and its keeper | Plate, VIN | Not opened |
| UTAC-OTC · roadworthiness inspections | France | One inspection | Plate, VIN | Not opened. No individual dataset found on data.gouv.fr |
| DGCCRF · [inspection prices](https://www.data.gouv.fr/datasets/prix-des-controles-techniques) | France, since August 2020 | A price at a centre | None: no car | Page |
| ONISR · [injury accidents](https://www.data.gouv.fr/datasets/bases-de-donnees-annuelles-des-accidents-corporels-de-la-circulation-routiere-annees-de-2005-a-2025) | France, 2005 to 2025 (list of vehicles from 2009) | An accident, a place, a vehicle or a person | CNIT in a separate list, deliberately not linked to the accident tables | Page, description, 2025 list of vehicles |
| SDES · [registrations](https://www.data.gouv.fr/datasets/immatriculations-de-vehicules-routiers) and [fleet](https://www.data.gouv.fr/datasets/parc-de-vehicules-routiers) | France, 2010 to 2025 and 2011 to 2026 | A total by municipality | None | Pages |
| Manufacturers · recall pages | Depends on the make | One car | VIN, entered on their site | Not opened |

### Rights, cost and updates

| Source | Licence | Redistribution | Cost and quota | Declared update frequency |
|---|---|---|---|---|
| ADEME archives, 2001 to 2015 | Licence Ouverte 1.0 | Yes, with credit and date | Free download, no key | Yearly, but no edition after 2015 |
| ADEME Car Labelling | Licence Ouverte 2.0 | Yes, with credit and date | Free download, no key | Quarterly according to the description, twice a year according to the metadata |
| European Environment Agency | [CC BY](https://www.eea.europa.eu/en/legal-notice) unless stated otherwise | Yes, with credit, without distorting the meaning. Third-party content excluded | Free of charge. Quota not found | Yearly, provisional then final |
| RappelConso V2 | Licence Ouverte 2.0 | Yes, with credit and date | Free, no key. The API announced 50,000 calls a day | Continuous |
| Safety Gate | Reuse allowed by the portal's disclaimer, read through search results only | Yes, with credit, without distorting the meaning | Free XML reports, no key | A report every Friday |
| HistoVec | Site protected by copyright, no open licence for the reports | No. Links allowed, but do not embed its pages in another site | Free | A few days' delay according to the help pages |
| SIV | No open data. Reuse under a licence from the ministry | No | Fee, according to [the ministry's guide](https://interieur.gouv.fr/content/download/131721/1046651/file/Guide-reutilisation-donnees-siv-MAJ-30.05-2022.pdf) of 2022, found by search and not opened | Not applicable |
| UTAC-OTC inspections | Unknown | Not established | Unknown | Unknown |
| Inspection prices | Licence Ouverte 2.0 | Yes, with credit and date | Free | Continuous |
| ONISR injury accidents | Licence Ouverte 1.0 | Yes, with credit and date | Free download, no key | Yearly |
| SDES statistics | Licence Ouverte 1.0 | Yes, with credit and date | Free download, no key | Yearly |
| Manufacturers | Site by site | Not established | Not checked | Unknown |

## Decision for each source

| Source | Decision | Reason |
|---|---|---|
| ADEME March 2015 | **Integrated**, keep | Rights confirmed, frozen file, CNIT and TVV. Keep every CNIT match |
| ADEME March 2014 | **Integrated**, as a separate edition | Same licence and same keys. See [the notes below](#march-2014-archive) |
| ADEME 2001 to 2013 | **Defer** | Same licence, but the files were not examined. Decide after #4 |
| ADEME Car Labelling | **Do not import**, never merge with the archives. [Measured in #6](CATALOGUES_RECENTS.md) | Rights are clear. No CNIT or TVV to match on, no torque or engine speed, and consumption by speed phase, unlike the archives' urban and extra-urban values |
| RDW type-approval register (Netherlands) | **Defer**, first import [proposed in #6](CATALOGUES_RECENTS.md#proposed-first-import) | CC0. Power, engine speed at maximum power, mass, separate NEDC and WLTP. No torque. Needs a new schema and a search by type-approval number |
| European Environment Agency | **Defer**, not measured in #6 | Rights are clear. Rows are registrations, so size and grouping must be measured, and the columns checked. A European type-approval number is not a CNIT |
| RappelConso V2 | **Import** in #21, under [conditions](RAPPELS.md#conditions-for-the-import) | Rights are clear and 95% of car notices give a type-approval number. A name match is wrong most of the time (see below) and VIN ranges must be removed |
| Safety Gate | **Only link** | RappelConso's car notices are its alerts concerning France, [under the same number](RAPPELS.md#measurements) |
| HistoVec | **Only link**, voluntary entry of the facts seen | Individual data shared by the seller. Never query, scrape or save a sharing link |
| SIV | **Exclude** | Restricted, paid and personal data. No search for a person or a plate |
| UTAC-OTC inspections | **Only link**, voluntary entry of the report | No open individual data found. HistoVec shows inspection results and mileage |
| Inspection prices | **Exclude** | Says nothing about a car |
| ONISR injury accidents | **Exclude** | Published apart from the accident tables to prevent identification. A match would describe a type, never the car being sold |
| SDES statistics | **Exclude** | Totals by municipality. No link to a version or a car |
| Manufacturers | **Only link**, after checking each address | The check needs the VIN, which the user enters on the make's site |

## What is available for each type of data

| Information | Open data | Provided by the seller | Restricted access | Unknown |
|---|---|---|---|---|
| Technical record | ADEME archives and Car Labelling, by type or version. Torque absent from both | Registration certificate, certificate of conformity, manufacturer's sheet | None needed | Exact options and trim. Torque and engine speeds without a document |
| Licence plate | None | Registration certificate | SIV | Not needed by the app |
| VIN | None for looking up a car. Some recall notices contain VIN ranges | Certificate and marking on the car, compared on site | SIV, manufacturers | Whether both match, until seen |
| Roadworthiness inspection | Prices and centres only | Inspection report. HistoVec report | Inspection records behind HistoVec | Condition since the last inspection |
| Mileage | None | Odometer, invoices, inspection reports, HistoVec report | Inspection records behind HistoVec | Mileage between two readings |
| Changes of owner | Totals by municipality only | HistoVec report | SIV | Number of real owners. HistoVec distinguishes the owner from the certificate holder |
| Accidents | Injury accident statistics, not attributable to a car | HistoVec report, expert assessment, repair invoices | SIV, insurers | Any accident without a supervised repair. A missing entry is never proof that no accident occurred |
| Recalls | RappelConso notices, by model | Dated evidence of the work. HistoVec report, for campaigns with a serious risk only | Manufacturer, by VIN | Whether the campaign applies and whether the work was done |

## Test on public samples

Files downloaded on 27 December 2026 and compared with the bundled March 2015 catalogue. The tool downloads nothing and prints only totals.

| Comparison | Result | Conclusion |
|---|---|---|
| CNIT, March 2014 with March 2015 | 3,914 shared codes. The name differs for 443, power for 17, CO₂ for 14 and consumption for 5. TVV, fuel and masses are identical | The code is stable enough to group candidates, but each edition must keep its own values |
| CNIT, vehicles in 2025 injury accidents with March 2015 | 705 shared codes for 1,913 vehicles. 310 codes cover several vehicles, up to 30 | Every match would be **false** if presented as the history of a car. A CNIT describes a type |
| Make and first word of the name, RappelConso car notices with March 2015 | 1,098 matches out of 1,870 notices. For 932 of them (85%), the production years written in the notice do not include 2015. 13 give no year | A name alone mostly finds other generations. The remaining 153 are only leads |
| Personal identifiers in RappelConso | 156 car notices contain a string with the shape of a VIN, most often two, as the bounds of a range | Remove them before any import, test or log |

The catalogue year does not date the manufacture of a car. These figures measure how ambiguous a key is, not the share of cars recalled or involved in accidents.

To reproduce, download the three files, then run the tool from the root:

- [March 2014 archive](https://static.data.gouv.fr/resources/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france/da84abee-6038-43ea-b316-cdaea2514f66/20140707-092807/carlab-mars-2014-complete.zip), SHA-256 `fe1c117af6816c49312970ded63d4351d768eaab2e1e114cd3105d6b1f0d4402`
- [vehicles in 2025 injury accidents](https://static.data.gouv.fr/resources/bases-de-donnees-annuelles-des-accidents-corporels-de-la-circulation-routiere-annees-de-2005-a-2025/20261201-155531/2025.csv), SHA-256 `78d8731da12898cd27c6552669153e110f1684f1a0a0aec668b2d7aa2ca20ec0`
- [RappelConso car notices](https://data.economie.gouv.fr/api/explore/v2.1/catalog/datasets/rappelconso-v2-gtin-espaces/exports/json?where=sous_categorie_produit%3D%22automobiles%2C%20motos%2C%20scooters%22). They change daily, so the totals will too. Keep this file out of the repository, because of the VIN ranges.

```bash
python3 -B tools/sample_sources.py --ademe-2014 carlab-mars-2014-complete.zip --accidents 2025.csv --recalls recalls.json
```

### Ambiguity inside March 2015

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

## March 2014 archive

Integrated by #4 with the [converter](../tools/catalog.py), which freezes its address, checksums and columns. The [schema](CATALOGUE.md) gives the mapping and the report.

- **File** · `mars-2014-complete.csv`, dated 19 June 2014, published on 7 July 2014. Windows-1252, semicolons, decimal commas. 55,044 rows, 54,982 distinct CNIT codes, 62 of them on two rows, and 7 exact repeats.
- **Columns** · The [dictionary](https://static.data.gouv.fr/resources/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france/e4ed13fe-a8c3-41fb-b9a6-73f73da6dc2b/20140707-092807/carlab-annuaire-variable.xlsx) describes the 2014 names, which differ from 2015. `lib_mrq` replaces `lib_mrq_doss`, `cod_cbr` replaces `energ` and `co2` replaces `co2_mixte`. The other eight fields keep their names. The last four columns are empty and unnamed.
- **Error in the dictionary** · The descriptions of `conso_exurb` and `conso_mixte` are swapped. In the data, `conso_mixte` lies between the urban and extra-urban values in 54,959 of the 55,001 complete rows. Trust the column names.
- **Values** · Decimals carry rounding noise, such as `11,30000019` for 11.3. Combined consumption and CO₂ are missing on the same 34 electric rows. Makes are not spelled as in 2015 (`ALFA-ROMEO`, `ALFA ROMEO`). A few accented characters are damaged in the source, and `date_maj` is empty on 51,797 rows.

## Dates of the plate series

Checked on 29 December 2026 for #106. **No table is used.** The app shows the format of a plate, not the period of its series.

| Candidate | What was found | Verdict |
|---|---|---|
| [Francoplaque](https://francoplaque.fr/site_html/f_new3.html) | A date for each series since April 2009, compiled by an association. "© Copyright (depuis 1998)" on the home page, no reuse terms found on the two pages read | Do not copy without a written permission |
| [Transbus](https://www.transbus.org/dossiers/date-immatriculation.html) | A tool that dates one plate. Its [legal notice](https://www.transbus.org/privacy.html) asks to be contacted before any copy | Do not copy without a written permission |
| [Car Verif](https://carverif.fr/pages/quelle-immatriculation-quelle-date) | A table on a commercial site, read through search results only. No licence found | Do not copy |
| [French Wikipedia](https://fr.wikipedia.org/wiki/Plaque_d'immatriculation_fran%C3%A7aise) | No table of dates. It links to Francoplaque | Nothing to import |
| data.gouv.fr | No dataset of series dates found. [One dataset](https://www.data.gouv.fr/datasets/plaques-dimmatriculation-francaises) describes plate types, without dates of series | Nothing to import |
| [SDES registrations](https://www.data.gouv.fr/datasets/immatriculations-de-vehicules-routiers) | Totals, Licence Ouverte | They count registrations, not plate numbers. A series date worked out from them would be a guess |

Each date is a fact, but a compilation can be protected as a whole. To go further, get a written permission or find a table under an open licence, then record its version, licence and update method here. Published tables differ by several weeks, so show a period and never a day, and answer "unknown" after the last series.

**Source of the formats.** Annex VII of the [order of 9 February 2009](https://www.legifrance.gouv.fr/loda/id/JORFTEXT000020237165/), "Composition des numéros d'immatriculation", version in force since 29 June 2015 (LEGIARTI000030801732), and the order of 23 March 2009, which sets the start at 15 April 2009. Read in [LEGI](https://www.data.gouv.fr/datasets/legi-codes-lois-et-reglements-consolides), full archive of 8 November 2026, without the later updates, under the Licence Ouverte.

- **Scope** — two letters, three digits and two letters for a permanent number, the same shape starting with WW for a provisional one. Article 8 of the same order lists the reasons for a WW number, including imports being processed. Field B of the certificate comes from annex III.
- **Former format** — the note under [article R322-2 of the Code de la route](https://www.legifrance.gouv.fr/codes/article_lc/LEGIARTI000032401205) quotes the order of 23 March 2009: cars already registered kept the former rules until 14 October 2009. The date a given plate changed is not known.
- **Limits** — the shape of the former plates and the absence of I, O and U were not found in these texts. Both come from common knowledge already used by the search.
- **Update** — nothing is imported or downloaded by the app. Read annex VII again before changing the formats.

## Which evidence should you ask for?

"Missing" refers to the eleven columns of March 2015. Any other source still has to be qualified before being presented as open. A statement from the seller and a document you have seen are two distinct origins.

| Information | Local catalogue or calculation | To ask the seller | Limit, restricted access or unknown |
|---|---|---|---|
| Licence plate | Missing. [Format only](#dates-of-the-plate-series), read on the device | Useful technical fields from the certificate | No SIV lookup by plate. The series is not dated |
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

## What could not be checked

- **Légifrance and EUR-Lex** refused automated reading. The conditions of access to the SIV and the Commission's reuse decision were not read at the source.
- **Safety Gate** · The home page opens, but its legal notice is on a site blocked by the network settings. The Commission's [general notice](https://commission.europa.eu/legal-notice_en) announces CC BY 4.0 according to search results. The alerts, their history and their corrections were [examined in #20](RAPPELS.md).
- **RappelConso website** · It refuses automated reading. The open dataset was read instead. No field reports a withdrawal or correction, and the version number is 0 on every car notice.
- **European Environment Agency** · The table definition is on another site that was not opened. Its data servers were down during #6, so columns, size, engine power and the share of French rows remain to be measured.
- **UTAC-OTC, Service Public, CNIL, France Titres and the manufacturers** · Not opened. No address has been validated for a new link in the app.
- **ADEME editions from 2001 to 2013** · Only their page and licence were checked.

## Recommended next steps

1. **ADEME archives** · March 2015 and March 2014 are integrated (#4). The files from 2001 to 2013 still have to be examined.
2. **Recalls (#21)** · Import RappelConso alone, as [decided in #20](RAPPELS.md). Compare the EU type-approval number and production dates, never the name alone, and remove VIN ranges.
3. **Recent catalogues (#6)** · [Compared](CATALOGUES_RECENTS.md). Define a schema that keeps NEDC and WLTP apart before any import, and measure the European data once its servers are back.
