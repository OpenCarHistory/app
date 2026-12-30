# OpenCarHistory · Helping people prepare a used-car purchase in France

**Proposed product and technical specification for v1.0** · [Plan by issue](ROADMAP.md) · [Setup](SETUP.md) · [Repository rules](../AGENTS.md)

> A buyer should be able to answer three questions before setting off. Which version am I being offered? What do the documents I have seen actually confirm? What do I still need to ask the seller?

The app's interface is in French. Interface labels are quoted here in French, with an English gloss where useful.

## 1. Starting point and expected outcome

The initial version is a Flutter Web comparison tool. It searches two separate ADEME editions locally: 20,880 rows from March 2015, covering 20,819 distinct CNIT codes (the French national type-approval identifier), and 55,044 rows from March 2014, covering 54,982. It lets users keep two selections and displays type-approval data. The features described below are the development target. Check the published version to see which ones are available.

| Need | First useful result | Limit to preserve |
|---|---|---|
| I only have the listing | Search for a model, keep several candidates and prepare questions | The year of first registration is not enough to choose a version |
| The seller knows the CNIT | Search for the code and compare the variants | A single value can lead to several rows |
| I only have the licence plate | Explain which fields and supporting documents to ask for | The site does not reconstruct the registration certificate from the plate |
| The seller shares a report | Record the useful facts with their date and origin | Sharing remains voluntary and coverage may be partial |
| I am unsure whether to travel | See the missing documents and the discrepancies to clarify | The buyer keeps the final decision |

**Initial scope.** Used passenger cars in France, French interface, phone first. Use without an account, advertising, audience analytics or payment. Normal operation must remain possible without a paid key, permanent application server, subscription or AI call.

**Out of scope.** Identifying a registered keeper, collecting seller profiles, automated access to an authenticated area, scraping sharing links, mechanical diagnosis, guaranteeing the absence of accidents, certifying mileage or automatically rating a "good buy". Listings entered by the user are not collected in a central database.

## 2. An end-to-end example

A buyer selects a diesel compact. Two variants match. They keep "version à confirmer" (version to be confirmed), create file A and look at the seller's documents. The following data is fictional.

| Date | Origin | Observation |
|---|---|---|
| 12/03/2022 | Roadworthiness inspection report seen | 121,400 km |
| 11/03/2024 | Roadworthiness inspection report seen | 147,200 km |
| 09/03/2026 | Latest report seen | 143,800 km, favourable result |
| Not specified | Listing | 144,000 km |

The file shows **−3,400 km between the last two inspections**. It suggests checking the odometer reading and asking whether any work on it is documented. The mileage stated in the listing remains visible separately. Because the listing date is unknown, that reading is not used in the chronological calculation.

The personal criterion "CT favorable documenté avant déplacement" (favourable inspection documented before travelling) is met by the result of the latest report. The mileage discrepancy remains to be clarified. The summary also asks for the HistoVec report if it is missing. No conclusion is drawn about the car's mechanical condition or the lawfulness of the sale.

**Correction test.** If the buyer corrects the last reading to 148,300 km, the difference becomes +1,100 km. The decrease alert disappears. The question about the missing report and the uncertainty about the version remain. A second file, B, stays intact.

## 3. User journey and screens

### 3.1 Search and compare

1. Choose "Marque et modèle" (make and model) or "CNIT (D.2.1)". Show a fictional example and help for locating the field. Allow the user to continue without a code.
2. Ignore case, common accents, punctuation and extra spaces in free-text search. Keep the source value for display. Rank an exact CNIT ahead of partial matches.
3. Show the number of candidates, the active filters and a command to clear them. If the catalogue has no result, state which edition was searched and offer to continue without a record.
4. Highlight useful differences, including fuel, power, gearbox, mass and variant. Never arbitrarily select the first row.
5. From the certificate fields D.1, D.2, D.2.1, D.3, P.2 and P.3, list the possible versions, show which fields agree, differ or are missing, and name the next field to ask for. Never treat the last one left as confirmed.
6. Keep two independent selections. Replacing a selection requires an explicit action. Changing a candidate record does not delete the readings already entered.

Every record gives access to the producer, edition, units, licence and limits. Missing data is shown as "Non renseigné" (not provided). A type-approval value remains identified as such. Torque and its engine-speed range require published data for the variant concerned.

### 3.2 Prepare the request to the seller

