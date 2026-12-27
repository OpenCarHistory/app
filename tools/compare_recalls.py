"""Measure how RappelConso car notices and Safety Gate vehicle alerts overlap and differ.

Reads files already downloaded by hand (addresses in docs/RAPPELS.md) and prints
aggregated counts only. Downloads nothing, writes nothing, prints no alert.
"""
import argparse
import json
import re
from collections import Counter
from datetime import date
from pathlib import Path
from xml.etree import ElementTree

# Same rule as sample_sources.py: 17 characters without I, O or Q, with a digit.
VIN = re.compile(r"\b(?=[a-hj-npr-z0-9]*\d)[a-hj-npr-z0-9]{17}\b", re.I)
# e2*2007/46*0123*04 is approval 0123 of type 2007/46 in country 2, extension 04.
APPROVAL = re.compile(r"\be(\d{1,2})\*([\w/]+)\*(\d{1,5})", re.I)
DATE = re.compile(r"(?<!\d)(\d{1,2})[./-](\d{1,2})[./-]((?:19|20)\d\d)(?!\d)")
# Notices write months in English or French, whatever the language of the source.
MONTHS = {name: number for number, names in enumerate((
    "january janvier jan janv", "february février fevrier feb févr", "march mars mar",
    "april avril apr avr", "may mai", "june juin jun", "july juillet jul juil",
    "august août aout aug", "september septembre sep sept", "october octobre oct",
    "november novembre nov", "december décembre decembre dec déc"), 1) for name in names.split()}
WRITTEN = re.compile(r"(?<!\d)(\d{1,2})(?:st|nd|rd|th|er)?\s+(" + "|".join(MONTHS)
                     + r")\.?\s+((?:19|20)\d\d)(?!\d)", re.I)
YEAR = re.compile(r"(?<!\d)(?:19|20)\d\d(?!\d)")
FRANCE = "France"


def approvals(text):
    """Type-approval numbers without their extension, which changes with each revision."""
    compact = re.sub(r"\s*\*\s*", "*", text or "")
    return {(int(country), kind.lower(), int(number))
            for country, kind, number in APPROVAL.findall(compact)}


def full_dates(text):
    found = set()
    written = [(day, MONTHS[month.lower()], year) for day, month, year in WRITTEN.findall(text or "")]
    for day, month, year in DATE.findall(text or "") + written:
        try:
            found.add(date(int(year), int(month), int(day)))
        except ValueError:
            continue
    return found


def precision(text):
    """What the production period allows: two full dates, one, less than a day, or nothing."""
    dates = full_dates(text)
    if len(dates) > 1:
        return "bounds"
    if dates:
        return "one_date"
    return "year_or_month" if YEAR.search(text or "") else "none"


def words(text):
    return set(re.findall(r"\w+", (text or "").lower()))


def from_rappelconso(notices):
    result = []
    for notice in notices:
        # The field ends with "$" separators for batch data that cars do not have.
        production = " ".join(notice.get("identification_produits") or []).replace("$", " ").strip()
        result.append({
            "reference": (notice.get("numero_fiche") or "").upper(),
            "brand": notice.get("marque_produit") or "",
            "production": production,
            "approvals": approvals(notice.get("informations_complementaires")),
            "published": (notice.get("date_publication") or "")[:10],
            "vin": bool(VIN.search(json.dumps(notice, ensure_ascii=False))),
        })
    return result


def from_safety_gate(report):
    """Motor vehicle alerts of one weekly report."""
    result = []
    for alert in ElementTree.fromstring(report).iter("notifications"):
        text = {child.tag: "".join(child.itertext()).strip() for child in alert}
        if text.get("category") != "Motor vehicles":
            continue
        day, month, year = (text.get("publicationDate") or "--").split("-")
        result.append({
            "reference": text.get("caseNumber", "").upper(),
            "brand": text.get("brand", ""),
            "production": text.get("productionDates") or text.get("batchNumber", ""),
            "approvals": approvals(text.get("type_numberOfModel", "")),
            "published": f"{year}-{month}-{day}",
            "country": text.get("notifyingCountry", ""),
            "vin": any(VIN.search(value) for value in text.values()),
        })
    return result


def describe(records):
    return {
        "records": len(records),
        "references": len({r["reference"] for r in records}),
        "first": min((r["published"] for r in records), default=None),
        "last": max((r["published"] for r in records), default=None),
        "with_approval": sum(bool(r["approvals"]) for r in records),
        "production": dict(Counter(precision(r["production"]) for r in records)),
        "approval_and_bounds": sum(
            bool(r["approvals"]) and precision(r["production"]) == "bounds" for r in records),
        "contains_vin": sum(r["vin"] for r in records),
    }


def compare(french, european):
    ours, theirs = ({r["reference"]: r for r in records} for records in (french, european))
    shared = ours.keys() & theirs.keys()
    pairs = [(ours[key], theirs[key]) for key in shared]
    dated = [(a, b) for a, b in pairs if a["published"] and b["published"]]
    delays = sorted((date.fromisoformat(a["published"]) - date.fromisoformat(b["published"])).days
                    for a, b in dated)
    span = {key[-2:] for key in ours}  # Alert numbers end with their year.
    missing = [r for key, r in theirs.items() if key not in ours and key[-2:] in span]
    return {
        "rappelconso": describe(french),
        "safety_gate": describe(european),
        "shared_references": len(shared),
        "only_rappelconso": len(ours.keys() - shared),
        "only_safety_gate_same_years": len(missing),
        "only_safety_gate_notified_by_france": sum(r["country"] == FRANCE for r in missing),
        "shared_notified_by_france": sum(b["country"] == FRANCE for _, b in pairs),
        "different_brand": sum(not words(a["brand"]) & words(b["brand"]) for a, b in pairs),
        "different_approvals": sum(a["approvals"] != b["approvals"] for a, b in pairs),
        "different_full_dates": sum(
            full_dates(a["production"]) != full_dates(b["production"]) for a, b in pairs),
        "days_after_safety_gate": {
            "shortest": delays[0], "median": delays[len(delays) // 2],
            "longest": delays[-1]} if delays else None,
    }


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--rappelconso", type=Path, required=True, help="JSON export of car notices")
    cli.add_argument("--safety-gate", type=Path, required=True, help="folder of weekly XML reports")
    args = cli.parse_args()
    alerts = [alert for path in sorted(args.safety_gate.glob("*.xml"))
              for alert in from_safety_gate(path.read_bytes())]
    notices = from_rappelconso(json.loads(args.rappelconso.read_bytes()))
    print(json.dumps(compare(notices, alerts), indent=2))
