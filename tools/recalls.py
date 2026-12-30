"""Import RappelConso car notices into the bundled recall edition, or check it.

Without an option, checks the bundled file offline. An import reads a JSON export
already downloaded (--export) or downloads it (--download). It replaces the file
only once every check has passed. Messages give rules and counts, never the text
of a notice, because the export contains ranges of individual identifiers.
"""
import argparse
import hashlib
import json
import os
import re
import urllib.request
from collections import Counter
from datetime import date, datetime, timezone
from pathlib import Path
from urllib.parse import urlsplit

from compare_recalls import DATE, MONTHS, VIN, WRITTEN, YEAR, approvals, full_dates

OUT = Path(__file__).resolve().parents[1] / "assets/recalls.json"
SOURCE = ("https://data.economie.gouv.fr/api/explore/v2.1/catalog/datasets/rappelconso-v2-gtin-espaces"
          "/exports/json?where=sous_categorie_produit%3D%22automobiles%2C%20motos%2C%20scooters%22")
SCOPE = "automobiles, motos, scooters"
FIELDS = "reference published make model risk approvals periods url".split()
HEADER = {
    "schema": 1,
    "source": "rappelconso-v2",
    "credit": "DGCCRF, RappelConso V2",
    "licence": "Licence Ouverte 2.0",
    "notice": "https://www.data.gouv.fr/datasets/rappelconso-v2-rappels-de-produits",
    "fields": FIELDS,
}
# Columns of the export that are read. All the others are ignored.
COLUMNS = ("numero_fiche date_publication sous_categorie_produit marque_produit libelle risques_encourus "
           "informations_complementaires identification_produits lien_vers_la_fiche_rappel").split()
RISKS = {"blessures", "incendie", "environnement", "brûlures", "choc électrique", "sécurité"}
REFERENCE = re.compile(r"[A-Z0-9]{2,5}/[0-9]{4,6}/[0-9]{2}")
URL = re.compile(r"https://rappel\.conso\.gouv\.fr/fiche-rappel/[0-9]+/rapex")
# A whole VIN, a long part of one, or a French licence plate.
IDENTIFIER = re.compile(VIN.pattern + r"|\b(?=[a-z]*[0-9])(?=[0-9]*[a-z])[a-z0-9]{11,}\b"
                        r"|\b[a-z]{2}-[0-9]{3}-[a-z]{2}\b", re.I)
# Directive or regulation, sometimes prefixed for national approvals (ks07/46).
KIND = re.compile(r"[a-z]{0,3}\d{2,4}/\d{2,4}")
# More notices than this disappearing at once looks like a truncated export.
MAX_WITHDRAWN = 10

DAY = "(?:" + "|".join(re.sub(r"\((?!\?)", "(?:", p.pattern) for p in (DATE, WRITTEN)) + ")"
RANGE = re.compile(rf"({DAY})\s*(?:-|–|—|\bto\b|\bau\b)\s*({DAY})"
                   rf"|\b(?:between|entre)\s+({DAY})\s+(?:and|et)\s+({DAY})", re.I)
MONTH = re.compile(r"\b(?:" + "|".join(MONTHS) + r")\b", re.I)


def reject(errors):
    if errors:
        raise ValueError("recalls · blocked · " + " · ".join(
            f"{rule}={count}" for rule, count in sorted(errors.items())))


def periods(text):
    """Production ranges, or nothing if they do not explain every date in the text."""
    text = VIN.sub(" ", text or "")
    found = []
    for match in RANGE.finditer(text):
        first, last = (full_dates(day) for day in match.groups() if day)
        if not first or not last or min(first) > min(last):
            return []
        found.append([min(first).isoformat(), min(last).isoformat()])
    rest = RANGE.sub(" ", text)
    return [] if YEAR.search(rest) or MONTH.search(rest) else found


def is_day(value):
    try:
        return isinstance(value, str) and date.fromisoformat(value).isoformat() == value
    except ValueError:
        return False


def clean(value):
    return " ".join(value.split()) if isinstance(value, str) else ""


def convert(notice):
    return [
        clean(notice["numero_fiche"]).upper(),
        clean(notice["date_publication"])[:10],
        clean(notice["marque_produit"]),
        # The short label, because the long one carries VIN ranges and free text.
        clean(notice["libelle"]),
        clean(notice["risques_encourus"]),
        [f"e{country}*{kind}*{number}"
         for country, kind, number in sorted(approvals(notice["informations_complementaires"]))
         if KIND.fullmatch(kind)],
        periods(" ".join(notice["identification_produits"] or []).replace("$", " ")),
        notice["lien_vers_la_fiche_rappel"],
    ]


def digest(edition):
    content = {key: value for key, value in edition.items() if key != "sha256"}
    return hashlib.sha256(json.dumps(content, ensure_ascii=False, sort_keys=True,
                                     separators=(",", ":")).encode()).hexdigest()


