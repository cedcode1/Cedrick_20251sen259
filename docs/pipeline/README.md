# Student-drawn data pipeline

The lecturer requires the student to draw the pipeline personally in draw.io, Lucidchart or Canva. This worksheet supplies factual content for the drawing. Export it as `docs/pipeline/data_pipeline.png` and include it on slide 9. The uploaded AI-assisted reference now occupies that path for convenient review; the personally drawn assessed replacement remains pending.

| Stage | Phase | Content |
|---|---|---|
| 1. Data source | 0/II | NISR-attributed 2019 List of Villages, redistributed as five JSON files, 3,071,434 bytes, CC BY 4.0. [Dataset card](../../data/dataset_card.md), [raw files](../../data/raw/provinces/). |
| 2. Quality and design | II | 17,409 units. Seven repeated-name groups contain 14 distinct village records. Preserve IDs. UNF → 1NF → 2NF → 3NF, [ERD](../design/erd.png) and [dictionary](../design/data_dictionary.md). |
| 3. Database | III | MON_20251SEN259_CEDRICK_AB_DB, CEDRICK_ADMIN, ABANY_DATA, ABANY_IDX and ABANY_TEMP. |
| 4. Clean and load | IV | Derive staging CSV, load text with SQL*Loader, validate parent links and dates, load parent-first. |
| 5. Business logic | V | Procedures, functions, package specification/body, explicit cursor, BULK COLLECT, FORALL and window analyses. Historical workflow routines are preserved in source; final runtime uses the single-operator APIs. |
| 6. Rules and audit | VI | Holiday/weekday policy for employee DML, simple and compound triggers, P6_DML_AUDIT and restricted privileges. Autonomous audit records attempts. |
| 7. Innovation | VII | Node.js, Express and Handlebars call Oracle through node-oracledb. Citizen facade and restricted operator service preserve database decisions. |
| 8. Results | VII | Location search, scheduled duty contacts or 112 fallback. One operator reports and restores unavailability; the worker seeks replacements. |

Draw arrows in order. Label the separate fictional personnel input to business logic and scheduling. Show the two 12-hour Kigali shifts and that scheduled duty does not prove physical presence. Use the [acceptance record](../SINGLE_OPERATOR_ACCEPTANCE.md) for observed counts. Explain each arrow in your own words and end with the academic demonstration boundary.

## Uploaded reference (not a student-drawn submission)

[AI-assisted reference diagram](data_pipeline.png). This image is retained byte-for-byte at the lecturer's requested path for review. It is not the student-drawn assessed PNG and does not satisfy that requirement. Replace it with your own diagram before submission. See the [defence practice questions](../presentation/PHASE7_DEFENCE_PRACTICE.md).
