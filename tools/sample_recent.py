"""Measure what recent open catalogues say about power, torque, engine speed and cycles.

Reads files already downloaded by hand (commands in docs/CATALOGUES_RECENTS.md) and
prints aggregated counts only. Downloads nothing, writes nothing, prints no row.
"""
import argparse
import csv
import json
import re
from collections import Counter, defaultdict
from pathlib import Path
from statistics import median, quantiles

CATALOGUE = Path(__file__).resolve().parents[1] / "assets/ademe.json"
POWER, TVV = 4, 10
KEY = ("typegoedkeuringsnummer", "codevarianttgk", "codeuitvoeringtgk")
REVISION = "volgnummerrevisieuitvoering"
KW, KW_MAX = "maximumnettovermogenogr", "maximumnettovermogenbgr"
RPM, RPM_MAX = "toerentalmaxnettovermogenogr", "toerentalmaxnettovermogenbgr"
NEDC, WLTP = "co2emisgecombineerdnedclaag", "co2emisgecombineerdwltpogr"
# The TVV starts with a type code of unknown length, absent from the RDW variant and version.
LONGEST_TYPE, SHORTEST_CODE = 8, 4
# "koppel" is torque in Dutch, but "koppeling" and "koppelpunt" belong to a tow bar.
TORQUE = re.compile(r"torque|\bcouple\b|koppel(?!ing|punt)|(?<![a-z])nm(?![a-z])", re.I)


def torque_columns(names):
    return [name for name in names if TORQUE.search(name)]


def key(row):
    return tuple(row[name] for name in KEY)


def passenger_cars(base, energy):
    """Type-approved versions of category M1, off-road M1G included, with their energy rows."""
    versions, sources = defaultdict(list), defaultdict(list)
    for row in base:
        if row["voertuigcategorie"] in ("M1", "M1G"):
            versions[key(row)].append(row)
    for row in energy:
        if key(row) in versions:
            sources[key(row)].append(row)
    return versions, sources


def performance(rows):
    return frozenset((row["codeenergiebron"], row[KW], row[KW_MAX], row[RPM], row[RPM_MAX])
                     for row in rows)


def differs(groups):
    several = [group for group in groups.values() if len(group) > 1]
    return len(several), sum(len(set(group.values())) > 1 for group in several)


def approvals(base, energy):
    versions, sources = passenger_cars(base, energy)
    rows = [row for group in sources.values() for row in group]
    electric = [row for row in rows if row["codeenergiebron"] == "E"]
    # Hydrogen fuel cells (W) and rows without a code have no engine to describe either.
    engines = [row for row in rows if row["codeenergiebron"] not in ("E", "W", "")]
    cycles = defaultdict(lambda: dict.fromkeys(("nedc", "wltp", "both", "none"), 0))
    for code, group in sources.items():
        year = min(row["begindatumrevisieuitvoering"] for row in versions[code])[:4]
        for row in group:
            if row["codeenergiebron"] in ("E", "W", ""):
                continue
            cycles[year][("both" if row[WLTP] else "nedc") if row[NEDC]
                         else ("wltp" if row[WLTP] else "none")] += 1
    ratios = [float(row[WLTP]) / float(row[NEDC]) for row in engines
              if row[NEDC] and row[WLTP] and float(row[NEDC]) and float(row[WLTP])]
    revisions, extensions = defaultdict(dict), defaultdict(dict)
    for code, group in sources.items():
        by_revision = defaultdict(list)
        for row in group:
            by_revision[row[REVISION]].append(row)
        revisions[code] = {number: performance(part) for number, part in by_revision.items()}
        approval, _, extension = code[0].rpartition("*")
        extensions[(approval, *code[1:])][extension] = performance(group)
    revised, revised_differently = differs(revisions)
    extended, extended_differently = differs(extensions)
    masses = [row for group in versions.values() for row in group]
    return {
        "approvals": len({code[0] for code in versions}),
        "versions": len(versions),
        "versions_without_energy_row": len(versions.keys() - sources.keys()),
        "mass_missing": sum(not row["massarijklaarondergrens"] for row in masses),
        "engine_rows": len(engines),
        "with_power_and_speed": sum(bool(row[KW] and row[RPM]) for row in engines),
        "power_is_a_range": sum(row[KW] != row[KW_MAX] for row in engines),
        "speed_is_a_range": sum(row[RPM] != row[RPM_MAX] for row in engines),
        "electric_rows": len(electric),
        "electric_with_net_power": sum(bool(row[KW]) for row in electric),
        "electric_with_30_minute_power": sum(bool(row["maximumvermogen30minogr"])
                                             for row in electric),
        "cycle_by_first_year": dict(sorted(cycles.items())),
        "wltp_to_nedc_co2": spread(ratios),
        "revised_versions": revised,
        "revised_with_other_power_or_speed": revised_differently,
        "versions_in_several_extensions": extended,
        "extensions_with_other_power_or_speed": extended_differently,
    }


