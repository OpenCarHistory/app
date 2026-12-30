# Searching for a version

In "Marque et modèle" (make and model), search for `Mégane dCi`, for example. In "CNIT (D.2.1)", enter all or part of the type code. Exact matches come before partial ones and every row stays available. A shared code can cover several variants. Do not enter a licence plate or VIN in the search.

**Order of the results** in "Marque et modèle". An exact CNIT comes first, then:

1. Every word is in the make, the name or the fuel. `208 essence` starts with the petrol Peugeot 208s.
2. The only thing missing is an engine size, and the name gives none. The size of these versions is unknown, not confirmed. Most Renault and Citroën names are in this case, so `Mégane 1.5 dCi` lists the Mégane dCi versions.
3. One word is found only in the CNIT or in the type, variant and version, then two words, and so on. `208` also appears inside unrelated codes.

Within a group, the catalogue order is kept. A size such as `1.6` or `1,6` is one term: a name that gives another size is left out, and `1` and `6` are never searched separately. A size typed alone lists only the names or codes that contain it.

**Usual model names.** The catalogue writes `A 160` and `320d`, never "Classe A" or "Série 3". Two families of names are understood, in any case, with or without accents, alone or with other words (`classe a 180`, `série 3 touring`). Nothing else is translated.

| Typed | Rows listed |
|---|---|
| `classe` + A, B, C, CL, CLA, CLS, E, G, GL, GLA, GLK, R, S, SL, SLK or V | Mercedes names that start with exactly those letters, such as `A 160`, `E63 AMG` or `B ELECTRIC DRIVE` |
| `classe m` or `classe ml` | Mercedes names that start with `ML`, the M-Class |
| `série` + 1 to 7 | BMW names that start with that digit and two more, such as `320d`, `M135i` or `M550d`, and `ActiveHybrid` + that digit |

A model sold under its own name is never listed as another: `classe c` leaves out the CLA and CLS, `classe v` the Viano, `série 3` the M3 and X3. Search for those by name. The [test](../test/usual_names_test.dart) compares each entry with every row of both editions. Run it again when an edition is added.

**A generation or a year.** The names rarely hold either. When such a word is the only reason for an empty result, as in `megane iii` or `renault clio 2012`, the app names it, says that the catalogue does not hold it for this search, and offers the search without it. It never drops the word by itself. The recognised words are `ii` to `ix`, `mk7`, `phase 2` or `ph2`, and the years 1900 to 2099. Names that do hold one, such as `LAGUNA III`, are found as usual. Two limits remain:

- A digit alone, as in `clio 4` or `golf 7`, is not treated as a generation. It matches any name or code that contains it.
- A year can also appear by chance in a type code. The few rows that hold it are then listed, without the message.

The "Filtres" (filters) button to the right of the input combines fuel, gearbox code, power range in kW (bounds included) and edition. Unknown codes are left raw. An active criterion excludes versions where the value is missing. The edition date dates neither manufacture nor registration.

**A plate or a VIN typed by mistake.** The app cannot find a car from either, and never repeats, stores or sends what was typed.

- **Current plate** — two letters, three digits, two letters, as in the fictional `SS-000-SS`, with dashes, spaces or nothing between the groups, in either case. Both modes show "Recherche par plaque impossible", list no car and offer the guide below. I, O and U are never used on these plates, so `iQ 100ch` stays a normal search. A trim and a power typed on their own, such as `SE 211ch`, have the same shape and show the message too. Add the make or model to search for them.
- **Older plate** (as in `123 ABC 75`) **or 17-character VIN** — the search runs as usual, because `308 SW 110` has the same shape and some type codes are as long. A hint about plates and VINs appears only when nothing matches without the filters. An older plate can therefore still list unrelated cars when its pieces happen to match.

**What the plate shows by itself.** The app adds the format, worked out on the device from the shape of the text:

| Typed | Shown | When |
|---|---|---|
| `SS-000-SS` | Current format, issued since April 2009 | Always |
| `WW-000-SS` | Provisional number | Always |
| `123 ABC 75` | "Si c'est une plaque" (if this is a plate), the former format, replaced in 2009 | Nothing matches without the filters |
| `SI-000-SS` | Format not recognised, because of the letter I | Nothing matches without the filters |