The user can open the official [HistoVec buyer service](https://histovec.interieur.gouv.fr/histovec/acheteur) or copy an editable text. The app sends no message to the seller. The text is in French because it is meant for a seller in France.

> Bonjour, avant de me déplacer, pourriez-vous me partager le rapport HistoVec et le dernier procès-verbal du contrôle technique, avec le résultat et le kilométrage lisibles ? Si possible, pourriez-vous aussi me confirmer le code D.2.1 et les derniers entretiens importants ? Vous pouvez masquer vos coordonnées et les informations personnelles inutiles. Merci !

The report is viewed in the official service. The sharing link stays outside the app. If sharing is impossible, that remains missing information. The file also works without HistoVec.

### 3.3 Build the file

The buyer chooses "Document consulté" (document seen) or "Déclaration" (statement) before entering a fact. This distinction records how they obtained the information. The app does not certify the authenticity of a document.

| Document or origin | Useful fields | Avoid |
|---|---|---|
| Listing or conversation | Stated mileage, known or unknown date, advertised version | Listing URL, contact details, full conversation |
| Registration certificate | CNIT, necessary technical information and first registration date | Full copy, name, address |
| HistoVec | Date seen, events actually visible, administrative status observed | Personal link, inferring a number of owners by simple addition |
| Roadworthiness inspection report | Date, stated result, odometer reading, unit, any re-inspection | Identity of the inspector or seller |
| Invoice or service book | Date, work done, mileage if any | Copy, invoice number, contact details |

The user can correct, remove or leave any fact unknown. The file is usable with a single event. An optional comparison of two identifiers takes place in memory and, once confirmed, keeps only the result of the match. No VIN or plate request is sent to any provider.

### 3.4 Read and act

Show **discrepancies to clarify** first, then **documents to ask for**, then **documented items**. A line contains a summary, the observations that support it and a possible action. An event can be documented and still raise a question.

| Observation | Proposed wording | Action |
|---|---|---|
| "CT passé" (inspection passed) without a report | Unverified result | Ask for a legible report |
| Lower reading | Decrease of 3,400 km between two readings | Check the figures and ask for evidence |
| Two possible versions | Version to be confirmed | Compare the fields that distinguish them |
| No accident visible | No accident of this type recorded in the items seen. The history may be incomplete. | Ask for any available repair documents |
| Potential recall campaign | Possible match with this model | Check with the manufacturer |
| Old report | Status observed on the report date | Ask for up-to-date information |

The "CT favorable documenté avant déplacement" mode is a personal choice. An inspection that is only announced, a document without a result or an unresolved re-inspection does not meet this criterion. If information about the latest inspection is contradictory, show "À clarifier" (to be clarified). The app does not rule on any regulatory deadline.

### 3.5 Export and leave

The summary starts with the preparation date, the model and the uncertainties. Questions, timeline, specifications and sources follow. Aim for a self-contained first page. Spread details over several pages when necessary without truncating warnings.

A preview and a deliberate action come before the local export. The file name is generic. By default, exclude identifiers, free-form notes, original documents, personal links and sensitive metadata. State that the saved copy will remain on the device after the file is erased. If the export fails, keep the viewable version.

## 4. Data and match quality

### 4.1 Initial source register

This table lists the options selected and the validations still needed. Before integration, record the exact URL, version, date viewed, licence applicable to the resource, attribution, territory, limits, frequency, checksum and update procedure.

| Resource | Intended use | Initial decision |
|---|---|---|
| [ADEME, vehicles sold in France](https://www.data.gouv.fr/datasets/emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france) | Versions, specifications, emissions | March 2015 and March 2014 integrated separately under the [Licence Ouverte 1.0](https://www.etalab.gouv.fr/wp-content/uploads/2014/05/Licence_Ouverte.pdf) (French open licence). Check every other edition separately |
| [HistoVec](https://histovec.interieur.gouv.fr/histovec/acheteur) and [Service Public](https://www.service-public.gouv.fr/particuliers/vosdroits/R68264) | Voluntary sharing and reading of administrative information | Official link and entry by the buyer. Accidents subject to supervised repair do not cover all accidents |
| [RappelConso V2](https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits) | Potential French recall campaigns | Licence Ouverte 2.0. Import allowed in #21 under [conditions](RAPPELS.md#conditions-for-the-import): match on type-approval number and production dates, remove VIN ranges |
| [Safety Gate](https://ec.europa.eu/safety-gate/screen/home) | Candidate European alerts | Link only. RappelConso already carries most of its vehicle alerts that concern France |
| Manufacturer's official portal | Individual campaign check | Verified, explicit link with no prefilled identifier |

If the licence of a dataset or the quality of a match remains uncertain, suspend its integration. A publicly viewable portal does not imply that its data may be redistributed. Citing a source does not validate its coverage.

### 4.2 Proposed logical model

| Object | Key and essential properties | Lifetime |
|---|---|---|
| Edition | producer, resource, version, schema, checksum, licence, publication date | Versioned public catalogue |
| Variant | edition + row identifier, CNIT, TVV, make, name, fuel, values and units | Public catalogue |
| File | random local identifier, alias, candidate variants, selection if any, criteria | Page memory and local storage, until erased |
| Observation | file, type, value, unit, date or precision, origin, date seen, confirmation | Page memory and local storage, until erased |
| Check | rule, linked observations, status, justification, suggested question | Recalculated after a change |
| Campaign | source, reference, revision, models, period, risk, instruction, link | Authorised public dataset |
| Summary | filtered snapshot, date, sources and caveats | Temporary preview, then deliberate local copy |

A row key is stable within a frozen edition. A new edition does not silently replace earlier rows. Keep the original columns and make every conversion explicit. Distinguish missing data, invalid value, measured zero and not-applicable field.

### 4.3 Calculation and interpretation rules

- **Power.** Use the source's kW value. Convert to metric horsepower by multiplying by 1.3596216173. Keep fiscal horsepower separate. Round for display.
- **Power-to-weight ratio.** For a strictly positive minimum mass in running order, calculate `ch × 1,000 / kg`, where ch is metric horsepower. Show the mass range and the bound used. Suspend the calculation if essential data is missing.
- **Emissions and consumption.** Show the unit and cycle when known. Calculate a difference only for compatible scopes. Avoid ranking across unknown or different cycles.
- **Mileage.** Compare confirmed observations with the same unit and dates that can be ordered. For the same date with different values, ask for clarification. A partial date stays visible without inventing a day. After an odometer replacement, start a new series. A decrease triggers a question and keeps both original readings.
- **Registered keepers.** Reproduce the events observed. Show a number only if the document states it explicitly, keeping its wording and date.
- **Recalls.** Distinguish manufacture, sale and registration. A similar model justifies a lead at most. The absence of a result in a dataset supports no conclusion about an individual car.

## 5. Architecture and operation

**Starting decision.** Keep a single repository, `OpenCarHistory/app`. A schema change can then update the converter, the Dart reader, the tests and the source notices in the same pull request. The Web app remains static and published under `/app/`.

```mermaid
flowchart TD
    A["Authorised public dataset"] --> B["Explicit import and Python checks"]
    B --> C["Versioned catalogue and manifest"]
    C --> D["Flutter Web app"]
    E["Buyer's input"] --> F["File kept on the device"]
    D --> F
    F --> G["Local rules and timeline"]
    G --> H["Questions and summary"]
    H --> I["Deliberate local export"]
```

| Location | Responsibility | Proposed evolution |
|---|---|---|
| `tools/` | Flutter setup, conversion and validation | One adapter per source format, shared validations |
| `assets/` | Bundled public resources | One manifest per edition, progressive loading if measurements justify it |
| `lib/` | Dart interface and calculations | Separate catalogue, file, rules and presentation as features are added |
| `test/` | Dart tests and fictional datasets | Add widget, privacy and regression tests |
| `docs/` | Setup, specification and decisions | Source register, acceptance procedure and known limits |

**When to extract a data repository.** Revisit this choice if a second client uses the same artifacts, if datasets start being released independently of the code, or if their size slows down clones and CI. Before splitting, define a versioned public format, a manifest that is signed or verified against a reference checksum, a compatibility period and a way back to the previous edition. Keep a small local test sample. The app must remain usable if distribution of the new dataset fails.

### 5.1 Public data pipeline

1. Check reuse and attribution for the exact resource. Fix the expected version, reference counts, checksum and extraction date.
2. Download only during an explicit import, or read a local archive. Check integrity before processing. Cap the size and read only the expected entries.
3. Convert to a documented, versioned schema. Never hide a change of columns by silently giving them a default value.
4. Produce the dataset and quality report in a temporary area. Check units, missing values, variants and collisions. Repeat the conversion and compare the outputs.
5. Submit the differences for review. Replace the dataset only if the checks pass. On failure, keep the last valid dataset and show its date.

### 5.2 Privacy and security

The browser downloads resources from the host, which receives the site's usual requests. Search, matching and calculations stay local. Distinguish the site's public resources from the contents of a file. Forbid requests built from an identifier or a document.

- **Memory and storage.** Save the files in the browser's local storage only, under one key, with a visible switch ([details](DOSSIERS_ENREGISTRES.md)). Never save a VIN, a plate, the search or the draft to the seller. No file data in URL parameters, fragments, persistent application history, IndexedDB, the service worker cache or logs. When a file holds data that is not saved, let the browser ask for confirmation before a reload or an exit, where it supports this. Provide "Effacer ce dossier" (erase this file) and "Tout effacer" (erase everything) with confirmation, for the saved data too.
- **Outputs.** Do not send statistics, detailed errors or screenshots. Open an external destination only after an explicit action, without data from the file. Protect external links from access to the originating window. State that the browser, the system and the clipboard remain under the user's control.
- **Optional documents.** Manual entry remains the reference journey. Before accepting a file, set limits on size, pages and duration through mobile testing. Disable document actions and external resources. Reject unrecognised formats and fall back to manual entry. Release references and revoke temporary URLs after reading, rejection or cancellation.
- **Development.** Use only fictional documents, including in issues, CI traces, screenshots, demos and tests. Never ask for a real document to reproduce a problem. A leak report must omit the values concerned and go through a private channel.

### 5.3 Mobile and offline

Target Safari on iPhone and Chrome on Android first. Keep the app usable in a desktop browser. An initial online load is necessary. Offline mode must show whether it is really available and the last edition loaded. Avoid updates while the user is entering data. Provide a return to the previous version if the resources in the new cache are not all available.

Measure initial load cost, catalogue decoding, search time and transferred size separately. For the first series, take at least five measurements per scenario and publish the profile of the phone or emulator. **Proposed targets, to be confirmed by #8** · results in under 300 ms for 95% of warm searches over a series of at least 30 queries, and a justification in the PR for any increase of more than 20% in the compressed initial size. No production measurements on users.

## 6. Acceptance and release

| Test | Action | Required result |
|---|---|---|
| R01 | Enter a CNIT shared by two rows | Keep both variants and their provenance |
| R02 | Search for a missing model | State the coverage limit and allow a manual file |
| R03 | Enable the inspection criterion with only the statement "CT passé" | Keep asking for the report |
| R04 | Replay the example in section 2 | Explain the decrease, then remove only the corrected alert |
| R05 | Enter two different readings for the same day | Show the conflict without inventing an order |
| R06 | Provide no report | Keep the history unknown and suggest a request to the seller |
| R07 | Close or erase file A | Find no field from A in B, in URLs, caches or logs |
| R08 | Reject an unreadable document if import is enabled | No fact added, manual entry available |
| R09 | Interrupt the catalogue update | Last valid edition still available with its date |
| R10 | Test at 320 px and at 200% text size | Useful actions reachable, errors announced and reading that does not rely on colour alone |
| R11 | Export a fictional summary if PDF is enabled | No personal identifier, including in the file properties |
| R12 | Reload without a connection after caching | Public catalogue usable, saved files back unless erased or saving is off, remote links flagged |

### Definition of done

- The issue names an observable result and its edge cases. Business rules are tested with synthetic data.
- A new source has a provenance record and a reuse decision. A study ends with a reasoned recommendation, including when the source is rejected.
- The PR states which tests were run and which remain. Run `bash tools/check.sh` from the root. Keep the dependency lock file and exclude build directories.
- The main branch receives changes by pull request after the `verify` check passes. Then check the deployment, base path, catalogue version and one search case on the site.
- In case of a regression, restore the last valid state with a rollback PR. Check client caches too. Never force-push the main branch.

### Exit conditions

**First buyer demonstration.** Search or manual file, request to the seller, inspection record, HistoVec entry, timeline and list of questions. Scenarios R01 to R07 must be reproducible.

**Stable version.** Full acceptance testing for every delivered feature, verified privacy, up-to-date documentation and sources, tested mobile access and rollback path. PDF import, a recall database or any other conditional feature may stay disabled if testing or rights are insufficient. Explain these limits in the release notes.

**Code licence.** [GNU AGPL, version 3 only](../LICENSE), chosen by the maintainer. The public data and third-party components keep their own licences.

**Later decisions.** Additional countries, more than two files and native distribution.
