# Preparing a visit

**Before leaving**, ask the seller for the documents. If the connection may be unavailable, [prepare offline mode](HORS_LIGNE.md) and test reopening in the browser you will use on site. Start the files after this test. Reloading erases the input.

From "Mes dossiers" (my files), view the timeline of the selected car. Full dates are grouped by day. Years, months and missing dates are kept apart. The date seen never replaces the date of the event.

"Ajouter un entretien" (add a service entry) records the odometer reading and its unit, the date, the source and any odometer replacement. Reread and confirm the transcription after each change. A statement from the seller remains to be verified. Correct other facts from their section of the file.

Two identical dated entries can be grouped after confirmation to make reading easier. The grouping is visual and reversible. The originals stay separate. A correction, a deletion or closing the page resets this choice.

## Distinguishing service work

In "Ajouter un entretien", open "Opérations" (work done) and tick the work listed on the same document. If two separate documents mention different work, create two records. Leave the list empty if in doubt. The eight categories are optional. They specify neither the part replaced nor a service interval. Odometer replacement keeps its own switch.

The timeline and printable summary include the chosen categories. There is no free-form field for the garage, the reference or the contents of the invoice. An entry from the seller remains to be verified. A change requires confirming the transcription against the document again. Ticking an item of work is not enough to confirm the mileage.

### Test with two fictional invoices

1. In A, open "Préparer ma visite" (prepare my visit). Add an invoice dated `15/03/2024` at `65 000` km. Tick "Vidange" (oil change) and "Filtres" (filters), confirm, then save.
2. Add a second invoice with the same date and mileage and only "Freins" (brakes). Confirm and save. Check that the two lines stay separate, with no grouping suggested and no odometer conflict.
3. Edit the second line. Replace "Freins" with "Filtres" and "Vidange", then confirm again. The entries can now be grouped, whatever the order of the ticks. Undo the grouping.
4. Change the second line's source to "Vendeur" (seller). In "Questions", find the request for evidence. Review the summary and check that this line remains to be verified and that B is still empty.

## Entering a mileage

Use digits alone or groups of three separated by spaces. For example, enter `144000` or `144 000`. Non-breaking and narrow non-breaking spaces also work. Leave the field empty if the value is unknown. Zero is a distinct reading. The listing and service entries accept up to seven digits, the roadworthiness inspection up to nine.

**Fictional test** — in "Mes dossiers", paste `144 000,5` into "Kilométrage annoncé" (stated mileage). Check that the input stays visible with an error and that no value appears in the summary. Correct it to `144 000` after checking. In "Préparer ma visite", then "Questions", find the request to confirm the date and the reading. The summary and its printable preview include this request and show the stated value as excluded from calculations. Clearing the field removes the corresponding request.

## Dating a statement

In "Mes dossiers", enter the date of the listing or of the conversation with the seller if you know it. Otherwise leave the field empty. A full date places the statement on that day. A month or a year stays in "Sans date précise" (no precise date). The date alone creates no event.

