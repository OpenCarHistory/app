#!/usr/bin/env bash
# Run explicitly from a fresh source archive. Never overwrites an existing branch.
set -euo pipefail
cd "$(dirname "$0")/.."
export GH_HOST=github.com
owner="${1:-}"
repo="${2:-opencarhistory}"
if [[ ! "$owner" =~ ^[A-Za-z0-9-]+$ || ! "$repo" =~ ^[a-zA-Z0-9_-]+$ ]]; then
  echo "Usage: bash tools/publish.sh ACCOUNT [REPOSITORY]" >&2
  exit 2
fi
command -v gh >/dev/null || { echo "Install GitHub CLI (gh)." >&2; exit 1; }
command -v git >/dev/null
login=$(gh api user --jq .login)
[[ "$login" == "$owner" ]] || { echo "The active GitHub account differs from the one requested." >&2; exit 1; }
target="$owner/$repo"
url="https://github.com/$target"
if [[ -e .git ]] || git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Use a freshly unpacked folder outside any Git repository." >&2
  exit 1
fi
check_source() {
  [[ -f "$1" && ! -L "$1" ]] || { echo "Missing file or symbolic link: $1" >&2; exit 1; }
}
# Refuse to publish new local files, including untracked documents.
files=(.gitignore .github/workflows/pages.yml AGENTS.md LICENSE README.md assets/ademe.json docs/SETUP.md lib/car.dart lib/main.dart pubspec.lock pubspec.yaml test/car_test.dart test/seller_request_test.dart tools/catalog.py tools/setup.sh tools/check.sh tools/publish.sh web/flutter_bootstrap.js web/index.html)
files+=(tools/test_catalog.py tools/test_workflow.py tools/test_templates.py)
files+=(CONTRIBUTING.md SECURITY.md docs/CONFIDENTIALITE.md docs/SOURCES.md .github/pull_request_template.md .github/ISSUE_TEMPLATE/config.yml .github/ISSUE_TEMPLATE/1-bug.yml .github/ISSUE_TEMPLATE/2-feature.yml .github/ISSUE_TEMPLATE/3-data-source.yml)
for f in "${files[@]}"; do
  check_source "$f"
done
for f in lib/confirmation.dart lib/purchase.dart test/purchase_test.dart lib/observation_date.dart lib/inspection.dart lib/inspection_ui.dart test/inspection_test.dart; do
  check_source "$f"
  files+=("$f")
done
for f in web/manifest.webmanifest web/icons/icon-180.png web/icons/icon-192.png web/icons/icon-512.png docs/ICONE.svg docs/INSTALLATION_WEB.md tools/check_install.py; do
  check_source "$f"
  files+=("$f")
done
for f in docs/LIVRAISON.md tools/retire_worker.js tools/notices.py tools/test_notices.py tools/engine.py tools/test_engine.py tools/licences/emscripten.txt tools/licences/musl.txt docs/LICENCES.md web/offline.js tools/worker.js tools/offline.py tools/check_offline.py lib/offline.dart lib/offline_web.dart lib/offline_stub.dart test/offline_test.dart docs/HORS_LIGNE.md; do
  check_source "$f"
  files+=("$f")
done
for f in web/print.js lib/print_button.dart lib/print_web.dart lib/print_stub.dart test/print_test.dart tools/check_print.py lib/summary.dart lib/summary_ui.dart test/summary_test.dart docs/SYNTHESE.md lib/checklist.dart lib/checklist_ui.dart test/checklist_test.dart lib/mileage.dart lib/mileage_ui.dart test/mileage_test.dart lib/timeline.dart lib/timeline_ui.dart lib/service_form.dart test/timeline_test.dart docs/VISITE.md; do
  check_source "$f"
  files+=("$f")
done
for f in lib/history.dart lib/history_ui.dart lib/observation_date.dart test/history_test.dart; do
  check_source "$f"
  files+=("$f")
done
for f in assets/ademe-2014-03.json docs/RAPPELS.md lib/recalls.dart test/recalls_test.dart docs/RECHERCHE.md lib/filters.dart test/filters_test.dart lib/public_page.dart lib/public_link.dart lib/public_link_web.dart lib/public_link_stub.dart test/public_link_test.dart; do
  [[ -f "$f" && ! -L "$f" ]] || exit 1
  files+=("$f")
done
for f in assets/recalls.json lib/recall_edition.dart test/recall_edition_test.dart tools/recalls.py tools/test_recalls.py tools/compare_recalls.py; do
  check_source "$f"
  files+=("$f")
done
for f in docs/LECTURE_PDF.md tools/pdf/bench.py tools/pdf/probe.mjs; do
  [[ -f "$f" && ! -L "$f" ]] || exit 1
  files+=("$f")
done
for f in lib/registration_guide.dart test/registration_guide_test.dart; do
  [[ -f "$f" && ! -L "$f" ]] || exit 1
  files+=("$f")
done
if gh api "repos/$target" --silent 2>/dev/null; then
  echo "$url already exists. Nothing changed." >&2
  exit 1
fi
for f in lib/identifiers.dart test/identifiers_test.dart tools/check_identifiers.py docs/IDENTIFIANTS.md; do
  check_source "$f"
  files+=("$f")
done
echo "Creating the public repository $target and enabling GitHub Pages. The site is not published yet."
id=$(gh api user --jq .id)
git init -q -b main
git add -- "${files[@]}"
git -c user.name="$login" -c user.email="$id+$login@users.noreply.github.com" commit -qm "Initialise the Flutter comparison tool and ADEME data"
gh repo create "$target" --public --description "Local car comparison tool built with Flutter Web, based on ADEME open data."
git remote add origin "$url.git"
git -c credential.helper= -c 'credential.https://github.com.helper=!gh auth git-credential' push -u origin main
if ! gh api --method POST "repos/$target/pages" -f build_type=workflow --silent; then
  echo "Code pushed, but GitHub Pages is not enabled and the site is not online." >&2
  echo "In $url/settings/pages choose GitHub Actions as the source, then publish as described in docs/SETUP.md." >&2
  exit 1
fi
echo "Code pushed and GitHub Pages enabled. The site is not online yet."
echo "To publish: open $url/actions/workflows/pages.yml, then Run workflow on main."
echo "To roll back: revert the faulty changes on main through a pull request, then run the workflow again. See docs/LIVRAISON.md."
