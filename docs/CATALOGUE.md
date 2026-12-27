# Catalogue records · schema v1

An edition corresponds to a frozen resource, in its original order. The [ADEME](../assets/ademe.json) file remains a JSON array without a header. The `march2015` descriptor in [the reader](../lib/car.dart) explicitly links the file, the label and the schema version. The version describes the structure, independently of the date of the data.

| Identifier | Rule | Example |
|---|---|---|
| Source | Stable provider code, without a slash | `ademe` |
| Edition | Code unique within the source, without a slash | `2015-03` (edition 40) |
| Row | Source, edition and rank in the array **before** any search or sort, starting at 1 | `ademe/2015-03/1` |

Keep the rank even if two rows are identical. A CNIT or TVV is used to find candidates. Row identity proves no vehicle identity. The edition date dates neither manufacture nor registration.

## Contract for the eleven positions

The [converter](../tools/catalog.py) selects the CSV columns by name in the order of `FIELDS`, strips leading and trailing spaces and deduplicates nothing. `Car.raw` keeps all eleven **strings** in an unmodifiable list, including codes and decimal separators. The original CSV is not reconstructed.

| JSON index | CSV column | Dart accessor | Interpretation |
|---|---|---|---|
| 0 | lib_mrq_doss | make | Make, required text |
| 1 | dscom | name | Commercial name, required text |
| 2 | cnit | cnit | CNIT, required text |
| 3 | energ | energyCode | Fuel code, text. An unknown code is displayed as is |
| 4 | puiss_max | kw | Maximum power in kW, decimal |
| 5 | masse_ordma_min | mass | Minimum mass in running order in kg, positive decimal |
| 6 | masse_ordma_max | maxMass | Maximum mass in running order in kg, positive decimal |
| 7 | conso_mixte | consumption | Type-approved combined consumption in L/100 km, decimal |
| 8 | co2_mixte | co2 | Combined CO₂ in g/km, decimal |
| 9 | typ_boite_nb_rapp | gearbox | Gearbox and gears code, text |
| 10 | tvv | tvv | Type, variant, version, text |

- **Structure** — a root other than a non-empty array, a short or long row, a non-text cell (even `null`) or an empty required text invalidates the dataset. No partial result. The interface says that the catalogue is unavailable. A CSV column outside the selection is ignored during conversion. An extra JSON column has no defined meaning in v1 and causes a rejection.
- **Absence** — an empty string in an optional position. A non-empty string without a valid numeric interpretation remains identifiable in `raw`. In both cases the measurement is `null` and the interface shows "Non renseigné" (not provided). The dataset does not make it possible to distinguish systematically between "not applicable" and "unknown".
- **Decimals** — digits, optionally followed by a point or comma and more digits. Reject negative or non-finite values and zero masses. A zero for consumption or emissions remains zero. No implicit conversion of unit or cycle.
- **Calculations** — metric horsepower = kW × 1.3596216173. ch/t ratio = metric horsepower × 1,000 / minimum mass in kg, with no intermediate rounding. The upper bound never replaces a missing lower bound. Show the minimum mass alone if the upper bound is missing or identical. Do not show an inverted range. For a hybrid, do not infer a combined power.

## Compatibility and revision

The local check verifies the March 2015 counts (20,880 rows, 20,819 distinct CNIT codes) and the checksum of the frozen JSON, which differs from that of the ZIP. Swapped text columns or a sort may be invisible to the positional reader. The checksum at preparation time protects against this drift. Reading in the browser checks the structure without recalculating the checksum.

- **#4** — give each new edition its own descriptor and a separate file, including a correction that changes the rows or their order. Freeze the checksums, rights, units and mappings. Decode separately before combining candidates. An incompatible structure requires a new reader and a new explicit version. Reject an unknown version.
- **#5** — for each edition, check the original columns, invalid or missing values, unknown codes, inconsistent bounds and collisions. Both mass values remain independently accessible. Statistical checks must not renumber the rows.
- **#7** — read the provenance on each record through `car.edition`. Complete the descriptors with verified public references and notices before exposing several editions together.

Replay the local tests and compilation with `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh` after the [setup](../README.md). The tests use the bundled dataset and two fictional editions, without access to a remote catalogue.

## Quality by edition

`python3 tools/catalog.py` produces an aggregated JSON report offline, also run by `tools/check.sh` with the synthetic tests. For March 2015: 20,880 rows, 20,819 distinct CNIT codes and 61 shared codes. Power, combined consumption and CO₂ are each missing on 56 rows (0.2682%). The other eight fields are filled in across the whole dataset.

- **Blocking** — structure, missing required key, unreadable or non-finite numeric value, unit suffix, zero mass or inverted bounds, unexpected count or checksum. The message gives the edition, rule and count without copying a row.
- **To examine** — collisions and optional absences are counted, without deletion. A fuel code outside the thirteen codes observed in this edition raises an alert. The codes listed are not a universal nomenclature.
- **Limit** — numbers must be provided without a suffix in the units of schema v1. The check spots an unexpected suffix, but a number alone does not reveal an implicit change of unit. Check the dataset page before adding any edition.

For a new compatible source, call `audit` separately with its identifier and known codes, then check its own counts and checksums. Never aggregate collisions across editions.
