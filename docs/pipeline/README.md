# Owner-drawn data pipeline — Phase VII Task 3

The lecturer explicitly requires the student to draw this in draw.io, Lucidchart or Canva. This file is a factual drawing worksheet, not a submitted diagram. Open draw.io and draw eight connected boxes in two rows of four (or a single left-to-right flow), numbered 1–8. Use arrows in process order; use a separate dashed arrow from synthetic personnel snapshots to the business logic box, so real geography is never confused with synthetic personnel.

| Box | Title | Text to write inside / beside the box |
|---|---|---|
| 1 | Data source (0/II) | NISR-attributed 2019 Rwanda hierarchy; redistributor rwanda-admin; CC BY 4.0; 5 JSON files, 3,071,434 bytes, 17,409 units; data/raw/provinces/ |
| 2 | Quality & design (II) | 0 duplicate IDs; 7 same-cell repeated-name groups/14 rows; 44 uppercase sector names; UNF → 1NF → 2NF → 3NF; ERD, data dictionary |
| 3 | Database (III) | MON_20251SEN259_CEDRICK_AB_DB; CEDRICK_ADMIN; ABANY_DATA / ABANY_IDX / ABANY_TEMP |
| 4 | Clean & load (IV) | Python derived CSV → SQL*Loader text staging → validation/date conversion → parent-first relational load; preserve distinct village IDs |
| 5 | Business logic (V) | Procedures/functions; PKG_P5_PERSONNEL_INTAKE cursor + BULK COLLECT/FORALL; roster/workflow packages; ROW_NUMBER/LAG/SUM/DENSE_RANK |
| 6 | Rules & audit (VI) | HOLIDAYS; weekday/holiday employee guard; simple + compound triggers; P6_DML_AUDIT; autonomous audit; least privilege |
| 7 | Innovation (VII) | Node.js / Express / Handlebars → node-oracledb → public or workflow PL/SQL facade; two localhost portals |
| 8 | Results (VII) | Scheduled duty contact or 112; one operator reports availability exceptions; automatic replacement and audit evidence |

Below box 1 include the source link https://github.com/Derrick-MUGISHA/Rwanda-Province-District-Sector-Cell-Village---in-Rwanda or a readable source note linking to data/dataset_card.md. Label the dashed secondary input: "Synthetic signed staff feed / pinned practice roster — no real personnel". End with "Academic demo, no real dispatch".

Use original project labels. Do not report Phase VI PASS or actual national import unless verified. Export your own drawing as `data_pipeline.png` into this folder (prefer wide 16:9, clear readable text) and insert that exact image on slide 9. Save editable .drawio source optionally. Explain how each arrow connects to actual code. Check every box against the source and local results.

The final system schedules 06:00–18:00 and 18:00–06:00 Kigali shifts. The historical Phase V/VI approval workflow remains in the archive. Use the current acceptance results and draw the final pipeline personally.
