"""Rebuild the public snapshot from the original ADEME archive, or check it."""
import argparse
from collections import Counter
import math
import re
import csv
import hashlib
import io
import json
from pathlib import Path
import urllib.request
import zipfile

SOURCE = ("https://static.data.gouv.fr/resources/emissions-de-co2-et-de-polluants-"
          "des-vehicules-commercialises-en-france/20151015-121340/"
          "fic_etiq_edition_40-mars-2015.zip")
DIGEST = "ffd87cbcb91392e4892bb514414234bfe4ddd83c52302e12f3434110ddcd315f"
# The rank is the identifier within this frozen edition (schema v1).
JSON_DIGEST = "f390fb0b4ee60872915341a000a532ac32b6232c38476f72ab54b3343214043d"
OUT = Path(__file__).resolve().parents[1] / 'assets/ademe.json'
FIELDS = "lib_mrq_doss dscom cnit energ puiss_max masse_ordma_min masse_ordma_max conso_mixte co2_mixte typ_boite_nb_rapp tvv".split()


EDITION = "ademe/2015-03"
# Codes observed in this edition, without interpreting them.
ENERGIES = set("GO ES EH GH EE GN EL ES/GN GN/ES ES/GP GP/ES FE GL".split())
UNITS = {4: "kW", 5: "kg", 6: "kg", 7: "L/100 km", 8: "g/km"}
DECIMAL = re.compile(r"[0-9]+(?:[.,][0-9]+)?")


def reject(edition, errors):
    if errors:
        raise ValueError(f"{edition} · blocked · " + " · ".join(
            f"{rule}={count}" for rule, count in sorted(errors.items())))


def audit(rows, edition, energies):
    """Contract v1. Rates always apply to the rows of a single edition."""
    if not isinstance(rows, list) or not rows:
        reject(edition, {"empty_or_invalid_array": 1})
    errors, warnings, missing, codes = Counter(), Counter(), Counter(), Counter()
    for row in rows:
        if (not isinstance(row, list) or len(row) != len(FIELDS)
                or not all(isinstance(value, str) for value in row)):
            errors["row_structure"] += 1
            continue
        for index, value in enumerate(row):
            if not value.strip():
                missing[FIELDS[index]] += 1
                if index < 3:
                    errors[f"required.{FIELDS[index]}"] += 1
        codes[row[2]] += 1
        if row[3] and row[3] not in energies:
            warnings["unlisted_fuel"] += 1
        values = {}
        for index, unit in UNITS.items():
            raw = row[index]
            if not raw.strip():
                continue
            field = FIELDS[index]
            if not DECIMAL.fullmatch(raw):
                rule = "unexpected_unit" if re.search(r"^[0-9]+(?:[.,][0-9]+)?\s*[a-zA-Z%°]", raw) else "decimal"
                errors[f"{rule}.{field}.{unit}"] += 1
                continue
            number = float(raw.replace(",", "."))
            if not math.isfinite(number):
                errors[f"non_finite.{field}"] += 1
            elif index in (5, 6) and number == 0:
                errors[f"zero_mass.{field}"] += 1
            else:
                values[index] = number
        if 5 in values and 6 in values and values[5] > values[6]:
            errors["inverted_masses"] += 1
    unexpected = sum(n for rule, n in errors.items() if rule.startswith("unexpected_unit."))
    if unexpected:
        errors["unexpected_units"] = unexpected
    reject(edition, errors)
    return {
        "edition": edition,
        "rows": len(rows),
        "distinct_cnit": len(codes),
        "shared_cnit": sum(n > 1 for n in codes.values()),
        "rows_beyond_first_cnit": len(rows) - len(codes),
        "unexpected_units": unexpected,
        "warnings": dict(warnings),
        "missing": {key: {"count": missing[key],
                           "percentage": round(100 * missing[key] / len(rows), 4)}
                     for key in FIELDS},
    }


def check(rows):
    report = audit(rows, EDITION, ENERGIES)
    for rule, expected in (("rows", 20880), ("distinct_cnit", 20819)):
        if report[rule] != expected:
            reject(EDITION, {f"{rule}.expected_{expected}": report[rule]})
    return report


def check_snapshot(content):
    if hashlib.sha256(content).hexdigest() != JSON_DIGEST:
        reject(EDITION, {"json_checksum": 1})


def transform(raw):
    if hashlib.sha256(raw).hexdigest() != DIGEST:
        reject(EDITION, {"archive_checksum": 1})
    with zipfile.ZipFile(io.BytesIO(raw)) as archive:
        content = archive.read('fic_etiq_edition_40-mars-2015.csv').decode('cp1252')
    data = csv.DictReader(io.StringIO(content), delimiter=';')
    headers = data.fieldnames or []
    invalid = sum(headers.count(key) != 1 for key in FIELDS)
    if invalid:
        reject(EDITION, {"missing_or_repeated_headers": invalid})
    rows = [[r[key].strip() if r[key] is not None else None for key in FIELDS]
            for r in data]
    check(rows)
    return rows


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    mode = cli.add_mutually_exclusive_group()
    mode.add_argument('--archive', type=Path)
    mode.add_argument('--download', action='store_true')
    args = cli.parse_args()
    if args.archive or args.download:
        if args.archive:
            raw = args.archive.read_bytes()
        else:
            with urllib.request.urlopen(SOURCE, timeout=60) as response:
                raw = response.read()
        rows = transform(raw)
        content = (json.dumps(rows, ensure_ascii=False, separators=(',', ':')) + '\n').encode('utf8')
        report = check(rows)
        check_snapshot(content)
        OUT.write_bytes(content)
    else:
        content = OUT.read_bytes()
        try:
            rows = json.loads(content)
        except (ValueError, RecursionError):
            reject(EDITION, {"invalid_json": 1})
        report = check(rows)
        check_snapshot(content)
    print(json.dumps(report, ensure_ascii=False))
