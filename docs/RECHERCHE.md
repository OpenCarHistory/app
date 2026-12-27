# Searching for a version

In "Marque et modèle" (make and model), search for `Mégane dCi`, for example. In "CNIT (D.2.1)", enter all or part of the type code. Exact matches come before partial ones and every row stays available. A shared code can cover several variants. Do not enter a licence plate or VIN in the search.

The "Filtres" (filters) button to the right of the input combines fuel, gearbox code, power range in kW (bounds included) and edition. Unknown codes are left raw. An active criterion excludes versions where the value is missing. The edition date dates neither manufacture nor registration.

Two ADEME editions are searched together, March 2015 then March 2014, and each result shows its own. They are never merged: a type present in both gives one row for each, with the values of its edition. In the comparison, a difference between two editions may come from an update of the data. March 2015 is usable while March 2014 loads. If one edition cannot be read, the other still works and a message names the missing one.

Changing mode clears the input. The filters stay active. Resetting the filters keeps the text entered and the ticked records. "Vider" (empty) removes the selections. An unsuccessful search does not prove that a model does not exist.

Each record and the comparison give the provenance, declared licence and public dataset page available for their edition. Opening the site requires a confirmation. No search text appears in the link.

## Registration certificate, or only a plate?

Open the guide from the empty search, a search with no result, a record or the comparison. With only the plate, ask for the make and model, then possibly the D.2.1 code. Do not ask for a photo of the certificate. The guide has no input field and makes no request.

The fictional box shows only the "D.2.1 · CNIT" marker already used in the search. The other indications in the comparison describe the [catalogue](CATALOGUE.md) columns. Before extending the schema, check the definitions and applicability of the fields in the [order of 9 February 2009](https://www.legifrance.gouv.fr/loda/id/JORFTEXT000020237165/) and [Directive 1999/37/EC](https://eur-lex.europa.eu/legal-content/FR/TXT/?uri=CELEX:31999L0037). Both references still have to be consulted, as access to them was refused in the preparation environment.

**Test with the March 2015 catalogue.** Search for the public type CNIT `M10LEXVP000Y688`, tick both rows and open "Comparer les 2" (compare the 2). The comma and the full stop in the variants do not prove a mechanical difference. Swap the columns, then open and close the guide. Both rows stay in the chosen order and the status remains "Version à confirmer" (version to be confirmed).

The comparison suggests one check at a time, giving priority to the CNIT, then to the characters of the type, variant and version. Missing values never decide between candidates. Among this edition's 61 pairs with a shared CNIT, the [guide test](../test/registration_guide_test.dart) distinguishes three cases.

- 57 pairs have the same fuel codes in a different order. For 18 of them the power also differs. Ask which fuel each power figure corresponds to, without drawing a conclusion from the order of the codes alone.
- Three pairs differ in the punctuation of the type, variant and version.
- One pair has different alphanumeric characters in that field. Reread those characters with the seller.

## Reading the comparison

Differences follow the column order, right minus left. "Inverser les colonnes" (swap columns) changes this order in the open comparison without changing the selection. Power in kW, minimum mass in kg and the ch/t ratio (metric horsepower per tonne) are compared when both values are available. Consumption and emissions remain visible separately because schema v1 does not give the measurement cycles. Conversions are made before rounding for display.

To prepare questions for the manufacturer, see the [recall checking guide](RAPPELS.md).
