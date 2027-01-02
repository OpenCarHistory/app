# Contributing to OpenCarHistory

Bug reports, ideas, data sources and pull requests are welcome. [AGENTS.md](AGENTS.md) holds the project rules, for people and coding agents alike.

## Synthetic data only

This repository is public. Never put a real VIN, licence plate, HistoVec sharing link, invoice, inspection report, name or contact detail in an issue, discussion, commit, pull request, test, log or screenshot. This includes your own car. Redacting a real document is not enough, make up an example instead.

If a problem only shows up with a real document, reproduce it with fictional values. If it may expose personal data or is a security problem, stop and follow [SECURITY.md](SECURITY.md) instead of opening an issue.

## Language

- **English** for issues, commits, pull requests, documentation, code comments and script messages.
- **French** for everything the app displays. In English text, quote interface labels as they appear on screen, for example "Mes dossiers".

## Open an issue

Search the existing issues first, then choose the bug, feature or data source form. For a large change, wait for an answer before writing code. Issues labelled `ready` can be started. `blocked` and `needs owner` cannot yet.

A new data source must document its scope, version, licence and update method. See the [register of sources](docs/SOURCES.md).

## Set up

You need Flutter 3.50.4, Python 3, Git, curl and xz. On Linux x86_64, run this from the repository root. It downloads Flutter to your cache folder.

```bash
bash tools/setup.sh
```

On macOS, or with Flutter 3.50.4 already on your `PATH`, run `flutter pub get` instead. To start the app, run `flutter run -d chrome`.

## Make the change

- Keep the change to one issue and add or update its tests.
- Keep the app usable on a small screen.
- Do not require a subscription, paid key, billed AI call, advertising, telemetry or permanent server.
- Keep personal data on the device. Never present missing information as proof that no accident occurred.
- Keep `pubspec.lock` and do not commit `build/`.

## Check

```bash
bash tools/check.sh
```

This checks the catalogue, formatting, analysis, tests and Web build. It stops at the first failure. GitHub runs the same command on each pull request.

If you change what the app stores, sends, copies or prints, also follow the [privacy review checklist](docs/CONFIDENTIALITE.md#reproducible-review-checklist). `tools/check.sh` does not run the browser scripts. On Linux x86-64, run `bash tools/setup_browser.sh` once, then `bash tools/check_browser.sh`. The pull request's `verify` check [runs them too](docs/LIVRAISON.md#browser-checks-in-verify).

## Open a pull request

Work on a branch or a fork, then open a pull request against `main`. Fill in the template: the linked issue, the checks you ran and every failure, including one that already happens on `main`. The maintainer reviews and merges. Merging does not publish the site.

## Licence of your contribution

By submitting a contribution, you agree to license it under `AGPL-3.0-only` with the [app store permission](APP_STORE_PERMISSION.md), like the [rest of the project](README.md#licences). You keep the copyright on your work.

- Only submit work that you have the right to license this way. If you wrote it for an employer or a client, check first that they allow it.
- If part of it comes from someone else, such as code, an icon or a font, give its source and licence in the pull request and keep its notices. Do not submit it if it has no licence or if its licence is not compatible with the AGPL. Code under the GPL or AGPL from another project also needs its authors' agreement to the app store permission, so ask before you use it.
- Data keeps the licence of its provider and is recorded in the [register of sources](docs/SOURCES.md).
