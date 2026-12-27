# Reviewing a purchase summary

1. Optionally, tick one or two versions in the catalogue. In "Mes dossiers" (my files), select car A or B, then "Associer une fiche" (associate a record). Choose the variant to examine. Ticking a record alone changes no file.
2. Review the inspections and add the useful facts. Choose "Relire la synthèse" (review the summary). The date is that of preparation on the device. The association indicates a hypothesis about the version. The catalogue gives the type's specifications and its edition, without dating this vehicle.
3. Start with the discrepancies and the documents to ask for. Documented readings are separated from statements. Entries without a definite day stay at the end of each group. Calculations state the two readings and their sources. A decrease calls for a check. The authenticity of documents, the validity of the inspection and the absence of accidents are never certified.
4. Return to the file to correct a reading, change the record or remove it. Reopen the summary to recalculate it. The remove button leaves the comparison selection intact. Erasing a file also removes its associated record.

The summary is an in-memory snapshot. It includes no alias, listing text, identifier, private link or original document. Dates, numeric values and documented entries may still be sensitive. Reread all of it before showing this view to anyone else.

## Recognising the chosen row

The selection and the file show the same catalogue markers. Compare the CNIT, variant, fuel, power and gearbox code when they are provided. The row reference is the position in this edition's catalogue, starting at 1. It distinguishes two similar entries without identifying an individual car. It cannot be used to follow a version between editions.

The CNIT may be shared. Two fuel codes displayed in a different order do not prove a mechanical difference. If in doubt, keep the ticked records and cancel the choice. The summary and printed document exclude the CNIT, technical variant and row reference.

## Local test

With no associated record, check that the version remains to be confirmed. Then choose a record and check the source, power and edition. In A, add two fictional reports dated 09/03/2024 and 09/03/2026 at 147,200 and 143,800 km. Check the 3,400 km decrease and the HistoVec request. Correct to 148,300 km, reopen and find +1,100 km without the question about the decrease. The request for the report remains. B stays independent.

To test an ambiguous choice, search for the public type `M10ALFVP000K441` and tick its two rows. Open "Mes dossiers", then "Associer une fiche". Both options have the same commercial name, variant and power. Select the "GP/ES" row and find this code in A. Choose "Changer de fiche" (change record), then "Annuler" (cancel). Check that the row stays the same, then choose "ES/GP". Check that B is still empty and that both catalogue selections are intact.

## Saving locally

The summary's print icon opens a confirmation. "Annuler" prepares no document. "Ouvrir l’impression" (open the print dialog) passes the filtered view to the browser's dialog. Choose "Save as PDF", a generic name such as `OpenCarHistory.pdf` and a local folder that is not synchronised. Turn off the headers and footers added by the browser. Check the preview and properties before passing the file on.

The suggested title remains OpenCarHistory. The final name, print options, dates and properties added by the system depend on the browser and the destination. The app does not know whether the copy was saved. If no dialog opens, return to the viewable summary. If local PDF is unavailable, do not choose a remote printer. Erasing the file in the app deletes neither the saved document nor any copy managed by the system.

The browser composes a temporary table from the same summary. No font or PDF service is downloaded. The date, version and history caveat are repeated in the table header. Page breaks and header repetition need checking in the browser used. The table is removed when printing ends, when the view closes or on leaving the page.

After compilation, run `python3 tools/check_print.py` with Chromium, Playwright for Python 1.62 and pypdf 6.21.4. The test produces two synthetic PDFs in memory and checks pagination, text, title, the absence of an author and of a private marker, removal of the table and the absence of requests. It simulates the print command. Complete the test on a phone by checking cancellation and the system's local options.
