# Recent catalogues and performance data

**Measured on 27 December 2026, issue [#6](https://github.com/OpenCarHistory/app/issues/6).** The best open source found for cars newer than March 2015 is the type-approval register of the RDW, the Dutch vehicle authority. It gives power, the engine speed at maximum power, mass and separate NEDC and WLTP values, under a free licence, with a key made of the type-approval number, variant and version. **No source examined publishes torque or its engine-speed range.** Keep them as "Non renseigné" (not provided) unless a document gives them, and never calculate them from maximum power.

Nothing is imported into the app yet. The [proposed first import](#proposed-first-import) lists what has to exist before.

## Datasets compared

| | ADEME Car Labelling | RDW type-approval register | European Environment Agency |
|---|---|---|---|
| Page | [data.gouv.fr](https://www.data.gouv.fr/datasets/ademe-car-labelling) | [opendata.rdw.nl](https://opendata.rdw.nl/), tables named "TGK" | [new-car CO₂ monitoring](https://www.eea.europa.eu/en/datahub/datahubitem-view/fa8b1229-3db6-495d-b18e-9c9b3267c02b) |
| Status | Whole file measured | Two samples measured | **Not measured**, data servers down (HTTP 503) |
| Coverage | New cars on sale in France now. 2,309 distinct rows, 37 makes, no older edition on the page | EU approvals held by the RDW, 1993 to 2026. 2,953,223 rows for passenger cars, 1,310,364 of them since April 2015 | New registrations, 2010 to 2025 |
| Limit of coverage | 41% of rows are BMW or MINI, one Land Rover, two Tesla | Dutch register, so French availability is not stated. Few recent rows: 319,484 for 2019, 13,246 for 2025 (M1) | To be measured |
| Power | kW. Missing on all 122 electric rows. For the plug-in hybrids checked, the engine alone | kW, net. For electric motors, a separate 30-minute power | kW according to its documentation as quoted by a search engine |
| Torque | **None** | **None** | None seen in the field lists quoted by a search engine |
| Engine speed | None | At maximum power, rpm, minimum and maximum | None seen in the same lists |
| Mass | Running order, kg, minimum and maximum | Running order, kg, minimum and maximum | Running order and WLTP test mass, same reservation |
| Consumption, CO₂ | Combined and four speed phases, minimum and maximum | Combined, NEDC and WLTP in separate columns, weighted values apart | NEDC and WLTP in separate columns, same reservation |
| Cycle | Not named. The four phases are those of WLTP | Named in each column | Named in each column |
| Licence | Licence Ouverte 2.0 | CC0, in the metadata of each table | CC BY |
| Identifier | **None.** 346 of the 617 make and name pairs cover several rows | Type-approval number with its extension, variant, version, revision | Type-approval number, type, variant, version |
| Update | File replaced, declared twice a year | Daily, no archived edition | Yearly, provisional then final |
| Cost | Free, no key | Free, no key | Free |

- **Units** · The [ADEME glossary](https://data.ademe.fr/datasets/ademe-car-labelling) gives no unit for consumption. Combined CO₂ divided by combined consumption gives 22.7 for petrol and 26.2 for diesel, which fits g/km and L/100 km. The RDW [glossary](https://opendata.rdw.nl/d/gska-f75a), dated 12 March 2024, defines the columns but gives no unit for power or consumption either. Agreement with ADEME power in kW is measured below.
- **Error to know** · In Car Labelling, `Essai CO2 type 1` holds the CO test result, not CO₂. Some names contain damaged accented characters.
- **Never use** the RDW tables named "Gekentekende voertuigen". They list individual cars with their licence plate.

## Is torque available?

| Where | Looked at | Torque | Engine speed |
|---|---|---|---|
| ADEME March 2015 | 11 fields kept | No | No |
| Car Labelling | 52 columns, 2,309 rows, names included | No | No |
| RDW portal | Column names of the 77 tables listed | No | At maximum power only |

In the RDW samples, power and engine speed are filled in together on 61,791 of 61,814 combustion rows (99.96%) for French approvals and 22,014 of 22,017 for recent ones. The speed is a range on 1,088 and 7,020 of them. **It is the speed where power peaks. It is not the range where torque is available**, and it must be labelled as such.

At a given speed, torque in Nm is 9,549 × kW ÷ rpm. Applied here, this gives only the torque at maximum power, which for a turbo engine can be far below the maximum torque. Do not show it as the car's torque. The value and its range still come from the manufacturer's sheet for the exact variant.

## Can a recent row be matched?

**From the registration certificate, yes.** The RDW key uses the type-approval number, variant and version. Two rules follow from the French approvals sample:

- **Keep the extension**, the part after the last `*`. 6,566 versions appear under several extensions. For 199 of them (3%), power, engine speed or energy differs.
- **Keep the revisions.** 7,977 versions have several. Only 4 change power, engine speed or energy.

**With the March 2015 catalogue, partly.** The CNIT is absent, but the end of the ADEME TVV is often the RDW variant followed by its version. A code match alone proves nothing, as the second sample shows. It holds approvals under a regulation of 2018, which no car of March 2015 can have.

| Sample | Rows matched, of 20,880 | Power within 1 kW everywhere | Somewhere | Nowhere | Power missing |
|---|---:|---:|---:|---:|---:|
| French approvals, Directive 2007/46 | 425 | 404 | 16 | 5 | 0 |
| All approvals, Regulation 2018/858 | 81 | 0 | 0 | 78 | 3 |

All 81 matches of the second sample are false. A match must therefore also agree on power, and still remains a lead. The first sample covers French approvals only, so 425 is not the share of the catalogue that could be matched. Car Labelling cannot be matched to either.

## NEDC and WLTP

The March 2015 values are NEDC. Recent ones are WLTP. **They measure the same car differently and must never be ranked, averaged or converted together.**

| | NEDC | WLTP |
|---|---|---|
| Parts of the test | Urban and extra-urban | Low, medium, high and extra-high speed |
| First year in the French sample | 2009, start of the sample | 2017 |
| Last year alone in the French sample | 2020 | 2026, end of the sample |
| Values given | Low and high load | Minimum and maximum of the version |

Combustion rows, by the cycle of their combined CO₂ and the first year of their version:

| French sample | NEDC only | WLTP only | Both | Neither |
|---|---:|---:|---:|---:|
| 2009 to 2016 | 23,554 | 0 | 0 | 368 |
| 2017 | 4,024 | 117 | 0 | 106 |
| 2018 | 6,953 | 3,708 | 93 | 87 |
| 2019 | 101 | 7,631 | 1,527 | 107 |
| 2020 to 2022 | 3 | 2,861 | 5,639 | 478 |
| 2023 to 2026 | 0 | 4,034 | 5 | 418 |

- **No fixed factor** · On the rows with both, WLTP CO₂ is 1.20 times NEDC at the median, 1.11 to 1.29 for the middle 80% of 7,264 French rows. For recent approvals it is 1.13, from 1.01 to 1.14 on 3,411 rows. It is even lower than NEDC on 14 and 203 rows. A converted value would be an invention.
- **Two kinds of NEDC** · During the transition, the NEDC value of a car tested under WLTP could be calculated from that test. The Commission's [JRC](https://web.jrc.ec.europa.eu/policy-model-inventory/explore/models/model-co2mpas-print/) describes this tool, according to a search result that was not opened. A late NEDC value is therefore not equivalent to one of 2015 either.
- **The approval year does not give the cycle.** In the French sample, rows of 2017 to 2020 have one, the other or both, and the recent sample still has 68 NEDC-only rows in 2024. Without a stated cycle, show the value as "cycle unknown".
- **Plug-in hybrids** · Weighted values, which assume a charged battery, are in separate columns. Many "neither" rows only have those. Do not mix them with the combined value.

## Proposed first import

**Postponed in the app, defined here so that it can be repeated.** Start with the French passenger-car approvals under Directive 2007/46 whose revision starts in April 2015 or later, just after the bundled edition.

- **Content** · Approval number, variant, version, revision and its date, energy, net power, 30-minute power, engine speed at maximum power, mass, and combined consumption and CO₂ in separate NEDC and WLTP fields. No torque field filled in.
- **Size** · 50,125 rows, 6.1 MB of JSON, 302 kB compressed with gzip. The bundled catalogue is 2.8 MB and 272 kB. The compressed total stays under the [review threshold](PERFORMANCES.md#proposed-review-thresholds), but there is more than twice as much to decode, which was not timed. All authorities together would be about 26 times larger, too much for a site without a server.
- **Repeatable** · The same query sent twice returned identical files. The register changes daily and keeps no editions, so the extract must be frozen with its date and checksum, as for ADEME.

What justifies waiting:

1. **Schema.** [Schema v1](CATALOGUE.md) has one consumption field, no cycle, no range and no engine speed. Loading WLTP values into it would mix the cycles. A new version is needed first, with its interface.
2. **Search.** The user would have to enter the type-approval number, variant and version, which the app does not ask for. Make and commercial name are in other RDW tables, with 297,478 name rows for these approvals.
3. **Coverage.** French approvals leave out cars approved in Germany, Spain and elsewhere, although they are sold in France. The share of the French market covered is unknown.
4. **European data.** It has the same kind of key and states the country of registration, so it may be a better base. Measure it once its servers are back.

Car Labelling is not proposed. It has no identifier, covers only cars on sale new and leaves out electric power.

## Reproduce

The queries read type approvals only, never registered cars. Keep the files out of the repository. Later downloads will differ because the register changes daily.

```bash
rdw() { curl -sS --fail -G "https://opendata.rdw.nl/resource/$1.csv" -o "$2" --data-urlencode "\$where=$3" \
  --data-urlencode "\$select=typegoedkeuringsnummer,codevarianttgk,codeuitvoeringtgk,volgnummerrevisieuitvoering,$4" \
  --data-urlencode '$order=typegoedkeuringsnummer,codevarianttgk,codeuitvoeringtgk,volgnummerrevisieuitvoering,:id' \
  --data-urlencode '$limit=1000000'; }
base=begindatumrevisieuitvoering,voertuigcategorie,massarijklaarondergrens,massarijklaarbovengrens
energy=codeenergiebron,maximumnettovermogenogr,maximumnettovermogenbgr,maximumvermogen30minogr,toerentalmaxnettovermogenogr,toerentalmaxnettovermogenbgr,verbruikgecombineerdnedclaag,co2emisgecombineerdnedclaag,brandstofverbruikgecombwltpogr,co2emisgecombineerdwltpogr
french="starts_with(typegoedkeuringsnummer,'e2*2007/46*')"
recent="typegoedkeuringsnummer like '%*2018/858*%'"
rdw byxc-wwua french-base.csv "$french" "$base"
rdw gr7t-qfnb french-energy.csv "$french" "$energy"
rdw byxc-wwua recent-base.csv "$recent" "$base"
rdw gr7t-qfnb recent-energy.csv "$recent" "$energy"
curl -sS --fail -o rdw-catalog.json 'https://opendata.rdw.nl/api/catalog/v1?domains=opendata.rdw.nl&limit=1000'
curl -sS --fail -o car-labelling.csv https://data.ademe.fr/data-fair/api/v1/datasets/ademe-car-labelling/raw
python3 -B tools/sample_recent.py --car-labelling car-labelling.csv --rdw-catalog rdw-catalog.json \
  --rdw french-base.csv french-energy.csv --rdw recent-base.csv recent-energy.csv
```

| File | Rows | SHA-256 on 27 December 2026 |
|---|---:|---|
| car-labelling.csv | 3,604 | `3e1c25363bebcd910327f617a392fb1bceb9f7a027317a03114d93de70136a0b` |
| french-base.csv | 247,371 | `26bb823d9fda88e5a267f177c86f365b8350d5bbe370a1549436108ab30cc6b7` |
| french-energy.csv | 234,936 | `3f69682050d2a3a7dbe80e7bb41da3b78010dd2d54391533495323adde0528de` |
| recent-base.csv | 65,097 | `c1a21dec002ac8b62a223c93c3e40f3a2e822bcdf646239e04c1044e74a20214` |
| recent-energy.csv | 76,673 | `ee5f51a248c0f1c2ef80849e46c21e2ebcc6820a154aa943147ca8560e1948da` |

[The tool](../tools/sample_recent.py) keeps categories M1 and M1G, prints totals only and is tested on fictional rows. The register-wide counts, the 50,125-row extract and its size were measured separately and are not printed by it.

## What could not be checked

- **European Environment Agency** · `discodata.eea.europa.eu` and `sdi.eea.europa.eu` showed a page announcing a temporary disruption during the whole session. Its columns, size, French share and torque remain unconfirmed.
- **RDW terms on www.rdw.nl** · Not opened. The CC0 licence was read in the metadata of both tables used.
- **Stability of Car Labelling** · Only one edition was available, so changes between editions were not measured.
- **Regulations** · EUR-Lex refuses automated reading. The dates above come from the sample, not from the legal text.
