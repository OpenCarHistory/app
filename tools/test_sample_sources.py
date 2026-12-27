"""Matching measurements on synthetic rows, without any download."""
import unittest

import sample_sources as sample


def row(make="ÉTOILE", name="Nova 1.2", cnit="FICTIF1", fuel="ES", power="80,5", tvv="T1"):
    return [make, name, cnit, fuel, power, "980", "1010", "4,3", "99", "M 5", tvv]


def archived(name="Nova 1.2", cnit="FICTIF1", fuel="ES", power="80,5", tvv="T1"):
    return {"dscom": name, "cnit": cnit, "tvv": tvv, "cod_cbr": fuel, "puiss_max": power,
            "conso_mixte": "4,300000191", "co2": "99",
            "masse_ordma_min": "980", "masse_ordma_max": "1010"}


def notice(make="etoile", model="nova break", production="01.02.2015 - 03.04.2016", **other):
    return {"marque_produit": make, "modeles_ou_references": model,
            "identification_produits": [production], **other}


class EditionTest(unittest.TestCase):
    def test_shared_codes_and_changes(self):
        report = sample.compare_editions(
            [row(), row(cnit="FICTIF2")],
            [archived(), archived(cnit="FICTIF2", name="Nova 1.2 bis", power="81"),
             archived(cnit="FICTIF3"), archived(cnit="FICTIF3")])
        self.assertEqual(report["distinct_cnit"], 3)
        self.assertEqual(report["shared_cnit"], 1)
        self.assertEqual(report["repeated_rows"], 1)
        self.assertEqual(report["cnit_in_catalogue"], 2)
        # The 2014 decimals carry rounding noise, which is not a change.
        self.assertEqual({k for k, n in report["changed"].items() if n}, {"name", "power"})

    def test_missing_is_not_zero(self):
        report = sample.compare_editions([row(power="")], [archived(power="0")])
        self.assertEqual(report["changed"]["power"], 1)


class AccidentTest(unittest.TestCase):
    def test_one_code_covers_several_vehicles(self):
        report = sample.accident_matches(
            [row()], [{"CNIT": "FICTIF1"}, {"CNIT": "FICTIF1"}, {"CNIT": "AUTRE"}])
        self.assertEqual(report["vehicles"], 3)
        self.assertEqual(report["cnit_in_catalogue"], 1)
        self.assertEqual(report["vehicles_matched"], 2)
        self.assertEqual(report["most_vehicles_for_one_cnit"], 2)

    def test_no_match(self):
        self.assertEqual(
            sample.accident_matches([row()], [])["most_vehicles_for_one_cnit"], 0)


class RecallTest(unittest.TestCase):
    def measure(self, *notices):
        return sample.recall_matches([row()], list(notices))

    def test_same_name_outside_the_period(self):
        report = self.measure(notice(), notice(production="2019 - 2021"),
                              notice(production=""), notice(make="comete"),
                              notice(model="novateur"))
        self.assertEqual(report["notices"], 5)
        self.assertEqual(report["name_match"], 3)
        self.assertEqual(report["years_exclude_catalogue_year"], 1)
        self.assertEqual(report["years_unknown"], 1)

    def test_numbers_are_not_years(self):
        self.assertEqual(self.measure(notice(production="lot 2023372"))["years_unknown"], 1)

    def test_vin_shape(self):
        fake = "zz9" + "0" * 14
        report = self.measure(notice(model=f"nova. niv : {fake} - {fake}"),
                              notice(motif_rappel="a" * 17), notice())
        self.assertEqual(report["contains_vin"], 1)
        self.assertNotIn(fake, str(report))

    def test_missing_fields(self):
        self.assertEqual(self.measure({}, notice(make=None))["name_match"], 0)


if __name__ == "__main__":
    unittest.main()
