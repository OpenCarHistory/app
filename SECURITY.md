# Security policy

This policy covers security problems and any leak of personal data, such as a value typed in the app that ends up in a request, an address or a log, or in browser storage beyond the [saved car files](docs/DOSSIERS_ENREGISTRES.md).

## Do not report it in public

Post nothing in a public issue, discussion or pull request, not even to ask for a private contact. Stop reproducing the problem and close the browser profile you used.

## Report it privately

1. Open [GitHub private reporting](https://github.com/OpenCarHistory/app/security/advisories/new). It works only if GitHub shows a report form there. **When checked on 27 December 2026, this feature was disabled.**
2. If there is no form, use a private channel that you have already established and verified with the maintainer.
3. If you have neither, wait until the form is available or the maintainer confirms a private contact. The project does not publish a security email address. Never make the details public to get a reply.

## What to include

State only the revision, browser, data category, action, surface affected and a minimal reproduction with fictional values. Attach no real VIN, licence plate, document, sharing link, token, screenshot or raw log.

## What to expect

The maintainer coordinates the fix and the removal of anything exposed. No response time is promised. Fixes go to `main`.

The [privacy page](docs/CONFIDENTIALITE.md#if-a-leak-is-suspected) describes the data flows, their limits and the steps to follow if a leak is suspected.
