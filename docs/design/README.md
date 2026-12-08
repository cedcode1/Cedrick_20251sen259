# Phase II — Data Sourcing, Normalization and Logical Design

## Required deliverables

- [Dataset card with source and data-quality counts](../../data/dataset_card.md)
- [Unchanged original raw JSON sources](../../data/raw/provinces/)
- [UNF → 1NF → 2NF → 3NF and complete source-field mapping](normalization.md)
- [Original Phase II logical ERD, crow's-foot notation](phase2_logical_erd.png)
- [Original Phase II diagram source (Graphviz)](phase2_logical_erd.dot)
- [Logical data dictionary](data_dictionary.md)

## Summary of the verified source
- **17,409** real administrative units from the 2019 source edition: **5** provinces, **30** districts, **416** sectors, **2,142** cells and **14,816** villages.
- **6** related target tables including source-snapshot lineage.
- No duplicate IDs or missing parent links. **7** duplicate village-name groups within the same cell require later investigation.
- The older 451-record Open Admin Data dataset remains in the repository for Phase 0. Do not join its IDs to the new source without a crosswalk.

## Five-minute in-class demonstration

1. Open `data/raw/provinces/umujyi-wa-kigali.json` in a JSON viewer.
2. Locate `village-11010102` with name `Gihanga` and `nep = GE`.
3. Follow its enclosing cell `Akabahizi`, sector `Gitega`, district `Nyarugenge`, province `Umujyi wa Kigali`.
4. Open `normalization.md` and show the first 1NF row with the complete flattened lineage.
5. Open `phase2_logical_erd.png` and show that in 3NF `VILLAGE` stores `cell_id` rather than copying all parent names; follow FK `VILLAGE → CELL → SECTOR → DISTRICT → PROVINCE → SOURCE_SNAPSHOT`.
6. Show `data_dictionary.md` for PK/FK cardinality and source date. Explain 7 duplicate same-cell village-name groups and why IDs, not names, are the keys.

**Limitation:** These are 2019-era administrative records, not real-time officer or emergency locations. No real officer data was included.

## Preserving the Phase II submission after Phase IV

The exact original Phase II ERD is retained in [phase2_logical_erd.png](phase2_logical_erd.png) and [phase2_logical_erd.dot](phase2_logical_erd.dot). The lecturer's Phase IV deliverable uses [erd.png](erd.png) and the editable [erd.drawio](erd.drawio), which extend the physical design with one data-quality review table. The six original real geography/source tables are unchanged in meaning.

## Phase IV — final physical ERD includes the full product, not only geography

The canonical [Phase IV ERD PNG](erd.png) and editable [draw.io ERD](erd.drawio) now cover **20 permanent tables**: 7 geography/source/review tables plus **13 operational citizen/authority tables**, with 26 FKs. The [full physical data dictionary](data_dictionary.md) describes every additional operational column. The original six source/geographic tables from Phase II remain preserved, and the original exact Phase II diagram is archived separately.

**Important:** A source geography-only diagram misses the central ABANYERONDO business requirement, where a citizen selects an area and sees only approved, supervisor-verified, currently active duty contacts. The supporting Oracle source code is in [database/ddl/05–09](../../database/ddl/) and acceptance tests in [citizen-flow tests](../../database/tests/11_citizen_flow_tests.sql). Those scripts still require real local Oracle compilation and execution. The permanent [citizen-first acceptance contract](../requirements/project_scope.md#permanent-non-negotiable-citizen-first-end-to-end-coverage) must be used in all future phases.
