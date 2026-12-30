# Catalogue records · schema v1

An edition corresponds to a frozen resource, in its original order. Each edition has its own file, [March 2015](../assets/ademe.json) and [March 2014](../assets/ademe-2014-03.json), a JSON array without a header. The `march2015` and `march2014` descriptors in [the reader](../lib/car.dart) explicitly link the file, the label and the schema version. The version describes the structure, independently of the date of the data.

| Identifier | Rule | Example |
|---|---|---|
| Source | Stable provider code, without a slash | `ademe` |
| Edition | Code unique within the source, without a slash | `2015-03` (edition 40), `2014-03` |
| Row | Source, edition and rank in the array **before** any search or sort, starting at 1 | `ademe/2015-03/1` |

Keep the rank even if two rows are identical. A CNIT or TVV is used to find candidates. Row identity proves no vehicle identity. A CNIT present in both editions gives one row for each, and neither replaces the other. The edition date dates neither manufacture nor registration.

## Contract for the eleven positions

The [converter](../tools/catalog.py) selects the CSV columns by name in the order of `FIELDS`, strips leading and trailing spaces and deduplicates nothing. `Car.raw` keeps all eleven **strings** in an unmodifiable list, including codes and decimal separators. The original CSV is not reconstructed.

| JSON index | CSV column, March 2015 | CSV column, March 2014 | Dart accessor | Interpretation |
|---|---|---|---|---|
| 0 | lib_mrq_doss | lib_mrq | make | Make, required text |
| 1 | dscom | dscom | name | Commercial name, required text |
| 2 | cnit | cnit | cnit | CNIT, required text |
| 3 | energ | cod_cbr | energyCode | Fuel code, text. An unknown code is displayed as is |
| 4 | puiss_max | puiss_max | kw | Maximum power in kW, decimal |
| 5 | masse_ordma_min | masse_ordma_min | mass | Minimum mass in running order in kg, positive decimal |
| 6 | masse_ordma_max | masse_ordma_max | maxMass | Maximum mass in running order in kg, positive decimal |
| 7 | conso_mixte | conso_mixte | consumption | Type-approved combined consumption in L/100 km, decimal |
| 8 | co2_mixte | co2 | co2 | Combined CO₂ in g/km, decimal |
| 9 | typ_boite_nb_rapp | typ_boite_nb_rapp | gearbox | Gearbox and gears code, text |
| 10 | tvv | tvv | tvv | Type, variant, version, text |

- **Structure** — a root other than a non-empty array, a short or long row, a non-text cell (even `null`) or an empty required text invalidates the dataset. No partial result. The interface says that the catalogue is unavailable. A CSV column outside the selection is ignored during conversion. An extra JSON column has no defined meaning in v1 and causes a rejection.
- **Absence** — an empty string in an optional position. A non-empty string without a valid numeric interpretation remains identifiable in `raw`. In both cases the measurement is `null` and the interface shows "Non renseigné" (not provided). The dataset does not make it possible to distinguish systematically between "not applicable" and "unknown".
- **Decimals** — digits, optionally followed by a point or comma and more digits. Reject negative or non-finite values and zero masses. A zero for consumption or emissions remains zero. No implicit conversion of unit or cycle.
- **Rounding noise, March 2014 only** — the archive prints single-precision numbers, such as `11,30000019`. The converter keeps the shortest decimal stored as the same single-precision number, `11,3`. This leaves at most one decimal in the whole edition. Values without a comma are untouched, and March 2015 is not concerned.
- **Calculations** — metric horsepower = kW × 1.3596216173. ch/t ratio = metric horsepower × 1,000 / minimum mass in kg, with no intermediate rounding. The upper bound never replaces a missing lower bound. Show the minimum mass alone if the upper bound is missing or identical. Do not show an inverted range. For a hybrid, do not infer a combined power.

## Compatibility and revision

The local check verifies the counts of each edition and the checksum of its frozen JSON, which differs from that of the ZIP. Swapped text columns or a sort may be invisible to the positional reader. The checksum at preparation time protects against this drift. Reading in the browser checks the structure without recalculating the checksum.

- **New edition** — give it its own descriptor and a separate file, including a correction that changes the rows or their order. Freeze the checksums, rights, units and mappings. Decode separately before combining candidates. An incompatible structure requires a new reader and a new explicit version. Reject an unknown version.
- **#5** — for each edition, check the original columns, invalid or missing values, unknown codes, inconsistent bounds and collisions. Both mass values remain independently accessible. Statistical checks must not renumber the rows.
- **#7** — read the provenance on each record through `car.edition`. Complete the descriptors with verified public references and notices before exposing several editions together.

Replay the local tests and compilation with `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh` after the [setup](../README.md). The tests use the bundled datasets and fictional editions, without access to a remote catalogue.

## Quality by edition

`python3 tools/catalog.py` prints one aggregated JSON report per edition offline, also run by `tools/check.sh` with the synthetic tests. Each report also gives the frozen address, checksums, licence and credit.

| | March 2015 | March 2014 |
|---|---:|---:|
| Rows | 20,880 | 55,044 |
| Distinct CNIT codes | 20,819 | 54,982 |
| CNIT codes on two rows | 61 | 62 |
| Rows without power | 56 (0.2682%) | 0 |
| Rows without combined consumption and CO₂ | 56 (0.2682%) | 34 (0.0618%), all electric |
| Archive SHA-256 | `ffd87cbc…cd315f` | `fe1c117a…0d4402` |
| JSON SHA-256 | `f390fb0b…14043d` | `62d91ef1…34e463` |

The other fields are filled in across both datasets. The full values are in the [converter](../tools/catalog.py). The two editions share 3,914 CNIT codes, for 71,887 distinct codes in all. In March 2014, seven rows are exact repeats and are kept, and Mercedes and Volkswagen account for 49,891 of the rows.

- **Blocking** — structure, missing required key, unreadable or non-finite numeric value, unit suffix, zero mass or inverted bounds, unexpected count or checksum. The message gives the edition, rule and count without copying a row.
- **To examine** — collisions and optional absences are counted, without deletion. A fuel code outside the thirteen codes observed, the same in both editions, raises an alert. The codes listed are not a universal nomenclature.
- **Limit** — numbers must be provided without a suffix in the units of schema v1. The check spots an unexpected suffix, but a number alone does not reveal an implicit change of unit. Check the dataset page before adding any edition.

For a new compatible source, call `audit` separately with its identifier and known codes, then check its own counts and checksums. Never aggregate collisions across editions.

## Importing an edition

```bash
python3 tools/catalog.py                                                     # check both files offline
python3 tools/catalog.py --edition ademe/2014-03 --archive path/to/file.zip  # import a local file
python3 tools/catalog.py --edition ademe/2014-03 --download                  # fetch the frozen address
```

`--archive` requires the edition, so that a file is never taken for another. The checksum, columns, values, counts and result are checked in memory first. The bundled file is replaced in one step at the end. A corrupted or different archive, or an interrupted write, leaves the last valid file untouched.
