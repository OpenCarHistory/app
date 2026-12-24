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
OUT = Path(__file__).resolve().parents[1] / 'assets/ademe.json'
FIELDS = "lib_mrq_doss dscom cnit energ puiss_max masse_ordma_min masse_ordma_max conso_mixte co2_mixte typ_boite_nb_rapp tvv".split()


def check(rows):
    if len(rows) != 20880 or len({r[2] for r in rows}) != 20819:
        raise ValueError("Édition ADEME inattendue")
    if any(len(r) != len(FIELDS) or not all(r[:3]) for r in rows):
        raise ValueError("Ligne incomplète")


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
        OUT.write_text(json.dumps(rows, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf8')
    else:
        rows = json.loads(OUT.read_text(encoding='utf8'))
    check(rows)
    print(f'{len(rows)} lignes, {len({r[2] for r in rows})} CNIT distincts')
