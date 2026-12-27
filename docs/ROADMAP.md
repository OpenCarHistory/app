# Development plan · OpenCarHistory

[Specification](SPEC.md) · [Open issues](https://github.com/OpenCarHistory/app/issues) · [Organization projects](https://github.com/orgs/OpenCarHistory/projects)

Versions are working targets. GitHub is authoritative for current status. A study may end in a reasoned postponement. Conditional features must not block the manual journey. Issue titles are translated here and may still be in French on GitHub.

## Where to start

- **Data** · [#1](https://github.com/OpenCarHistory/app/issues/1) to qualify the sources and [#3](https://github.com/OpenCarHistory/app/issues/3) to stabilise how records are represented. Then integrate a second edition with #4.
- **Buyer journey** · Start with [#2](https://github.com/OpenCarHistory/app/issues/2), then do #13 so that supporting documents can be requested as soon as a listing is read. Entry of the roadworthiness inspection (#15) and HistoVec (#14) can start once the temporary file (#12) exists.
- **Measurements** · [#8](https://github.com/OpenCarHistory/app/issues/8) sets the mobile baseline before any additional imports.

**First useful demonstration.** At the end of the v0.5 journey, show a file without a definite record, a latest inspection and two conflicting readings. Correct the value, then check the remaining questions. This journey must stay available even without automatic PDF reading or a recall catalogue.

## Order and initial effort

S is a limited change, M a change with several cases to test and L a change to split up before implementation. Dependencies are functional prerequisites. Priorities can still be changed in GitHub.

### v0.2 · Make public records reliable and extend them

| Issue | Priority | Effort | Depends on |
|---|---|---|---|
| [#1 Map French and European automotive sources](https://github.com/OpenCarHistory/app/issues/1) | High | M | — |
| [#2 Define and test the privacy limits of the buyer journey](https://github.com/OpenCarHistory/app/issues/2) | High | M | — |
| [#3 Version the record schema and its provenance](https://github.com/OpenCarHistory/app/issues/3) | High | M | — |
| [#4 Integrate a 2014 ADEME archive while keeping March 2015](https://github.com/OpenCarHistory/app/issues/4) | High | M | #1, #3 |
| [#5 Automate catalogue quality checks](https://github.com/OpenCarHistory/app/issues/5) | High | M | #3 |
| [#6 Assess recent catalogues and performance data](https://github.com/OpenCarHistory/app/issues/6) | Medium | M | #1 |
| [#7 Show the source and limits of each technical record](https://github.com/OpenCarHistory/app/issues/7) | High | S | #3 |
| [#8 Measure size and loading time on mobile](https://github.com/OpenCarHistory/app/issues/8) | Medium | S | — |

### v0.3 · Go from the listing to a temporary file

| Issue | Priority | Effort | Depends on |
|---|---|---|---|
| [#9 Search by CNIT or model and filter versions](https://github.com/OpenCarHistory/app/issues/9) | High | M | #3, #7 |
| [#10 Guide users through the registration certificate and resolve ambiguities](https://github.com/OpenCarHistory/app/issues/10) | High | S | #9 |
| [#11 Compare two versions and explain technical differences](https://github.com/OpenCarHistory/app/issues/11) | Medium | M | #7, #9 |
| [#12 Create a temporary, erasable comparison file](https://github.com/OpenCarHistory/app/issues/12) | High | M | #2 |

### v0.4 · Record the seller's supporting documents

| Issue | Priority | Effort | Depends on |
|---|---|---|---|
| [#13 Prepare the HistoVec request to send to the seller](https://github.com/OpenCarHistory/app/issues/13) | High | S | #2 |
| [#14 Enter and confirm events from HistoVec](https://github.com/OpenCarHistory/app/issues/14) | High | M | #12 |
| [#15 Record the result and mileage of the roadworthiness inspection](https://github.com/OpenCarHistory/app/issues/15) | High | M | #12 |
| [#16 Compare document identifiers locally](https://github.com/OpenCarHistory/app/issues/16) | Medium | S | #12 |

### v0.5 · Prepare the decision to travel

| Issue | Priority | Effort | Depends on |
|---|---|---|---|
| [#17 Build a verifiable timeline for each vehicle](https://github.com/OpenCarHistory/app/issues/17) | High | M | #14, #15 |
| [#18 Flag mileage inconsistencies without concluding fraud](https://github.com/OpenCarHistory/app/issues/18) | High | M | #17 |
| [#19 Generate a checklist before travelling](https://github.com/OpenCarHistory/app/issues/19) | High | M | #13, #17, #18 |

### v0.6 · Point to official recalls

| Issue | Priority | Effort | Depends on |
|---|---|---|---|
| [#20 Check the recall coverage of RappelConso and Safety Gate](https://github.com/OpenCarHistory/app/issues/20) | High | M | #1 |
| [#21 Prepare a local catalogue of reusable recall campaigns](https://github.com/OpenCarHistory/app/issues/21) | Medium | M | #20, #5 |
| [#22 Present possible recalls and the manufacturer check](https://github.com/OpenCarHistory/app/issues/22) | Medium | M | #20, #9 |

### v0.7 · Assess optional local extraction

| Issue | Priority | Effort | Depends on |
|---|---|---|---|
| [#23 Study local PDF reading on phones](https://github.com/OpenCarHistory/app/issues/23) | Medium | M | #2, #14, #15 |
| [#24 Preview and confirm fields extracted from a document](https://github.com/OpenCarHistory/app/issues/24) | Low | L | #23, #17 |

### v0.8 · Review and export the summary

| Issue | Priority | Effort | Depends on |
|---|---|---|---|
| [#25 Compose a readable one-page purchase summary](https://github.com/OpenCarHistory/app/issues/25) | High | M | #19, #7 |
| [#26 Export the report as a PDF on the device](https://github.com/OpenCarHistory/app/issues/26) | Medium | M | #25, #2 |

### v0.9 · Use the app on the move

| Issue | Priority | Effort | Depends on |
|---|---|---|---|
| [#27 Make the essential journey usable offline after loading](https://github.com/OpenCarHistory/app/issues/27) | Medium | L | #8, #12 |
| [#28 Offer Web installation on iPhone and Android](https://github.com/OpenCarHistory/app/issues/28) | Medium | M | #27 |
| [#29 Check the accessibility and usability of the mobile journey](https://github.com/OpenCarHistory/app/issues/29) | High | M | #19, #25 |

### v1.0 · Validate and publish the first stable version

| Issue | Priority | Effort | Depends on |
|---|---|---|---|
| [#30 Verify that no file data leaves the device](https://github.com/OpenCarHistory/app/issues/30) | High | M | #16, #25, #27 |
| [#31 Replay the purchase scenarios before production](https://github.com/OpenCarHistory/app/issues/31) | High | M | #5, #19, #25, #29, #30 |
| [#32 Prepare the v1.0 release and rollback](https://github.com/OpenCarHistory/app/issues/32) | High | S | #31 |