def spread(values):
    if not values:
        return None
    tenths = quantiles(values, n=10) if len(values) > 1 else values
    return {"pairs": len(values), "tenth_percentile": round(tenths[0], 2),
            "median": round(median(values), 2), "ninetieth_percentile": round(tenths[-1], 2),
            "below_1": sum(value < 1 for value in values)}


def letters_and_digits(text):
    return re.sub(r"[^A-Z0-9]", "", text.upper())


def catalogue_matches(catalogue, base, energy):
    """March 2015 rows whose TVV ends with an RDW variant and version, then their power."""
    _, sources = passenger_cars(base, energy)
    known = defaultdict(list)
    for (_, variant, version), rows in sources.items():
        known[letters_and_digits(variant + version)] += [row for row in rows if row[KW]]
    counts = Counter(rows=len(catalogue))
    for row in catalogue:
        code = letters_and_digits(row[TVV])
        # The longest code wins: a shorter one could be the tail of an unrelated version.
        found = next((known[code[start:]] for start in range(LONGEST_TYPE + 1)
                      if len(code) - start >= SHORTEST_CODE and known.get(code[start:])), None)
        if not found:
            continue
        counts["rows_matched"] += 1
        if not row[POWER]:
            counts["power_unknown"] += 1
            continue
        expected = float(row[POWER].replace(",", "."))
        close = [other for other in found if abs(float(other[KW]) - expected) <= 1]
        counts["power_agrees_everywhere" if len(close) == len(found) else
               "power_agrees_somewhere" if close else "power_differs_everywhere"] += 1
        speeds = {(other[RPM], other[RPM_MAX]) for other in close if other[RPM]}
        if speeds:
            counts["one_engine_speed" if len(speeds) == 1 else "several_engine_speeds"] += 1
    names = ("rows", "rows_matched", "power_agrees_everywhere", "power_agrees_somewhere",
             "power_differs_everywhere", "power_unknown", "one_engine_speed",
             "several_engine_speeds")
    return {name: counts[name] for name in names}


def labelling(rows):
    distinct = [dict(items) for items in dict.fromkeys(tuple(row.items()) for row in rows)]
    names = Counter((row["Marque"], row["Description Commerciale"]) for row in distinct)
    ratios = defaultdict(list)
    for row in distinct:
        use, co2 = (float((row[name] or "0").replace(",", "."))
                    for name in ("Conso vitesse mixte Max", "CO2 vitesse mixte Max"))
        if use and co2:
            ratios[row["Energie"]].append(co2 / use)
    return {
        "rows": len(rows),
        "distinct_rows": len(distinct),
        "makes": len({row["Marque"] for row in distinct}),
        "energies": dict(Counter(row["Energie"] for row in distinct).most_common()),
        "make_and_name": len(names),
        "make_and_name_shared": sum(count > 1 for count in names.values()),
        "torque_columns": torque_columns(rows[0]),
        "missing": {name: sum(not row[name] for row in distinct) for name in (
            "Puissance maximale", "Masse OM Min", "Conso vitesse mixte Max",
            "CO2 vitesse mixte Max")},
        # About 23 g of CO2 per litre-per-100-km for petrol and 26 for diesel.
        "co2_per_litre": {name: round(median(values), 1) for name, values in ratios.items()},
    }


def portal(catalog):
    tables = [entry["resource"] for entry in catalog["results"]
              if entry["resource"]["columns_field_name"]]
    return {"entries": len(catalog["results"]), "tables": len(tables),
            "torque_columns": {table["name"]: found for table in tables
                               if (found := torque_columns(table["columns_field_name"]))}}


def read(path, delimiter=","):
    with open(path, encoding="utf-8-sig", newline="") as source:
        return list(csv.DictReader(source, delimiter=delimiter))


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--car-labelling", type=Path, help="CSV of ADEME Car Labelling")
    cli.add_argument("--rdw", type=Path, nargs=2, action="append", default=[],
                     metavar=("BASE", "ENERGY"), help="one sample, as two RDW CSV exports")
    cli.add_argument("--rdw-catalog", type=Path, help="JSON list of the RDW portal's tables")
    args = cli.parse_args()
    if not (args.car_labelling or args.rdw or args.rdw_catalog):
        cli.error("give at least one downloaded file")
    report = {}
    if args.car_labelling:
        report["car_labelling"] = labelling(read(args.car_labelling, ";"))
    if args.rdw_catalog:
        report["rdw_portal"] = portal(json.loads(args.rdw_catalog.read_bytes()))
    for paths in args.rdw:
        tables = [read(path) for path in paths]
        report[paths[0].stem] = {
            **approvals(*tables),
            "march_2015": catalogue_matches(json.loads(CATALOGUE.read_bytes()), *tables)}
    print(json.dumps(report, indent=2, ensure_ascii=False))
