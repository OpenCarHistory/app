"""Rebuild the public snapshots from the original ADEME archives, or check them.

Without an option, check every bundled edition offline. One aggregated report per edition.
"""
import argparse
from collections import Counter
import csv
from dataclasses import dataclass
from decimal import Decimal
import hashlib
import io
import json
import math
import os
from pathlib import Path
import re
import struct
import urllib.request
import zipfile

ASSETS = Path(__file__).resolve().parents[1] / "assets"
PAGE = ("https://www.data.gouv.fr/datasets/"
        "emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france")
FILES = ("https://static.data.gouv.fr/resources/"
         "emissions-de-co2-et-de-polluants-des-vehicules-commercialises-en-france/")
LICENCE = "Licence Ouverte 1.0"
LICENCE_URL = "https://www.etalab.gouv.fr/wp-content/uploads/2014/05/Licence_Ouverte.pdf"
# Schema v1, named after the columns of March 2015. Each edition maps its own columns to it.
FIELDS = tuple("lib_mrq_doss dscom cnit energ puiss_max masse_ordma_min masse_ordma_max "
               "conso_mixte co2_mixte typ_boite_nb_rapp tvv".split())
UNITS = {4: "kW", 5: "kg", 6: "kg", 7: "L/100 km", 8: "g/km"}
DECIMAL = re.compile(r"[0-9]+(?:[.,][0-9]+)?")


@dataclass(frozen=True)
class Edition:
    """Everything frozen for one edition. The rank of a row is its identifier."""
    id: str
    title: str
    date: str
    source: str
    digest: str
    member: str
    columns: tuple
    rows: int
    distinct_cnit: int
    # Codes observed in this edition, without interpreting them.
    energies: frozenset
    out: Path
    json_digest: str
    encoding: str = "cp1252"
    # The decimals went through single precision before the export.
    single_precision: bool = False

    @property
    def credit(self):
        changes = "Eleven fields extracted, leading and trailing spaces removed"
        if self.single_precision:
            changes += ", rounding noise removed from decimals"
        return f'Source: ADEME, "{self.title}", {self.date}, {LICENCE}. {changes}.'


TITLE = "Emissions de CO2 et de polluants des véhicules commercialisés en France"
MARCH_2015 = Edition(
    id="ademe/2015-03",
    title=TITLE,
    date="edition 40, March 2015",
    source=FILES + "20151015-121340/fic_etiq_edition_40-mars-2015.zip",
    digest="ffd87cbcb91392e4892bb514414234bfe4ddd83c52302e12f3434110ddcd315f",
    member="fic_etiq_edition_40-mars-2015.csv",
    columns=FIELDS,
    rows=20880,
    distinct_cnit=20819,
    energies=frozenset("GO ES EH GH EE GN EL ES/GN GN/ES ES/GP GP/ES FE GL".split()),
    out=ASSETS / "ademe.json",
    json_digest="f390fb0b4ee60872915341a000a532ac32b6232c38476f72ab54b3343214043d",
)
MARCH_2014 = Edition(
    id="ademe/2014-03",
    title=TITLE,
    date="March 2014",
    source=FILES + ("da84abee-6038-43ea-b316-cdaea2514f66/20140707-092807/"
                    "carlab-mars-2014-complete.zip"),
    digest="fe1c117af6816c49312970ded63d4351d768eaab2e1e114cd3105d6b1f0d4402",
    member="mars-2014-complete.csv",
    columns=tuple("lib_mrq dscom cnit cod_cbr puiss_max masse_ordma_min masse_ordma_max "
                  "conso_mixte co2 typ_boite_nb_rapp tvv".split()),
    rows=55044,
    distinct_cnit=54982,
    energies=frozenset("GO ES EH GH EE GN EL ES/GN GN/ES ES/GP GP/ES FE GL".split()),
    out=ASSETS / "ademe-2014-03.json",
    json_digest="62d91ef156caee2e713608ebd9bfeed0df6ddee75848854aa643203a7b34e463",
    single_precision=True,
)
EDITIONS = (MARCH_2015, MARCH_2014)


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


