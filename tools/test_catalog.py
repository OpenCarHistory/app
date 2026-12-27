"""In-memory dataset checks, without any download."""
from contextlib import redirect_stderr
from dataclasses import replace
from hashlib import sha256
from io import BytesIO, StringIO
import json
from pathlib import Path
import re
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile, ZipInfo

import catalog


def row(**overrides):
    cells = ["Étoile", "Citadine", "FICTIF", "ES", "80,5", "980", "1010",
             "4,3", "0", "M 5", "Essai"]
    for field, value in overrides.items():
        cells[catalog.FIELDS.index(field)] = value
    return cells


class QualityTest(unittest.TestCase):
    def audit(self, *rows):
        return catalog.audit(list(rows), "essai/1", {"ES"})

    def test_collisions_and_warnings(self):
        rows = [row(), row(energ="ZX", puiss_max=""), row(tvv="", co2_mixte="")]
        result = self.audit(*rows)
        self.assertEqual(result["distinct_cnit"], 1)
        self.assertEqual(result["shared_cnit"], 1)
        self.assertEqual(result["rows_beyond_first_cnit"], 2)
        self.assertEqual(result["warnings"], {"unlisted_fuel": 1})
        self.assertEqual(result["missing"]["puiss_max"]["percentage"], 33.3333)
        self.assertEqual(result["missing"]["co2_mixte"]["count"], 1)
        self.assertEqual(rows[0], row())
        self.assertEqual(self.audit(row())["shared_cnit"], 0)

    def test_aggregated_messages(self):
        with self.assertRaises(ValueError) as error:
            self.audit(row(puiss_max="99 ch"), row(puiss_max="33 kW"),
                       row(masse_ordma_min="1050"), row(masse_ordma_max="0"),
                       row(conso_mixte="-1"), row(co2_mixte="9" * 400))
        msg = str(error.exception)
        for part in ["essai/1", "unexpected_unit.puiss_max.kW=2",
                     "inverted_masses=1", "zero_mass.masse_ordma_max=1",
                     "decimal.conso_mixte", "non_finite.co2_mixte=1"]:
            self.assertIn(part, msg)
        self.assertNotIn("FICTIF", msg)

    def test_structure(self):
        for bad in [None, [], {}, [row(cnit=" ")], [row(tvv=None)], [row()[:-1]]]:
            with self.subTest(bad=type(bad)), self.assertRaisesRegex(ValueError, "essai/2"):
                catalog.audit(bad, "essai/2", set())

    def test_checksum_and_count(self):
        for edition in catalog.EDITIONS:
            with self.subTest(edition=edition.id):
                with self.assertRaisesRegex(ValueError, f"{edition.id}.*rows"):
                    catalog.check(edition, [row()])
                with self.assertRaisesRegex(ValueError, f"{edition.id}.*json_checksum=1"):
                    catalog.check_snapshot(edition, b"[]")


class RoundingTest(unittest.TestCase):
    def test_shortest_decimal_with_the_same_stored_value(self):
        for noisy, clean in [("11,30000019", "11,3"), ("5,099999905", "5,1"),
                             ("0,600000024", "0,6"), ("559,2999878", "559,3"),
                             ("24,5", "24,5"), ("1505", "1505"), ("8,0", "8"),
                             ("", ""), ("33 kW", "33 kW"), ("9" * 60 + ",1", "9" * 60 + ",1")]:
            with self.subTest(noisy=noisy):
                self.assertEqual(catalog.shortest(noisy), clean)
                self.assertEqual(catalog.shortest(clean), clean)


COLUMNS_A = tuple(f"a_{field}" for field in catalog.FIELDS)
COLUMNS_B = tuple(reversed([f"b_{field}" for field in catalog.FIELDS]))


def fictional(folder, name, columns, rows, **changes):
    """An edition, its archive and the frozen checksums, entirely fictional."""
    # The source file has another column order, an extra column and unnamed ones.
    headers = ["ignored", *sorted(columns), "", ""]
    lines = [";".join(headers)]
    for cells in rows:
        named = dict(zip(columns, cells))
        lines.append(";".join(["x", *(named[key] for key in sorted(columns)), "", ""]))
    buffer = BytesIO()
    with ZipFile(buffer, "w") as archive:
        archive.writestr(ZipInfo("essai.csv"), "\r\n".join(lines).encode("cp1252"))
    raw = buffer.getvalue()
    expected = [[catalog.shortest(cell.strip()) if index in catalog.UNITS else cell.strip()
                 for index, cell in enumerate(cells)] for cells in rows]
    content = (json.dumps(expected, ensure_ascii=False, separators=(",", ":")) + "\n").encode()
    edition = catalog.Edition(
        id=f"essai/{name}", title="Essai", date="May 2011", source="https://example.invalid/",
        digest=sha256(raw).hexdigest(), member="essai.csv", columns=columns,
        rows=len(rows), distinct_cnit=len({cells[2].strip() for cells in rows}),
        energies=frozenset({"ES"}), out=Path(folder) / f"{name}.json",
        json_digest=sha256(content).hexdigest(), single_precision=True)
    return replace(edition, **changes), raw, content


