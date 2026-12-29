"""Measurements of recent catalogues on synthetic rows, without any download."""
import unittest

import sample_recent as sample


def base(approval="e2*2007/46*9999*00", variant="AB", version="01/X", revision="0",
         start="2016-01-01", category="M1", mass="1200"):
    return {"typegoedkeuringsnummer": approval, "codevarianttgk": variant,
            "codeuitvoeringtgk": version, "volgnummerrevisieuitvoering": revision,
            "begindatumrevisieuitvoering": start, "voertuigcategorie": category,
            "massarijklaarondergrens": mass}


def energy(fuel="B", power="80.00", speed="5500", nedc="", wltp="", revision="0", **other):
    row = base(revision=revision, **other)
    return {**{name: row[name] for name in sample.KEY}, "volgnummerrevisieuitvoering": revision,
            "codeenergiebron": fuel,
            "maximumnettovermogenogr": power, "maximumnettovermogenbgr": power,
            "maximumvermogen30minogr": "60.00" if fuel == "E" else "",
            "toerentalmaxnettovermogenogr": speed, "toerentalmaxnettovermogenbgr": speed,
            "co2emisgecombineerdnedclaag": nedc, "co2emisgecombineerdwltpogr": wltp}


def catalogue(tvv, power="80,5"):
    return ["ÉTOILE", "Nova", "FICTIF1", "ES", power, "1200", "1200", "5", "115", "M 5", tvv]


def label(energie="ESSENCE", use="5,000", co2="113,50", power="80,000", name="NOVA"):
    return {"Marque": "ÉTOILE", "Description Commerciale": name, "Energie": energie,
            "Puissance maximale": power, "Masse OM Min": "1200",
            "Conso vitesse mixte Max": use, "CO2 vitesse mixte Max": co2}


class ApprovalTest(unittest.TestCase):
    def test_only_passenger_cars_count(self):
        report = sample.approvals([base(), base(variant="CD", category="N1")],
                                  [energy(), energy(variant="CD")])
        self.assertEqual((report["versions"], report["engine_rows"]), (1, 1))

    def test_electric_rows_do_not_dilute_engine_speed(self):
        report = sample.approvals([base()], [energy(), energy(fuel="E", power="", speed="")])
        self.assertEqual(report["engine_rows"], 1)
        self.assertEqual(report["with_power_and_speed"], 1)
        self.assertEqual((report["electric_rows"], report["electric_with_net_power"],
                          report["electric_with_30_minute_power"]), (1, 0, 1))

    def test_cycles_stay_apart(self):
        report = sample.approvals([base()], [
            energy(nedc="100"), energy(wltp="120"), energy(nedc="100", wltp="125"), energy()])
        self.assertEqual(report["cycle_by_first_year"]["2016"],
                         {"nedc": 1, "wltp": 1, "both": 1, "none": 1})
        self.assertEqual(report["wltp_to_nedc_co2"]["median"], 1.25)

    def test_no_pair_gives_no_ratio(self):
        self.assertIsNone(sample.approvals([base()], [energy()])["wltp_to_nedc_co2"])

    def test_revision_and_extension_can_change_the_values(self):
        extended = "e2*2007/46*9999*01"
        report = sample.approvals(
            [base(), base(revision="1"), base(approval=extended)],
            [energy(), energy(revision="1", power="85.00"),
             energy(approval=extended, speed="6000")])
        self.assertEqual(report["revised_versions"], 1)
        self.assertEqual(report["revised_with_other_power_or_speed"], 1)
        self.assertEqual(report["versions_in_several_extensions"], 1)
        self.assertEqual(report["extensions_with_other_power_or_speed"], 1)


class CatalogueTest(unittest.TestCase):
    def match(self, *rows, data=None):
        data = data or [energy()]
        return sample.catalogue_matches(list(rows), [base(**{
            "variant": row["codevarianttgk"], "version": row["codeuitvoeringtgk"]})
            for row in data], data)

    def test_type_prefix_and_punctuation_are_ignored(self):
        report = self.match(catalogue("7-AB01X"), catalogue("7AB01Y"))
        self.assertEqual(report["rows_matched"], 1)
        self.assertEqual(report["power_agrees_everywhere"], 1)

    def test_a_different_power_is_not_agreement(self):
        report = self.match(catalogue("7AB01X", power="120"), catalogue("7AB01X", power=""))
        self.assertEqual((report["rows_matched"], report["power_differs_everywhere"],
                          report["power_unknown"]), (2, 1, 1))

    def test_several_engine_speeds_stay_ambiguous(self):
        report = self.match(catalogue("7AB01X"), data=[energy(), energy(speed="6000")])
        self.assertEqual(report["one_engine_speed"], 0)
        self.assertEqual(report["several_engine_speeds"], 1)

    def test_short_codes_are_not_matched(self):
        report = self.match(catalogue("7A1"), data=[energy(variant="A", version="1")])
        self.assertEqual(report["rows_matched"], 0)


class LabellingTest(unittest.TestCase):
    def test_repeats_missing_and_shared_names(self):
        report = sample.labelling([label(), label(), label(power="90,000"),
                                   label("ELECTRIC", use="", co2="", power="", name="WATT")])
        self.assertEqual((report["rows"], report["distinct_rows"]), (4, 3))
        self.assertEqual(report["make_and_name_shared"], 1)
        self.assertEqual(report["missing"]["Puissance maximale"], 1)
        self.assertEqual(report["co2_per_litre"], {"ESSENCE": 22.7})


class TorqueTest(unittest.TestCase):
    def test_couplings_and_dates_are_not_torque(self):
        names = ["maximumkoppel", "afstand_hart_koppeling", "massa_koppelpunt",
                 "afschrijvingsmoment", "Couple maxi", "torque_nm"]
        self.assertEqual(sample.torque_columns(names),
                         ["maximumkoppel", "Couple maxi", "torque_nm"])


if __name__ == "__main__":
    unittest.main()