A plate gives neither the date of its series nor the age of the car: [no table of series dates has clear reuse rights](SOURCES.md#dates-of-the-plate-series). An older or imported car can carry a recent number for ordinary reasons, so the app only suggests asking for field B of the certificate, the date of first registration. It never presents a plate as a sign of fraud. Other shapes, such as foreign, diplomatic or moped plates, get no format.

Two ADEME editions are searched together, March 2015 then March 2014, and each result shows its own. They are never merged: a type present in both gives one row for each, with the values of its edition. In the comparison, a difference between two editions may come from an update of the data. March 2015 is usable while March 2014 loads. If one edition cannot be read, the other still works and a message names the missing one.

Changing mode clears the input. The filters stay active. Resetting the filters keeps the text entered and the ticked records. "Vider" (empty) removes the selections. An unsuccessful search does not prove that a model does not exist.

Each record and the comparison give the provenance, declared licence and public dataset page available for their edition. Opening the site requires a confirmation. No search text appears in the link.

## Registration certificate, or only a plate?

Open the guide from the empty search, a search with no result, a record or the comparison. With only the plate, ask for the make and model, then possibly the D.2.1 code. Do not ask for a photo of the certificate. The guide itself has no input field and makes no request. "Chercher avec ces cases" (search with these fields) opens the form described below.

The guide shows a fictional, simplified diagram of the six fields that match a catalogue column. Each box carries its own legend and example, so the meaning depends on neither colour nor position. D.2.1 is the one to ask for first. The comparison names the field to check when another one is needed.

| Field | Official wording | [Catalogue](CATALOGUE.md) column |
|---|---|---|
| D.1 | Marque | lib_mrq_doss |
| D.2 | Type, variante (si disponible), version (si disponible) | tvv |
| D.2.1 | Code national d'identification du type (en cas de réception CE) | cnit |
| D.3 | Dénomination commerciale | dscom |
| P.2 | Puissance nette maximale (en kW) (si disponible) | puiss_max |
| P.3 | Type de carburant ou source d'énergie | energ |

**Source of the definitions.** Annex III of the [order of 9 February 2009](https://www.legifrance.gouv.fr/loda/id/JORFTEXT000020237165/), "Liste des rubriques renseignées sur le certificat d'immatriculation", version in force since 30 June 2024 ([LEGIARTI000049860510](https://www.legifrance.gouv.fr/loda/article_lc/LEGIARTI000049860510)).

- **How it was read** — Légifrance refuses automated reading, so the text was read on 27 December 2026 in [LEGI](https://www.data.gouv.fr/datasets/legi-codes-lois-et-reglements-consolides), the official open-data edition of the same texts, under the Licence Ouverte. Full archive of 8 November 2026, then the 52 updates up to 26 December 2026, none of which changes this annex.
- **Scope** — the wording covers certificates issued in France under this order. Some fields are only filled in "si disponible" (if available), and D.2.1 only for an EC type approval, so an empty field is possible and proves nothing about the car.
- **Limits** — matching a field to a catalogue column is the project's own reading. The codes and units printed on a given certificate may differ from the March 2015 and March 2014 files. The mass (G) and CO₂ (V.7) fields are left out because the comparison never asks for them. [Directive 1999/37/EC](https://eur-lex.europa.eu/legal-content/FR/TXT/?uri=CELEX:31999L0037), which harmonises the field codes in Europe, has not been read, as EUR-Lex returned an empty page.
- **Update** — nothing is imported or downloaded by the app. Read annex III again before changing the diagram.

**Test with the March 2015 catalogue.** Search for the public type CNIT `M10LEXVP000Y688`, tick both rows and open "Comparer les 2" (compare the 2). The comma and the full stop in the variants do not prove a mechanical difference. Swap the columns, then open and close the guide. Both rows stay in the chosen order and the status remains "Version à confirmer" (version to be confirmed).

The comparison suggests one check at a time, giving priority to the CNIT, then to the characters of the type, variant and version. Missing values never decide between candidates. Among this edition's 61 pairs with a shared CNIT, the [guide test](../test/registration_guide_test.dart) distinguishes three cases.

- 57 pairs have the same fuel codes in a different order. For 18 of them the power also differs. Ask which fuel each power figure corresponds to, without drawing a conclusion from the order of the codes alone.
- Three pairs differ in the punctuation of the type, variant and version.
- One pair has different alphanumeric characters in that field. Reread those characters with the seller.

## Searching with the certificate fields

The form opens from the guide, or from the message shown when a plate is typed ("Remplir les cases", fill in the fields). It has the six fields of the table above and nothing else. All are optional. There is no field for the holder, the address, the VIN or the certificate number, and a plate is refused. What is typed stays in the memory of the open form, never appears on the results and is lost when the form closes.

**How each field is compared** with a catalogue row, ignoring case, accents and punctuation:

| Field | Agrees when |
|---|---|
| D.1 | One make holds all the words of the other, so `MERCEDES` agrees with `MERCEDES BENZ` |
| D.2 | The catalogue code contains what was typed, separators aside |
| D.2.1 | Same rule as the CNIT search. Alone, it lists the same rows in the same order |
| D.3 | Every word is in the commercial name. If only some are, as in `MEGANE III`, it agrees in part ("Correspond en partie"). `CLASSE A` and `SERIE 3` are understood as in the search |
| P.2 | The two values are less than 1 kW apart, because one document may round `172,5` |
| P.3 | The fuels are the same once translated ([codes](#fuel-codes-p3)). One fuel out of two agrees in part |

**Which rows are listed.** Those with the fewest differences, then the fewest partial agreements. A value missing from the catalogue costs nothing and never rules a row out. Every row of an exact D.2.1 stays listed, even when another field fits only one of them. Rows that agree on the most precise fields come first. Each record says which fields agree, differ (with the catalogue's value) or are missing.

- **Contradiction** — when every row differs somewhere, the page names the fields to reread and lists the closest records.
- **No match** — when no row has anything in common with the fields, the page names the editions searched and offers to continue without a record.
- **Next field** — the page asks for a field that really separates the records left, D.2.1 first, then D.2, P.2, P.3, D.3 and D.1, with a second choice in case the first is empty on the certificate. It asks for no field when none would help, for example between the two rows of a dual-fuel type.

The app never ticks a record. Even with a single one left, the status stays "Version à confirmer". Ticking one here is the same selection as in the catalogue.

**Limits.** These rules are the project's own reading, tested on catalogue rows and fictional values, not on real certificates. The power on a hybrid's certificate may cover a single engine.

### Fuel codes (P.3)

Both documents use two-letter codes with the same meanings, such as `ES` (petrol), `GO` (diesel), `EL` (electric), `EH` and `EE` (petrol hybrid, plain or rechargeable), `GH` and `GL` (diesel hybrid, plain or rechargeable), `FE` (E85) and `GN` (natural gas). Three rules cover the rest.

- **Dual fuel** — the certificate has one code, the catalogue two in either order. `EG` is read as `ES/GP` or `GP/ES` (petrol and LPG), `EN` as `ES/GN` or `GN/ES` (petrol and natural gas). A shared fuel, such as `ES` against `ES/GP`, agrees in part, because a car may have been converted after its approval.
- **Certificates issued before 22 April 2012** — `EE` and `GL` then meant any petrol or diesel hybrid. They agree in part with the plain hybrids `EH` and `GH`, so these are not ruled out.
- **Other codes** — a code from the official list that neither edition uses, such as `H2`, differs from every row. A code outside the list is left as it is, rules nothing out, and the page says that it is not recognised.

**Source.** Annex VI of the same order of 9 February 2009, "Liste des sources d'énergie", 46 codes, version in force since 30 June 2024 ([LEGIARTI000049860492](https://www.legifrance.gouv.fr/loda/article_lc/LEGIARTI000049860492)). It was read on 29 December 2026 in LEGI, like annex III, with its eight earlier versions since 2009: codes were added, none was removed, and only `EE` and `GL` were narrowed. Reading the catalogue's two-code notation as `EG` and `EN` is the project's own choice. To update, read annex VI again and compare it with the list in [the form's rules](../lib/certificate.dart).

## Reading the comparison

Differences follow the column order, right minus left. "Inverser les colonnes" (swap columns) changes this order in the open comparison without changing the selection. Power in kW, minimum mass in kg and the ch/t ratio (metric horsepower per tonne) are compared when both values are available. Consumption and emissions remain visible separately because schema v1 does not give the measurement cycles. Conversions are made before rounding for display.

To prepare questions for the manufacturer, see the [recall checking guide](RAPPELS.md).
