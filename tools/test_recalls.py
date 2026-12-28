"""Recall import on fictional notices, without any download."""
import json
import tempfile
import unittest
from pathlib import Path

import recalls

FAKE_VIN = "ZZ9" + "0" * 14


def notice(number=1, **other):
    return {"numero_fiche": f"sr/{number:05}/99", "date_publication": "2098-05-06T00:00:00+00:00",
            "sous_categorie_produit": "automobiles, motos, scooters",
            "marque_produit": "étoile", "libelle": "nova voiture de tourisme",
            "risques_encourus": "blessures|incendie",
            "informations_complementaires": "type ab, e0*2007/46*0012*03-*05",
            "identification_produits": ["01.02.2015 - 03.04.2016$$$$"],
            "lien_vers_la_fiche_rappel": f"https://rappel.conso.gouv.fr/fiche-rappel/{number}/rapex",
            **other}


def export(*notices):
    return json.dumps(notices or [notice()]).encode()


def rows(*notices):
    return recalls.build(export(*notices), "2099-01-10")["notices"]


class FieldTest(unittest.TestCase):
    def test_closed_list_of_fields(self):
        edition = recalls.build(
            export(notice(motif_rappel="secret", modeles_ou_references=f"nova {FAKE_VIN}")), "2099-01-10")
        self.assertEqual(edition["notices"], [[
            "SR/00001/99", "2098-05-06", "étoile", "nova voiture de tourisme", "blessures|incendie",
            ["e0*2007/46*12"], [["2015-02-01", "2016-04-03"]],
            "https://rappel.conso.gouv.fr/fiche-rappel/1/rapex"]])
        self.assertNotIn("secret", json.dumps(edition))
        self.assertNotIn(FAKE_VIN, json.dumps(edition))
        self.assertEqual(edition["fields"], recalls.FIELDS)
        for key, value in (("schema", 1), ("source", "rappelconso-v2"), ("retrieved", "2099-01-10"),
                           ("licence", "Licence Ouverte 2.0")):
            self.assertEqual(edition[key], value)
        self.assertIn("DGCCRF", edition["credit"])

    def test_period_needs_a_range_that_explains_the_whole_text(self):
        full = [["2015-02-01", "2016-04-03"]]
        for text, expected in (
                ("01/02/2015 to 3.4.2016.", full),
                ("the affected vehicles were manufactured between 1 february 2015 and 3 april 2016.", full),
                ("du 1er février 2015 au 3 avril 2016", full),
                ("nova: 1.2.2015 – 3.4.2016\nnova b: 5.6.2017 - 7.8.2018",
                 full + [["2017-06-05", "2018-08-07"]]),
                (f"1.2.2015 - 3.4.2016 // vin: {FAKE_VIN} - {FAKE_VIN}", full),
                # Anything less stays unknown instead of looking complete.
                ("between 27 september and 8 november 2019", []),
                ("1.2.2015 - 3.4.2016, 5.6.2017", []),
                ("1.2.2015 - 3.4.2016 and may 2017", []),
                ("1.2.2015 and 3.4.2016", []),
                ("3.4.2016 - 1.2.2015", []),
                ("31.02.2015 - 3.4.2016", []),
                ("1.2.2015", []), ("2015 - 2016", []), ("", [])):
            with self.subTest(text):
                self.assertEqual(recalls.periods(text), expected)

    def test_unreadable_approval_is_left_out(self):
        found = rows(notice(informations_complementaires="e0*2007*46*0012*03, E0 * 2018/858 * 00007 * 01"))
        self.assertEqual(found[0][5], ["e0*2018/858*7"])
        self.assertEqual(rows(notice(informations_complementaires=None))[0][5], [])

    def test_missing_make_is_kept_and_counted(self):
        edition = recalls.build(export(notice(marque_produit=None)), "2099-01-10")
        self.assertEqual(edition["notices"][0][2], "")
        self.assertEqual(recalls.check(edition)["missing"]["make"], 1)