def check(edition):
    """Validate a whole edition and describe it with totals only."""
    if not isinstance(edition, dict) or edition.get("schema") != HEADER["schema"]:
        reject({"schema": 1})
    if edition.get("sha256") != digest(edition):
        reject({"checksum": 1})
    errors, missing = Counter(), Counter()
    for key, value in HEADER.items():
        errors["header"] += edition.get(key) != value
    errors["retrieved"] += not is_day(edition.get("retrieved"))
    rows = edition.get("notices")
    if not isinstance(rows, list) or not rows:
        reject({"empty_edition": 1})
    for row in rows:
        if not isinstance(row, list) or len(row) != len(FIELDS):
            errors["structure"] += 1
            continue
        reference, published, make, model, risk, types, spans, url = row
        errors["reference"] += not (isinstance(reference, str) and REFERENCE.fullmatch(reference))
        errors["published"] += not is_day(published)
        errors["model"] += not model
        errors["risk"] += not risk or not set(risk.split("|")) <= RISKS
        errors["url"] += not (isinstance(url, str) and URL.fullmatch(url))
        errors["identifier"] += bool(IDENTIFIER.search(json.dumps(row, ensure_ascii=False)))
        for key, value in (("make", make), ("approvals", types), ("periods", spans)):
            missing[key] += not value
    references = [row[0] for row in rows if isinstance(row, list) and row]
    errors["repeated_reference"] += len(references) - len(set(references))
    errors["order"] += references != sorted(references)
    reject({rule: count for rule, count in errors.items() if count})
    return {
        "retrieved": edition["retrieved"],
        "notices": len(rows),
        "first": min(row[1] for row in rows),
        "last": max(row[1] for row in rows),
        "missing": dict(missing),
        "approvals_and_periods": sum(bool(row[5] and row[6]) for row in rows),
        "sha256": edition["sha256"],
    }


def build(raw, retrieved):
    try:
        notices = json.loads(raw)
    except (ValueError, RecursionError):
        notices = None
    if not isinstance(notices, list) or not notices:
        reject({"empty_or_unreadable_export": 1})
    errors, rows = Counter(), {}
    for notice in notices:
        if (not isinstance(notice, dict) or any(key not in notice for key in COLUMNS)
                or not isinstance(notice["informations_complementaires"], (str, type(None)))
                or not isinstance(notice["identification_produits"], (list, type(None)))):
            errors["structure"] += 1
            continue
        errors["scope"] += notice["sous_categorie_produit"] != SCOPE
        row = convert(notice)
        # Nothing says which of two versions is right, so neither is chosen.
        errors["conflicting_duplicate"] += rows.setdefault(row[0], row) != row
    reject({rule: count for rule, count in errors.items() if count})
    edition = {**HEADER, "retrieved": retrieved,
               "export_sha256": hashlib.sha256(raw).hexdigest(),
               "notices": [rows[key] for key in sorted(rows)]}
    edition["sha256"] = digest(edition)
    check(edition)
    return edition


def render(edition):
    """One line per notice, so that a review shows what changed."""
    def dump(value):
        return json.dumps(value, ensure_ascii=False, separators=(",", ":"))
    header = "".join(f"{dump(key)}:{dump(value)},\n" for key, value in edition.items() if key != "notices")
    return "{" + header + '"notices":[\n' + ",\n".join(map(dump, edition["notices"])) + "\n]}\n"


def parse(content):
    try:
        edition = json.loads(content)
    except (ValueError, RecursionError):
        reject({"unreadable_edition": 1})
    check(edition)
    return edition


def read(path):
    return parse(path.read_bytes())


def compare(old, new):
    before, after = ({row[0]: row for row in edition["notices"]} for edition in (old, new))
    return {
        "added": sorted(after.keys() - before.keys()),
        "corrected": {key: [name for name, a, b in zip(FIELDS, before[key], after[key]) if a != b]
                      for key in sorted(before.keys() & after.keys()) if before[key] != after[key]},
        "withdrawn": sorted(before.keys() - after.keys()),
    }


def update(path, raw, retrieved, allow_withdrawals=False, replace=os.replace):
    edition = build(raw, retrieved)
    changes = None
    if path.exists():
        current = read(path)
        if retrieved < current["retrieved"]:
            reject({"older_than_current": 1})
        changes = compare(current, edition)
        if len(changes["withdrawn"]) > MAX_WITHDRAWN and not allow_withdrawals:
            reject({"withdrawn": len(changes["withdrawn"])})
    partial = path.with_suffix(".partial")
    try:
        partial.write_text(render(edition), encoding="utf-8")
        read(partial)
        replace(partial, path)
    finally:
        partial.unlink(missing_ok=True)
    return {**check(edition), "changes": changes}


def download():
    with urllib.request.urlopen(SOURCE, timeout=120) as response:
        if urlsplit(response.url).hostname != urlsplit(SOURCE).hostname:
            reject({"redirected_download": 1})
        return response.read()


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    mode = cli.add_mutually_exclusive_group()
    mode.add_argument("--export", type=Path, help="JSON export kept outside the repository")
    mode.add_argument("--download", action="store_true", help="download today's export")
    cli.add_argument("--retrieved", help="day the export was downloaded, as YYYY-MM-DD")
    cli.add_argument("--allow-withdrawals", action="store_true",
                     help=f"accept more than {MAX_WITHDRAWN} withdrawn notices, after checking them")
    args = cli.parse_args()
    if bool(args.export) != bool(args.retrieved):
        cli.error("--export and --retrieved go together")
    if args.export or args.download:
        report = update(OUT, args.export.read_bytes() if args.export else download(),
                        args.retrieved or datetime.now(timezone.utc).date().isoformat(),
                        args.allow_withdrawals)
    else:
        report = check(read(OUT))
    print(json.dumps(report, ensure_ascii=False, indent=2))
