"""In-memory dataset checks, without any download."""
import unittest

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
        with self.assertRaisesRegex(ValueError, "ademe/2015-03.*rows"):
            catalog.check([row()])
        with self.assertRaisesRegex(ValueError, "json_checksum=1"):
            catalog.check_snapshot(b"[]")


if __name__ == "__main__":
    unittest.main()
