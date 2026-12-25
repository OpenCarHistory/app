"""Contrôles du lot en mémoire, sans téléchargement."""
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

    def test_collisions_et_alertes(self):
        rows = [row(), row(energ="ZX", puiss_max=""), row(tvv="", co2_mixte="")]
        result = self.audit(*rows)
        self.assertEqual(result["cnit_distincts"], 1)
        self.assertEqual(result["cnit_partages"], 1)
        self.assertEqual(result["lignes_au_dela_du_premier_cnit"], 2)
        self.assertEqual(result["alertes"], {"energie_non_repertoriee": 1})
        self.assertEqual(result["absences"]["puiss_max"]["pourcentage"], 33.3333)
        self.assertEqual(result["absences"]["co2_mixte"]["nombre"], 1)
        self.assertEqual(rows[0], row())
        self.assertEqual(self.audit(row())["cnit_partages"], 0)

    def test_messages_agreges(self):
        with self.assertRaises(ValueError) as error:
            self.audit(row(puiss_max="99 ch"), row(puiss_max="33 kW"),
                       row(masse_ordma_min="1050"), row(masse_ordma_max="0"),
                       row(conso_mixte="-1"), row(co2_mixte="9" * 400))
        msg = str(error.exception)
        for part in ["essai/1", "unite_inattendue.puiss_max.kW=2",
                     "masses_inversees=1", "masse_nulle.masse_ordma_max=1",
                     "decimal.conso_mixte", "non_fini.co2_mixte=1"]:
            self.assertIn(part, msg)
        self.assertNotIn("FICTIF", msg)

    def test_structure(self):
        for bad in [None, [], {}, [row(cnit=" ")], [row(tvv=None)], [row()[:-1]]]:
            with self.subTest(bad=type(bad)), self.assertRaisesRegex(ValueError, "essai/2"):
                catalog.audit(bad, "essai/2", set())

    def test_empreinte_et_effectif(self):
        with self.assertRaisesRegex(ValueError, "ademe/2015-03.*lignes"):
            catalog.check([row()])
        with self.assertRaisesRegex(ValueError, "empreinte_json=1"):
            catalog.check_snapshot(b"[]")


if __name__ == "__main__":
    unittest.main()
