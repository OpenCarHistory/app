"""Measure ambiguous and false matches between the bundled catalogue and public samples.

Reads files already downloaded by hand (addresses in docs/SOURCES.md) and prints
aggregated counts only. Downloads nothing, writes nothing, prints no row.
"""
import argparse
import csv
import io
import json
import re
import unicodedata
import zipfile
from collections import defaultdict
from pathlib import Path

CATALOGUE = Path(__file__).resolve().parents[1] / "assets/ademe.json"
CATALOGUE_YEAR = 2015
NAME, CNIT, TVV = 1, 2, 10
# Field name, position in ademe.json, column of the 2014 archive, number of decimals kept.
SHARED = (("name", NAME, "dscom", None), ("tvv", TVV, "tvv", None),
          ("fuel", 3, "cod_cbr", None), ("power", 4, "puiss_max", 1),
          ("consumption", 7, "conso_mixte", 1), ("co2", 8, "co2", 1),
          ("minimum_mass", 5, "masse_ordma_min", 1), ("maximum_mass", 6, "masse_ordma_max", 1))
# A VIN has 17 characters without I, O or Q. Requiring a digit excludes ordinary words.
VIN = re.compile(r"\b(?=[a-hj-npr-z0-9]*\d)[a-hj-npr-z0-9]{17}\b", re.I)
YEAR = re.compile(r"(?<!\d)(?:19|20)\d\d(?!\d)")


def group(rows, key):
    result = defaultdict(list)
    for row in rows:
        result[row[key]].append(row)
    return result


def comparable(value, decimals):
    value = value.strip()
    if decimals is None or not value:
        return value
    return round(float(value.replace(",", ".")), decimals)


def compare_editions(catalogue, archive):
    """Shared CNIT codes, and those whose description changes from one edition to the other."""
    current, earlier = group(catalogue, CNIT), group(archive, "cnit")
    common = current.keys() & earlier.keys()
    changed = {}
    for field, index, column, decimals in SHARED:
        changed[field] = sum(
            {comparable(row[index], decimals) for row in current[code]}
            != {comparable(row[column], decimals) for row in earlier[code]}
            for code in common)
    return {
        "rows": len(archive),
        "distinct_cnit": len(earlier),
        "shared_cnit": sum(len(rows) > 1 for rows in earlier.values()),
        "repeated_rows": len(archive) - len({tuple(row.items()) for row in archive}),
        "cnit_in_catalogue": len(common),
        "changed": changed,
    }


def accident_matches(catalogue, vehicles):
    """Vehicles that a CNIT lookup would wrongly attach to a catalogue row."""
    known = {row[CNIT] for row in catalogue}
    hits = {code: len(rows) for code, rows in group(vehicles, "CNIT").items() if code in known}
    return {
        "vehicles": len(vehicles),
        "cnit_in_catalogue": len(hits),
        "vehicles_matched": sum(hits.values()),
        "cnit_with_several_vehicles": sum(count > 1 for count in hits.values()),
        "most_vehicles_for_one_cnit": max(hits.values(), default=0),
    }


def words(text):
    text = unicodedata.normalize("NFKD", text or "").encode("ascii", "ignore").decode()
    return re.findall(r"[a-z0-9]+", text.lower())


def recall_matches(catalogue, notices):
    """Name-only matches, then the production years written in each notice."""
    models = defaultdict(set)
    for row in catalogue:
        make, name = words(row[0]), words(row[NAME])
        if make and name:
            models[make[0]].add(name[0])
    counts = dict.fromkeys(
        ("notices", "name_match", "years_exclude_catalogue_year", "years_unknown", "contains_vin"), 0)
    for notice in notices:
        text = json.dumps(notice, ensure_ascii=False)
        counts["notices"] += 1
        counts["contains_vin"] += bool(VIN.search(text))
        make = words(notice.get("marque_produit"))
        if not make or models[make[0]].isdisjoint(words(notice.get("modeles_ou_references"))):
            continue
        counts["name_match"] += 1
        years = [int(year) for year in YEAR.findall(
            json.dumps(notice.get("identification_produits"), ensure_ascii=False))]
        if not years:
            counts["years_unknown"] += 1
        elif not min(years) <= CATALOGUE_YEAR <= max(years):
            counts["years_exclude_catalogue_year"] += 1
    return counts


def read_archive(path):
    with zipfile.ZipFile(path) as archive:
        content = archive.read(archive.namelist()[0]).decode("cp1252")
    rows = csv.DictReader(io.StringIO(content), delimiter=";")
    # The export ends with unnamed empty columns, merged by the reader.
    return [{key: value.strip() for key, value in row.items() if key} for row in rows]


def read_vehicles(path):
    with open(path, encoding="utf-8-sig", newline="") as source:
        return [{**row, "CNIT": row["CNIT"].strip()} for row in csv.DictReader(source, delimiter=";")]


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--ademe-2014", type=Path, help="ZIP of the March 2014 ADEME edition")
    cli.add_argument("--accidents", type=Path, help="CSV of registered vehicles in injury accidents")
    cli.add_argument("--recalls", type=Path, help="JSON export of RappelConso car notices")
    args = cli.parse_args()
    if not (args.ademe_2014 or args.accidents or args.recalls):
        cli.error("give at least one downloaded file")
    rows = json.loads(CATALOGUE.read_bytes())
    report = {}
    if args.ademe_2014:
        report["ademe_2014"] = compare_editions(rows, read_archive(args.ademe_2014))
    if args.accidents:
        report["accidents"] = accident_matches(rows, read_vehicles(args.accidents))
    if args.recalls:
        report["recalls"] = recall_matches(rows, json.loads(args.recalls.read_bytes()))
    print(json.dumps(report, indent=2))
