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
# Publish only the listed files. Anything else in the folder, such as a private document, stays out.
files=()
while IFS= read -r f || [[ -n "$f" ]]; do
  [[ -f "$f" && ! -L "$f" ]] || { echo "Missing file or symbolic link: $f" >&2; exit 1; }
  files+=("$f")
done < tools/published_files.txt
if gh api "repos/$target" --silent 2>/dev/null; then
  echo "$url already exists. Nothing changed." >&2
  exit 1
fi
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