class RefusalTest(unittest.TestCase):
    def refuse(self, rule, *notices):
        with self.assertRaisesRegex(ValueError, rule) as error:
            recalls.build(export(*notices), "2099-01-10")
        return str(error.exception)

    def test_individual_identifiers(self):
        for text in (FAKE_VIN, FAKE_VIN.lower(), "ZZ90000000A", "AB-123-CD"):
            with self.subTest(text):
                message = self.refuse("identifier=1", notice(libelle=f"nova {text}"))
                self.assertNotIn(text, message)

    def test_destination_domain(self):
        for url in ("https://example.org/fiche-rappel/1/rapex",
                    "https://rappel.conso.gouv.fr.example.org/fiche-rappel/1/rapex",
                    "https://rappel.conso.gouv.fr@example.org/fiche-rappel/1/rapex",
                    "http://rappel.conso.gouv.fr/fiche-rappel/1/rapex",
                    "https://rappel.conso.gouv.fr/fiche-rappel/1/rapex?next=example.org",
                    "https://rappel.conso.gouv.fr/fiche-rappel/1/rapex\n", "", None):
            with self.subTest(url):
                self.refuse("url=1", notice(lien_vers_la_fiche_rappel=url))

    def test_required_fields_and_scope(self):
        self.refuse("scope=1", notice(sous_categorie_produit="jouets"))
        self.refuse("reference=1", notice(numero_fiche="nova"))
        self.refuse("model=1", notice(libelle=" "))
        self.refuse("published=1", notice(date_publication="2098-02-31T00:00:00+00:00"))
        self.refuse("risk=1", notice(risques_encourus="blessures|inconnu"))
        self.refuse("structure=1", "nova")
        self.refuse("structure=1", notice(identification_produits="01.02.2015 - 03.04.2016"))
        incomplete = notice()
        del incomplete["libelle"]
        self.refuse("structure=1", incomplete)

    def test_empty_or_unreadable_export(self):
        for raw in (b"", b"[]", b"{}", b'[{"numero_fiche"', b"\xff"):
            with self.subTest(raw), self.assertRaisesRegex(ValueError, "export"):
                recalls.build(raw, "2099-01-10")

    def test_duplicates(self):
        self.assertEqual(len(rows(notice(), notice(numero_fiche="SR/00001/99"))), 1)
        self.refuse("conflicting_duplicate=1", notice(), notice(libelle="autre nova"))


class EditionTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name) / "recalls.json"

    def update(self, *notices, retrieved="2099-01-10", **options):
        return recalls.update(self.path, export(*notices), retrieved, **options)

    def test_first_edition_then_changes(self):
        first = self.update(notice(1), notice(2), notice(3))
        self.assertEqual(first["changes"], None)
        # The version number of the source stays at 0, so only the fields reveal a correction.
        second = self.update(notice(1), notice(2, identification_produits=["1.2.2015 - 30.6.2017"]),
                             notice(4), retrieved="2099-02-10")
        self.assertEqual(second["changes"], {
            "added": ["SR/00004/99"], "corrected": {"SR/00002/99": ["periods"]},
            "withdrawn": ["SR/00003/99"]})
        edition = recalls.read(self.path)
        self.assertEqual(edition["retrieved"], "2099-02-10")
        self.assertEqual([row[0] for row in edition["notices"]],
                         ["SR/00001/99", "SR/00002/99", "SR/00004/99"])

    def test_failed_update_keeps_the_last_valid_edition(self):
        self.update(notice(1), notice(2))
        before = self.path.read_bytes()
        for raw in (b"[", export(notice(1, lien_vers_la_fiche_rappel="https://example.org/"))):
            with self.assertRaises(ValueError):
                recalls.update(self.path, raw, "2099-02-10")
        self.assertEqual(self.path.read_bytes(), before)
        self.assertEqual(recalls.read(self.path)["retrieved"], "2099-01-10")
        self.assertEqual([p.name for p in self.path.parent.iterdir()], ["recalls.json"])

    def test_interrupted_write_keeps_the_last_valid_edition(self):
        self.update()
        before = self.path.read_bytes()

        def interrupted(source, target):
            raise OSError("disk full")
        with self.assertRaises(OSError):
            self.update(notice(2), retrieved="2099-02-10", allow_withdrawals=True, replace=interrupted)
        self.assertEqual(self.path.read_bytes(), before)
        self.assertEqual([p.name for p in self.path.parent.iterdir()], ["recalls.json"])

    def test_older_export_is_refused(self):
        self.update()
        with self.assertRaisesRegex(ValueError, "older_than_current"):
            self.update(retrieved="2099-01-09")
        with self.assertRaisesRegex(ValueError, "retrieved"):
            self.update(retrieved="10/01/2099")

    def test_many_withdrawals_need_a_decision(self):
        limit = recalls.MAX_WITHDRAWN
        self.update(*(notice(n) for n in range(1, limit + 3)))
        with self.assertRaisesRegex(ValueError, f"withdrawn={limit + 1}"):
            self.update(notice(1))
        report = self.update(notice(1), allow_withdrawals=True)
        self.assertEqual(len(report["changes"]["withdrawn"]), limit + 1)

    def test_edited_file_is_refused(self):
        self.update()
        text = self.path.read_text(encoding="utf-8")
        for changed in (text.replace("nova", "novo"), text.replace("2099-01-10", "2099-01-11"),
                        text.replace("Licence Ouverte 2.0", "autre")):
            self.path.write_text(changed, encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "checksum=1"):
                recalls.read(self.path)
        for changed in ("{", "[]", '{"schema": 2}'):
            self.path.write_text(changed, encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "blocked"):
                recalls.read(self.path)


if __name__ == "__main__":
    unittest.main()