class EditionTest(unittest.TestCase):
    def setUp(self):
        folder = TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)

    def test_side_by_side(self):
        # Same CNIT in both editions, with a repeated row and missing values.
        first, raw_a, content_a = fictional(self.folder, "a", COLUMNS_A, [row(), row(), row(cnit="B")])
        second, raw_b, content_b = fictional(self.folder, "b", COLUMNS_B, [
            row(dscom=" Renommée ", conso_mixte="11,30000019"),
            row(cnit="C", puiss_max="", conso_mixte="", co2_mixte="")])
        report_a, report_b = catalog.install(first, raw_a), catalog.install(second, raw_b)
        self.assertEqual(first.out.read_bytes(), content_a)
        self.assertEqual(second.out.read_bytes(), content_b)
        self.assertEqual([(r["edition"], r["rows"], r["distinct_cnit"], r["shared_cnit"])
                          for r in (report_a, report_b)],
                         [("essai/a", 3, 2, 1), ("essai/b", 2, 2, 0)])
        self.assertEqual(report_a["missing"]["co2_mixte"]["count"], 0)
        self.assertEqual(report_b["missing"]["co2_mixte"], {"count": 1, "percentage": 50.0})
        rows = json.loads(content_b)
        self.assertEqual((rows[0][1], rows[0][7], rows[1][4]), ("Renommée", "11,3", ""))
        # Deterministic, and the check of the written file gives the same report.
        self.assertEqual(catalog.install(first, raw_a), report_a)
        self.assertEqual(first.out.read_bytes(), content_a)
        self.assertEqual(catalog.verify(second), report_b)
        self.assertEqual(sorted(p.name for p in self.folder.iterdir()), ["a.json", "b.json"])

    def test_rejected_archive_keeps_the_last_valid_catalogue(self):
        edition, raw, content = fictional(self.folder, "a", COLUMNS_A, [row(), row(cnit="B")])
        catalog.install(edition, raw)
        same_digest = lambda data: replace(edition, digest=sha256(data).hexdigest())
        broken = [
            ("archive_checksum", edition, raw[:-1]),
            ("archive_checksum", edition, raw.replace(b"FICTIF", b"FICTIX")),
            ("archive_checksum", edition, b""),
            ("unreadable_archive", same_digest(raw[:40]), raw[:40]),
            ("unreadable_archive", replace(edition, member="autre.csv"), raw),
            ("missing_or_repeated_headers", replace(edition, columns=COLUMNS_B), raw),
            ("rows.expected_3", replace(edition, rows=3), raw),
            ("json_checksum", replace(edition, json_digest="0" * 64), raw),
        ]
        for rule, target, data in broken:
            with self.subTest(rule=rule):
                with self.assertRaisesRegex(ValueError, f"essai/a.*{re.escape(rule)}"):
                    catalog.install(target, data)
                self.assertEqual(edition.out.read_bytes(), content)
                self.assertEqual([p.name for p in self.folder.iterdir()], ["a.json"])

    def test_interrupted_write_keeps_the_last_valid_catalogue(self):
        edition, raw, _ = fictional(self.folder, "a", COLUMNS_A, [row()])
        edition.out.write_bytes(b"previous")
        with patch("catalog.os.replace", side_effect=OSError("full")), self.assertRaises(OSError):
            catalog.install(edition, raw)
        self.assertEqual(edition.out.read_bytes(), b"previous")
        self.assertEqual([p.name for p in self.folder.iterdir()], ["a.json"])

    def test_import_from_a_local_file_names_its_edition(self):
        first, raw, content = fictional(self.folder, "a", COLUMNS_A, [row()])
        second, _, _ = fictional(self.folder, "b", COLUMNS_B, [row(cnit="B")])
        local = self.folder / "local.zip"
        local.write_bytes(raw)
        with patch("catalog.EDITIONS", (first, second)), \
                patch("catalog.urllib.request.urlopen", side_effect=AssertionError("network")):
            reports = catalog.main(["--edition", "essai/a", "--archive", str(local)])
            self.assertEqual([r["edition"] for r in reports], ["essai/a"])
            with self.assertRaisesRegex(ValueError, "essai/b.*archive_checksum"):
                catalog.main(["--edition", "essai/b", "--archive", str(local)])
            self.assertFalse(second.out.exists())
            with redirect_stderr(StringIO()), self.assertRaises(SystemExit):
                catalog.main(["--archive", str(local)])
        self.assertEqual(first.out.read_bytes(), content)

    def test_bundled_editions(self):
        reports = {e.id: catalog.verify(e) for e in catalog.EDITIONS}
        self.assertEqual({key: (r["rows"], r["distinct_cnit"], r["shared_cnit"])
                          for key, r in reports.items()},
                         {"ademe/2015-03": (20880, 20819, 61),
                          "ademe/2014-03": (55044, 54982, 62)})
        self.assertEqual({field: value["count"]
                          for field, value in reports["ademe/2014-03"]["missing"].items()
                          if value["count"]}, {"conso_mixte": 34, "co2_mixte": 34})
        for report in reports.values():
            self.assertEqual(report["warnings"], {})
            self.assertIn("Licence Ouverte 1.0", report["credit"])


if __name__ == "__main__":
    unittest.main()
