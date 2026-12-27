"""Comparison of recall sources on synthetic alerts, without any download."""
import json
import unittest

import compare_recalls as compare

FAKE_VIN = "ZZ9" + "0" * 14


def notice(reference="sr/00001/99", brand="étoile", production="01.02.2015 - 03.04.2016$$$$",
           approval="e0*2007/46*0001*02", published="2099-01-12T00:00:00+00:00", **other):
    return {"numero_fiche": reference, "marque_produit": brand,
            "identification_produits": [production], "informations_complementaires": approval,
            "date_publication": published, **other}


def report(*alerts):
    rows = "".join(f"""<notifications><caseNumber>{a.get('reference', 'SR/00001/99')}</caseNumber>
        <publicationDate>{a.get('published', '02-01-2099')}</publicationDate>
        <category><![CDATA[{a.get('category', 'Motor vehicles')}]]></category>
        <brand><![CDATA[{a.get('brand', 'Étoile')}]]></brand>
        <type_numberOfModel><![CDATA[{a.get('approval', 'e0*2007/46*0001*03')}]]></type_numberOfModel>
        <batchNumber/>
        <notifyingCountry>{a.get('country', 'France')}</notifyingCountry>
        <productionDates>{a.get('production', '01.02.2015 - 03.04.2016')}</productionDates>
        </notifications>""" for a in alerts)
    return f"<Safety-Gate>{rows}</Safety-Gate>".encode()


def measure(notices, *alerts):
    return compare.compare(compare.from_rappelconso(notices),
                           compare.from_safety_gate(report(*alerts)))


class FieldTest(unittest.TestCase):
    def test_approval_ignores_extension_case_and_spaces(self):
        self.assertEqual(compare.approvals("E0 * 2007/46 * 0001 * 02, e0*2007/46*0001*15"),
                         {(0, "2007/46", 1)})
        self.assertEqual(compare.approvals("lot 12345"), set())
        self.assertNotEqual(compare.approvals("e0*2007/46*0001*02"),
                            compare.approvals("e0*2007/46*0002*02"))

    def test_precision_of_the_production_period(self):
        for text, expected in (("01.02.2015 - 03/04/2016", "bounds"), ("depuis le 1-2-2015", "one_date"),
                               ("du 1er février 2015 au 3 April 2016", "bounds"),
                               ("mars 2015 à avril 2016", "year_or_month"), ("", "none"),
                               (None, "none"), ("lot 20153", "none"), ("31.02.2015", "year_or_month")):
            self.assertEqual(compare.precision(text), expected, text)

    def test_only_motor_vehicles(self):
        alerts = compare.from_safety_gate(report({}, {"category": "Toys"}))
        self.assertEqual(len(alerts), 1)


class CompareTest(unittest.TestCase):
    def test_same_alert_in_both_sources(self):
        result = measure([notice()], {})
        self.assertEqual(result["shared_references"], 1)
        self.assertEqual(result["shared_notified_by_france"], 1)
        self.assertEqual(result["rappelconso"]["approval_and_bounds"], 1)
        self.assertEqual(result["days_after_safety_gate"],
                         {"shortest": 10, "median": 10, "longest": 10})
        for field in ("different_brand", "different_approvals", "different_full_dates"):
            self.assertEqual(result[field], 0, field)

    def test_correction_made_in_one_source_only(self):
        result = measure([notice()], {"production": "01.02.2015 - 30.06.2017",
                                      "approval": "e0*2007/46*0009*00"})
        self.assertEqual(result["different_full_dates"], 1)
        self.assertEqual(result["different_approvals"], 1)

    def test_alert_missing_from_one_source(self):
        result = measure([notice(), notice(reference="sr/00002/99")],
                         {}, {"reference": "SR/00003/99", "country": "Germany"},
                         {"reference": "SR/00004/98"})
        self.assertEqual(result["only_rappelconso"], 1)
        # 98 is outside the years RappelConso covers here, so its absence means nothing.
        self.assertEqual(result["only_safety_gate_same_years"], 1)
        self.assertEqual(result["only_safety_gate_notified_by_france"], 0)

    def test_empty_sources(self):
        result = measure([])
        self.assertEqual(result["shared_references"], 0)
        self.assertIsNone(result["days_after_safety_gate"])

    def test_vin_is_counted_and_never_reported(self):
        result = measure([notice(modeles_ou_references=f"nova niv {FAKE_VIN}")],
                         {"production": f"01.02.2015 - 03.04.2016 VIN {FAKE_VIN}"})
        self.assertEqual(result["rappelconso"]["contains_vin"], 1)
        self.assertEqual(result["safety_gate"]["contains_vin"], 1)
        self.assertNotIn(FAKE_VIN, json.dumps(result))


if __name__ == "__main__":
    unittest.main()