This date shows when the mileage was stated. The date of the odometer reading may be different. Even when dated, the stated mileage stays out of the calculation. It is only [compared with earlier documented readings](#comparing-the-stated-mileage). The summary and PDF include its valid date and its source, without the free text of the version. An invalid or future date remains to be corrected in the field and appears as unknown elsewhere.

### Test with a fictional listing

1. In A, enter `144 000` km and `31/02/2024`. Check the error message. In "Préparer ma visite", the date remains unknown.
2. Replace the date with `02/2024`, then with `29/02/2024`. Check that only the second entry joins the facts for that day. In "Compteur" (odometer), the reading stays out of the calculation. In "Questions", find the request for evidence.
3. Choose "Vendeur" as the origin and review the summary. Check the date and origin. Then clear the date. The request for clarification returns, the mileage is kept and B stays independent.

## Reading the differences

"Compteur" compares two different days with documented readings in the same unit. Nothing is calculated between kilometres and miles. A disagreement on the same day is listed as a discrepancy, and none of that day's values is used in the comparison. The next reading is compared with the last reliable reading before that day, and the result cites both dates. Without an earlier reliable reading, nothing is compared. Identical values on one day count once. A statement alone, an odometer reading without a unit or a partial date does not contribute to the calculation.

A replacement, even if only stated, separates the series and neutralises its period. Without a date, all comparisons are suspended. For positive or zero differences, the indicative rate is rounded from the difference multiplied by 365.25 and divided by the number of days elapsed. A decrease calls for rereading the documents.

### Test with a day of conflicting readings

1. In A, add four reports seen with the unit km. Enter 150 000 on 04/05/2019, 160 000 and 165 000 on 04/05/2021, then 90 000 on 04/05/2023.
2. Open "Préparer ma visite", then "Questions". Check that two discrepancies appear: the different readings of 2021, and a 60,000 km decrease citing 04/05/2019 and 04/05/2023. Find both in "Relire la synthèse".
3. Add a service entry dated 01/06/2022 with the odometer replacement switched on. The decrease disappears, because the readings no longer belong to the same period. The 2021 discrepancy remains.

## Comparing the stated mileage

A stated mileage lower than a documented reading from an earlier day appears in "Questions" and in the summary as a discrepancy to clarify, with both values and their dates. If several earlier readings are higher, the highest one is cited. The wording asks for a check: a typing error or an odometer replacement can explain the gap.

The comparison needs a full statement date and a confirmed reading in kilometres, the unit of the stated mileage. With a missing or partial date, the app asks for the date instead. A reading in miles, a day of conflicting readings, a reading from the same day as the statement or a reading separated from it by an odometer replacement is not compared. The stated mileage still never contributes to a difference or a yearly rate.

### Test with a stated mileage that is too low

1. In A, add a report seen dated 04/05/2025 with 148 321 km. Enter `90 000` as "Kilométrage annoncé" and `01/06/2026` as the date of the statement.
2. Open "Préparer ma visite", then "Questions". Check that a discrepancy cites both values and both dates. The request for evidence of the stated mileage remains. In "Compteur", the stated value stays out of the calculation. Find the discrepancy in "Relire la synthèse".
3. Clear the date of the statement. The discrepancy disappears and the request to confirm the date appears. Enter the date again, then replace the mileage with `149 000`. No discrepancy appears.

## Checking the latest inspection

The criterion "CT favorable documenté avant déplacement" (favourable inspection documented before travelling) is optional. When it is disabled, the summary reports the result in the inspection report without assessing this personal choice. Regulatory validity remains to be checked.

1. In a fictional file, enable the criterion and add a favourable "PV consulté" (report seen) dated 12/04/2024. Leave the re-inspection unspecified.
2. Add an undated "Déclaration" (statement) with a re-inspection "À effectuer" (to be done). Check that the latest report stays visible and that the criterion changes to "À clarifier" (to be clarified). In "Questions", then in the summary, reread both sources. An undated stated unfavourable result calls for the same clarification.
3. Date the statement 12/04/2024. The request for the report after re-inspection must cite both sources. Then date the statement 10/04/2024. The favourable report is more recent and the criterion is met. The HistoVec request remains if the report is missing.
4. Remove the statement. Disable the criterion and correct the report's result to "Défavorable" (unfavourable). The summary gives the result and suggests asking what followed the inspection. It assumes no re-inspection.

## Preparing the questions

The "Questions" tab shows the discrepancies to clarify, the documents to ask for, then the documented facts. The lines change with the data. The message to the seller remains a generic draft to personalise. No question or file data is sent. Even with an associated record, check the variant against the documents.

## Finishing the visit

In file A or B, choose "Relire la synthèse" (review the summary). Compare each discrepancy with the supporting documents and correct the input before reopening the summary. An incomplete report can never rule out an accident. If a copy is needed, [check the preview and the local destination](SYNTHESE.md). Avoid synchronised locations.

On a shared device, erase the files and check that both are empty. Separately remove the copied draft from the clipboard and any saved documents. The offline copy contains the app and its public resources. Deleting it does not empty a file in progress.

### Fictional test

1. Record 144 000 km in A's listing. Check that file B is empty.
2. In A, add three reports seen with the unit km. Enter 121 400 on 12/03/2022, 147 200 on 11/03/2024 and 143 800 on 09/03/2026. Set the last one to "Favorable" and enable the inspection criterion.
3. Check the latest favourable result and a 3,400 km decrease with its two sources. The listing's reading stays out of the calculation. Without HistoVec, the request for the report is visible.
4. Correct the last odometer reading to 148 300 km. The difference becomes +1,100 km and the question about the decrease disappears. The HistoVec request remains.
5. Add a service entry confirmed by invoice on 09/03/2026 with 148 500 km. Both readings for that day stay visible with no assumed order. Remove this service entry to restore the previous calculation.

## Reviewing the administrative status

In "Relevés HistoVec" (HistoVec records), choose "Situation administrative" (administrative status). The observation date corresponds to the entry read. The date seen shows when you read the report. Leave any unknown date empty. Tick the confirmation only after rereading.

"Questions" and the summary compare confirmed entries with the same observation day. If they differ, reread the reports with the seller. Each day stays separate, even if the reports were seen together. An incomplete or unconfirmed entry calls for a separate check.

If the latest dated, confirmed and completed observation shows a lien or a transfer block, ask for an up-to-date status. A different later observation leaves the earlier ones visible. The app infers neither the lifting of a measure nor whether the car can be sold.

### Test with two fictional entries

1. In A, add "Opposition mentionnée" (transfer block mentioned), then "Aucun gage ni opposition signalé" (no lien or transfer block reported) for 05/04/2024. Use 08/04/2024 and 06/04/2024 as the dates seen. Confirm each transcription.
2. Open "Préparer ma visite", then "Questions". Check that both entries and their dates appear in a single discrepancy. Return to the file and find this discrepancy in "Relire la synthèse".
3. Correct the date of the second observation to 04/04/2024, confirm again and reopen the summary. The discrepancy disappears. The latest observation mentions a transfer block, so the request for an update appears.
4. Check that file B is still empty. Enter no link or identifier.

## Comparing the numbers of owners

In "Mes dossiers", open A's HistoVec records and choose "Nombre de propriétaires indiqué" (stated number of owners). Copy only the explicit figure in the report. Changes of registered keeper remain separate events. The app does not add them up.

Two different confirmed numbers for the same observation day call for a check. The date seen never replaces the observation date. If the number or date is missing, the request for clarification stays separate from the discrepancies. Observations from different days cannot be used to infer the current number.

### Test with two fictional records

1. Add a record showing 2 owners on 05/04/2024, seen on 08/04/2024. Confirm the transcription. Add and confirm a second record showing 3 owners for the same observation, seen on 06/04/2024.
2. Open "Préparer ma visite", then "Questions". Check that a single discrepancy cites both numbers and the dates. In "Relire la synthèse", find the same discrepancy and the request for the latest inspection report if it is missing.
3. Replace 3 with 2 and save without confirming. The discrepancy disappears and a request to reread appears. Then confirm the correction. Only this request disappears.
4. Check that B is still empty. Use only this test's fictional values, with no real report or personal link.

## Reviewing a partially confirmed report

A HistoVec confirmation applies to a single transcription. In "Questions" and the summary, each unconfirmed entry appears in "À demander" (to ask for) with the reminder "Transcription à vérifier" (transcription to be checked). Reread it in the report before ticking the confirmation. Leave an unknown date empty. The date seen replaces neither the report date nor the event date.

The file asks for the report until at least one transcription is confirmed. For an accident subject to supervised repair, the request for repair documents appears after the entry is confirmed. This review certifies neither the contents of the report nor the vehicle's condition. A partial history cannot rule out an accident.

### Test with a fictional accident

1. In A, open "Relevés HistoVec". Add "Consultation du rapport" (report viewing) with the report date 08/04/2024, confirm and save.
2. Add "Sinistre à réparation contrôlée" (accident subject to supervised repair) dated 05/04/2024, seen on 08/04/2024. Save without confirming. In "Préparer ma visite", then "Questions", check that the reminder cites both dates. Find it in the summary. Only the viewing is documented.
3. Confirm the accident transcription. Reopen the summary and find the request for repair documents in place of the reminder.
4. Correct the event date to 04/04/2024 without confirming again. The reminder returns with the new date. Delete the entry and check that the viewing remains documented and that B is empty. No real report or sharing link is needed.