def check(edition, rows):
    report = audit(rows, edition.id, edition.energies)
    for rule, expected in (("rows", edition.rows), ("distinct_cnit", edition.distinct_cnit)):
        if report[rule] != expected:
            reject(edition.id, {f"{rule}.expected_{expected}": report[rule]})
    return report


def check_snapshot(edition, content):
    if hashlib.sha256(content).hexdigest() != edition.json_digest:
        reject(edition.id, {"json_checksum": 1})


def describe(edition, report):
    return {**report, "source": edition.source, "archive_sha256": edition.digest,
            "json_sha256": edition.json_digest, "page": PAGE, "licence": LICENCE_URL,
            "credit": edition.credit}


def shortest(text):
    """Shortest decimal stored as the same single-precision number, 11,3 for 11,30000019."""
    if "," not in text or not DECIMAL.fullmatch(text):
        return text
    single = struct.Struct("f")
    try:
        stored = single.pack(float(text.replace(",", ".")))
    except OverflowError:
        return text
    for digits in range(1, 10):
        value = f"{single.unpack(stored)[0]:.{digits}g}"
        if single.pack(float(value)) == stored:
            return format(Decimal(value), "f").replace(".", ",")
    return text


def transform(edition, raw):
    if hashlib.sha256(raw).hexdigest() != edition.digest:
        reject(edition.id, {"archive_checksum": 1})
    try:
        with zipfile.ZipFile(io.BytesIO(raw)) as archive:
            content = archive.read(edition.member).decode(edition.encoding)
    except (zipfile.BadZipFile, KeyError, UnicodeDecodeError):
        reject(edition.id, {"unreadable_archive": 1})
    data = csv.DictReader(io.StringIO(content), delimiter=";")
    headers = data.fieldnames or []
    invalid = sum(headers.count(key) != 1 for key in edition.columns)
    if invalid:
        reject(edition.id, {"missing_or_repeated_headers": invalid})
    rows = [[r[key].strip() if r[key] is not None else None for key in edition.columns]
            for r in data]
    if edition.single_precision:
        for row in rows:
            for index in UNITS:
                row[index] = row[index] and shortest(row[index])
    return rows


def install(edition, raw):
    """Replace the bundled file only once the whole archive has been accepted."""
    rows = transform(edition, raw)
    report = check(edition, rows)
    content = (json.dumps(rows, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf8")
    check_snapshot(edition, content)
    partial = edition.out.with_name(edition.out.name + ".partial")
    try:
        partial.write_bytes(content)
        os.replace(partial, edition.out)
    finally:
        partial.unlink(missing_ok=True)
    return describe(edition, report)


def verify(edition):
    content = edition.out.read_bytes()
    try:
        rows = json.loads(content)
    except (ValueError, RecursionError):
        reject(edition.id, {"invalid_json": 1})
    report = check(edition, rows)
    check_snapshot(edition, content)
    return describe(edition, report)


def main(arguments=None):
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--edition", choices=[edition.id for edition in EDITIONS],
                     help="limit to one edition, required with --archive")
    mode = cli.add_mutually_exclusive_group()
    mode.add_argument("--archive", type=Path, help="import a ZIP already on this device")
    mode.add_argument("--download", action="store_true", help="fetch the frozen address")
    args = cli.parse_args(arguments)
    if args.archive and not args.edition:
        cli.error("--archive needs --edition")
    reports = []
    for edition in EDITIONS:
        if args.edition not in (None, edition.id):
            continue
        if args.archive:
            reports.append(install(edition, args.archive.read_bytes()))
        elif args.download:
            with urllib.request.urlopen(edition.source, timeout=60) as response:
                raw = response.read()
            reports.append(install(edition, raw))
        else:
            reports.append(verify(edition))
    return reports


if __name__ == "__main__":
    for result in main():
        print(json.dumps(result, ensure_ascii=False))
