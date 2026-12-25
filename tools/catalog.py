"""Rebuild the public snapshot from the original ADEME archive, or check it."""
import argparse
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
# Le rang sert d'identifiant au sein de cette édition figée (schéma v1).
JSON_DIGEST = "f390fb0b4ee60872915341a000a532ac32b6232c38476f72ab54b3343214043d"
OUT = Path(__file__).resolve().parents[1] / 'assets/ademe.json'
FIELDS = "lib_mrq_doss dscom cnit energ puiss_max masse_ordma_min masse_ordma_max conso_mixte co2_mixte typ_boite_nb_rapp tvv".split()


def check(rows):
    if not isinstance(rows, list):
        raise ValueError("Tableau attendu")
    for number, row in enumerate(rows, start=1):
        if (not isinstance(row, list) or len(row) != len(FIELDS)
                or not all(isinstance(value, str) for value in row)
                or not all(value.strip() for value in row[:3])):
            raise ValueError(f"Ligne invalide ademe/2015-03/{number}")
    if len(rows) != 20880 or len({r[2] for r in rows}) != 20819:
        raise ValueError("Édition ADEME inattendue")


def check_snapshot(content):
    if hashlib.sha256(content).hexdigest() != JSON_DIGEST:
        raise ValueError("Contenu ou ordre modifié pour ademe/2015-03")


def transform(raw):
    if hashlib.sha256(raw).hexdigest() != DIGEST:
        raise ValueError("Archive non conforme à l’édition de mars 2015")
    with zipfile.ZipFile(io.BytesIO(raw)) as archive:
        content = archive.read('fic_etiq_edition_40-mars-2015.csv').decode('cp1252')
    data = csv.DictReader(io.StringIO(content), delimiter=';')
    rows = [[r[key].strip() for key in FIELDS] for r in data]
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
        check_snapshot(content)
        OUT.write_bytes(content)
    else:
        content = OUT.read_bytes()
        rows = json.loads(content)
        check(rows)
        check_snapshot(content)
    print(f'{len(rows)} lignes, {len({r[2] for r in rows})} CNIT distincts')
