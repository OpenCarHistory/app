# OpenCarHistory

Prepare a visit and compare two used cars from a phone or computer, with no account, advertising or paid service. The French catalogues of March 2014 and March 2015 are optional. Manual entry also works for a car that is not in the catalogue.

The app is made for buying a used car in France, and its interface is in French. Interface labels are quoted here as they appear on screen.

[Buyer journey specification](docs/SPEC.md) · [Development plan and issues](docs/ROADMAP.md)

## Try it

[Privacy, erasure and private reporting](docs/CONFIDENTIALITE.md)

1. [Search](docs/RECHERCHE.md) for a make, an engine or a CNIT (the French type-approval code, field D.2.1 on the registration certificate). Try `Mégane dCi` or `M10ALFVP000G340`. With the certificate at hand, [fill in its technical fields](docs/RECHERCHE.md#searching-with-the-certificate-fields) to list the versions they allow.
2. Tick a version to open its record. Keep this selection and run a second search to compare two cars.
3. Check the power in kW, the mass in running order and the type-approval data. The ch/t ratio (metric horsepower per tonne) uses the minimum mass. Type-approval values do not predict real consumption.
4. Open "Mes dossiers" (my files) to record separately the advertised version and mileage of cars A and B. State where the statement came from. Browsing the catalogue remains independent and the listing's data never replaces a technical record.
5. In each file, choose "Ajouter un contrôle" (add an inspection). For a simple "CT passé" (inspection passed) mention, keep "Déclaration" (statement) and "Non renseigné" (not provided). Choose "PV consulté" (report seen) only after reading the inspection report. Record the stated result, any re-inspection, the inspection date and the odometer reading with its unit. Unknown values can stay empty.
6. In "Préparer ma visite" (prepare my visit), open the [timeline, odometer differences and questions for the seller](docs/VISITE.md).
7. Associate a record if the variant seems plausible, then [review the summary and prepare a local printout](docs/SYNTHESE.md). The version remains to be confirmed against the documents.
8. Before a visit without a network, [prepare the public copy](docs/HORS_LIGNE.md) and try reopening it before entering any data. [Adding an icon to the home screen](docs/INSTALLATION_WEB.md) is optional.

**Optional criterion "CT favorable documenté avant déplacement"** (favourable inspection documented before travelling). Only a favourable result in the latest dated report can meet this personal criterion. A re-inspection still to be done or a missing result stays pending. An undated report, contradictory results on the same day or a more recent statement about an inspection call for clarification. The order of entry does not decide which inspection is the latest. Editing or deleting a record recalculates this status. Mileage is independent of this criterion. No conclusion is drawn about the legal validity of the inspection.

**HistoVec records.** In a file, copy only the entries visible on the report you viewed. Keep the date of the event and the date seen separate, without inventing a date. Each entry remains to be verified until its transcription is confirmed. A correction removes the confirmation. The number of owners must be stated explicitly. It is not inferred from changes of registered keeper. A partial report cannot rule out an accident.

Switching files or returning to the catalogue keeps the input in memory. A full reload resets the files. The erase commands ask for confirmation and leave the public selections intact. Do not enter contact details or a sharing link. Use the VIN or licence plate only in the [optional local comparison](docs/IDENTIFIANTS.md).

## Preparing a request to the seller

"Demander les documents" (ask for the documents) opens an editable draft, even without an identified model. The text asks for HistoVec, the latest roadworthiness inspection and service documents. Copying requires a deliberate action. If it fails, select the text and copy it manually. Closing the page deletes the draft from the app. A copy already made stays in the device's clipboard.

The [HistoVec buyer guide](https://histovec.interieur.gouv.fr/histovec/acheteur) opens on request without carrying over the values entered. Do not paste a sharing link into the app. Only the holder of the registration certificate can create the report, and some vehicles are not covered, so a missing report proves nothing. A report you have viewed may be incomplete. HistoVec lists accidents that went through the supervised repair procedure, without the repair details. Other accidents may not appear. Address and wording checked against the official [buyer page](https://histovec.interieur.gouv.fr/histovec/acheteur) and [help pages](https://histovec.interieur.gouv.fr/histovec/faq) on 27 December 2026.

## Coverage

Source: [ADEME, data on vehicles sold in France](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france), [Licence Ouverte 1.0](https://www.etalab.gouv.fr/wp-content/uploads/2014/05/Licence_Ouverte.pdf) (French open licence). Two separate editions, 11 fields extracted, leading and trailing spaces removed, without deduplication. March 2015 has 20,880 rows and 20,819 distinct CNIT codes. March 2014 has 55,044 rows and 54,982 distinct CNIT codes, with the rounding noise removed from its decimals. The two share 3,914 codes. A CNIT can correspond to several rows, and each result shows its edition. This date is that of the catalogue edition, not the vehicle's registration year. Unknown fuel codes are displayed as is.

No lookup by licence plate in the SIV (the French vehicle registration system). No history linked to a person and no guarantee about a specific car. Search and selections stay in memory, in the browser. Requests to access the site go through its host. No API key or AI service is needed.

Recalls: [DGCCRF, RappelConso V2](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits), copy of 28 December 2026, [Licence Ouverte 2.0](https://www.etalab.gouv.fr/wp-content/uploads/2017/04/ETALAB-Licence-Ouverte-v2.0.pdf). 1,870 car and motorcycle notices, without the VIN ranges. The app shows the date of this copy but does not compare it with a car yet. [Contents, limits and update](docs/RAPPELS.md#the-bundled-edition).

See the [register of sources and remaining checks](docs/SOURCES.md) and the [comparison of recent catalogues](docs/CATALOGUES_RECENTS.md).

## Development

Flutter 3.50.4, Python 3, Git, curl, xz. On Linux x86_64, run from the repository root.

```bash
bash tools/setup.sh
bash tools/check.sh
```

With Flutter already installed on macOS or Linux, run `flutter pub get`, then `flutter run -d chrome`. The initial target is the Web. The Android and iOS projects still have to be generated and tested.

`python3 tools/catalog.py` checks the bundled catalogues and prints one report for each edition. [Schema v1](docs/CATALOGUE.md) describes the columns, units and provenance identifiers. To rebuild the files from the official archives, use `python3 tools/catalog.py --download`. To import an archive already on your device, use `python3 tools/catalog.py --edition ademe/2014-03 --archive path/to/archive.zip`. The checksum is verified before processing, and a rejected archive leaves the current catalogue in place.

[Mobile loading measurements and comparison method](docs/PERFORMANCES.md)

## Publishing and contributing

[GitHub and Codex configuration](docs/SETUP.md) · [How to contribute](CONTRIBUTING.md) · [Security policy](SECURITY.md) · [Project rules](AGENTS.md)

The [release notes and rollback procedure](docs/LIVRAISON.md) describe the scope under review. The v1.0 target still has to be approved.

Options to assess, depending on the rights and reliability of the sources

- Add the other open editions, stating the date of each source and any matching ambiguities.
- Give priority to guided transcription of supporting documents. [Local PDF reading](docs/LECTURE_PDF.md) remains experimental and disabled.
- Cross-check mileage readings and show potential recalls with a link to the manufacturer check.
- Complete the tests on physical iPhone and Android devices, including with a screen reader.

## Licences

| Part | Licence |
|---|---|
| Code, tests, tools, documentation, interface text and icons written for OpenCarHistory | [GNU AGPL, version 3 only](LICENSE) (`AGPL-3.0-only`) |
| ADEME data in `assets/ademe.json` and `assets/ademe-2014-03.json` | [Licence Ouverte 1.0](https://www.etalab.gouv.fr/wp-content/uploads/2014/05/Licence_Ouverte.pdf), with credit to ADEME. Not covered by the AGPL. |
| RappelConso data in `assets/recalls.json` | [Licence Ouverte 2.0](https://www.etalab.gouv.fr/wp-content/uploads/2017/04/ETALAB-Licence-Ouverte-v2.0.pdf), with credit to the DGCCRF. Not covered by the AGPL. |
| Flutter, Dart packages and fonts included in the build | Their own licences, listed in the build's `assets/NOTICES`. See the [component table](docs/LIVRAISON.md#data-components-and-rights). |

In the app, "Licence et code source" (licence and source code), at the bottom of the home screen, names the licence, states that there is no warranty and links to this repository. The full licence text and the notices of the components are read from the build, so they stay available offline.

Copyright (C) 2026 OpenCarHistory contributors. Anyone may use, change and redistribute the code under the AGPL, including commercially. Anyone who distributes it, modified or not, or lets people use a modified version over a network, must give them access to its source code under the same licence. The software comes without any warranty.

By submitting a contribution, you agree to license it under `AGPL-3.0-only`. Only submit work that you have the right to license this way.
