# Phase II — Logical Data Dictionary (3NF)

**Scope:** Real administrative geography from five untouched 2019-edition source JSON files. Six related tables: `SOURCE_SNAPSHOT`, `PROVINCE`, `DISTRICT`, `SECTOR`, `CELL`, `VILLAGE`. **No Oracle data types or sizes** in Phase II, as required by the lecturer.

## SOURCE_SNAPSHOT — five original files

| Column | Meaning | Required? | Key / unique? |
|---|---|---|---|
| `snapshot_id` | Stable internal source-file key, derived from province filename | Yes | **PK, unique** |
| `country` | Original root `country` | Yes | No |
| `source_title` | Root `source`, citation/title of raw data | Yes | No |
| `source_date` | Root `sourceDate`, original source edition date | Yes | No |
| `source_version` | Root `version`, package version | Yes | No |
| `dataset_version` | Root `dataVersion` | Yes | No |
| `license` | Root data licensing label | Yes | No |
| `code_standard` | Root `codeStandard` claim, preserved verbatim | Yes | No |
| `original_filename` | Exact filename of original JSON | Yes | Unique |
| `source_url` | URL used to retrieve original JSON | Yes | Unique |
| `original_git_sha` | Git blob ID for byte-for-byte source copy | Yes | Unique |

## PROVINCE — five rows

| Column | Meaning | Required? | Key / unique? |
|---|---|---|---|
| `province_id` | Original `provinces[].id` | Yes | **PK, unique** |
| `province_name` | Original province name | Yes | No |
| `snapshot_id` | Source file containing this province | Yes | **FK → SOURCE_SNAPSHOT.snapshot_id** |

## DISTRICT — 30 rows

| Column | Meaning | Required? | Key / unique? |
|---|---|---|---|
| `district_id` | Original district ID | Yes | **PK, unique** |
| `district_name` | Original district name | Yes | No |
| `province_id` | Its enclosing province ID | Yes | **FK → PROVINCE.province_id** |

## SECTOR — 416 rows

| Column | Meaning | Required? | Key / unique? |
|---|---|---|---|
| `sector_id` | Original sector ID | Yes | **PK, unique** |
| `sector_name` | Original sector name, including source case | Yes | No |
| `district_id` | Its enclosing district ID | Yes | **FK → DISTRICT.district_id** |

## CELL — 2,142 rows

| Column | Meaning | Required? | Key / unique? |
|---|---|---|---|
| `cell_id` | Original cell ID | Yes | **PK, unique** |
| `cell_name` | Original cell name | Yes | No |
| `sector_id` | Its enclosing sector ID | Yes | **FK → SECTOR.sector_id** |

## VILLAGE — 14,816 rows

| Column | Meaning | Required? | Key / unique? |
|---|---|---|---|
| `village_id` | Original village ID (e.g., `village-11010102`) | Yes | **PK, unique** |
| `village_name` | Original village name | Yes | **Not unique** |
| `source_nep` | Original village `nep` text, not interpreted | Yes in current source | No |
| `cell_id` | Its enclosing cell ID | Yes | **FK → CELL.cell_id** |

**Do not add a unique constraint on (cell_id, village_name):** seven duplicate village-name groups within the same cell exist, with distinct IDs.

## Relationships, cardinality, and optionality

| Parent (exactly one for a child) | Child (zero or many per parent, logical design) | Child FK | FK optional? |
|---|---|---|---|
| SOURCE_SNAPSHOT | PROVINCE | `PROVINCE.snapshot_id` | No |
| PROVINCE | DISTRICT | `DISTRICT.province_id` | No |
| DISTRICT | SECTOR | `SECTOR.district_id` | No |
| SECTOR | CELL | `CELL.sector_id` | No |
| CELL | VILLAGE | `VILLAGE.cell_id` | No |

The raw snapshot actually has **at least one child in every recorded branch**. The **0..many** logical cardinality allows a parent to exist before children are loaded. Every **child→parent** foreign key is mandatory. This is a chain of one-to-many relationships, so the source has **no many-to-many relationship** requiring a junction table.

## Logical constraints and validation

- All six primary keys must be unique and nonblank.
- All listed required fields must be present.
- No FK may reference a missing parent.
- Preserve original names and `source_nep` in source form until an explicitly approved Phase IV cleaning step.
- `SOURCE_SNAPSHOT.original_filename` and `source_url` identify one source file, not an officer/duty record.
- Use source IDs as strings without extracting assumptions from their readable segments.

## Boundary with the full ABANYERONDO application

The six tables here normalize the **real dataset supplied for Phase II**. They are not the entire future application's schema. Officer eligibility, automatic patrol-post schedules, supervisor overrides, attendance and citizen contact search will require **additional application tables and synthetic demonstration fixtures** in later implementation work. None of those tables is falsely presented as containing real officer data today.

See [normalization.md](normalization.md) for row samples, UNF→3NF transformations, and full field mapping, and [erd.png](erd.png) for the crow's-foot ERD.

---

## Phase IV – Physical Oracle 21c dictionary and design decisions

**Status:** Physical SQL prepared, NOT yet executed against the local PDB in this session. The real Phase II data remains six geographic/source tables. Phase IV adds a seventh **VILLAGE_REVIEW** child table containing generated data-quality flags (not officer or citizen data) so realistic CASCADE/SET NULL behavior can be demonstrated without deleting the original geography. Two all-text staging tables are temporary pipeline structures and are *not* part of the seven-table logical ERD.

**Storage:** all seven permanent tables use `ABANY_DATA`; PK/UQ and search/FK indexes use `ABANY_IDX`. Source IDs are **natural string keys** kept unchanged. The new review entity uses a **surrogate sequence-based NUMBER key** because flags are generated independently of upstream identifiers. No schema change is claimed to have been executed.

### Table purposes and normalization (3NF)

| Table | Real entity / reason | 3NF rationale |
|---|---|---|
| `SOURCE_SNAPSHOT` | Provenance of each of the five original unedited JSON files | File metadata depends only on `snapshot_id` and is not repeated across location records |
| `PROVINCE` | One province reference row | Province name and file reference depend only on `province_id` |
| `DISTRICT` | One district belonging to one province | District stores its immediate parent ID, never duplicate province name |
| `SECTOR` | One sector belonging to one district | No district/province descriptions repeated |
| `CELL` | One cell belonging to one sector | No transitive ancestor descriptions repeated |
| `VILLAGE` | One original village with original `nep` text | Retains only direct `cell_id`; duplicate village names are intentionally allowed |
| `VILLAGE_REVIEW` | One review flag for an ambiguous source-name observation | Review status/details depend on review ID; original village kept separate; optional source link may be nulled |

**All columns below are deliberate physical definitions; reason/description is given for every one.** Names beginning `nn_` are explicitly named NOT NULL constraints, `pk_` primary, `fk_` foreign, `uq_` unique, `ck_` check.

### SOURCE_SNAPSHOT

| Column | Oracle type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `snapshot_id` | VARCHAR2(40 CHAR) | No | `pk_source_snapshot` | Stable file-stem key; natural identifier of a raw source file |
| `country` | VARCHAR2(40 CHAR) | No | `ck_ss_country` = Rwanda | Guards against mixing non-Rwanda data in this edition |
| `source_title` | VARCHAR2(400 CHAR) | No | NN | Actual NISR-derived attribution text, preserved verbatim |
| `source_date` | DATE | No | NN | Converted verified `sourceDate`, not the import timestamp |
| `source_version` | VARCHAR2(30 CHAR) | No | NN | Package version is a label such as 1.0.0, not a number |
| `dataset_version` | VARCHAR2(30 CHAR) | No | NN | Edition label such as 2019-07, not calendar arithmetic |
| `license` | VARCHAR2(60 CHAR) | No | NN | Keeps third-party licensing provenance |
| `code_standard` | VARCHAR2(400 CHAR) | No | NN | Preserves original source's claim without inventing codes |
| `original_filename` | VARCHAR2(100 CHAR) | No | `uq_ss_filename` | Guarantees only one provenance row per raw file |
| `source_url` | VARCHAR2(500 CHAR) | No | `uq_ss_source_url` | One download/repository link per original source file |
| `original_git_sha` | VARCHAR2(40 CHAR) | No | `uq_ss_gitsha` | Identifies byte-exact Git source blob; detect unexpected changes |

### PROVINCE

| Column | Oracle type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `province_id` | VARCHAR2(120 CHAR) | No | `pk_province` | Preserves original natural province ID |
| `province_name` | VARCHAR2(120 CHAR) | No | NN | Exact source display name |
| `snapshot_id` | VARCHAR2(40 CHAR) | No | `fk_province_snapshot` NO ACTION | A province must retain its source reference |

### DISTRICT

| Column | Oracle type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `district_id` | VARCHAR2(160 CHAR) | No | `pk_district` | Unchanged original district ID |
| `district_name` | VARCHAR2(120 CHAR) | No | NN | District's own official-source name |
| `province_id` | VARCHAR2(120 CHAR) | No | `fk_district_province` NO ACTION | Exactly one parent province; prevents orphan districts |

### SECTOR

| Column | Oracle type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `sector_id` | VARCHAR2(200 CHAR) | No | `pk_sector` | Preserves full original source ID |
| `sector_name` | VARCHAR2(120 CHAR) | No | NN | Original case kept; 44 fully-uppercase names are not rewritten blindly |
| `district_id` | VARCHAR2(160 CHAR) | No | `fk_sector_district` NO ACTION | Single direct district parent |

### CELL

| Column | Oracle type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `cell_id` | VARCHAR2(250 CHAR) | No | `pk_cell` | Full original ID, not an invented abbreviation |
| `cell_name` | VARCHAR2(120 CHAR) | No | NN | Real source cell name |
| `sector_id` | VARCHAR2(200 CHAR) | No | `fk_cell_sector` NO ACTION | One direct sector, prevents orphans |

### VILLAGE

| Column | Oracle type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `village_id` | VARCHAR2(100 CHAR) | No | `pk_village` | Unique real source village ID |
| `village_name` | VARCHAR2(200 CHAR) | No | NN | Real name; deliberately **not UQ** because 7 same-cell duplicate-name groups exist |
| `source_nep` | VARCHAR2(30 CHAR) | No | `ck_village_nep` | Preserve original `nep` label; source values GE, Microgrid, SAS |
| `cell_id` | VARCHAR2(250 CHAR) | No | `fk_village_cell` NO ACTION | Mandatory parent; avoid destructive administrative cascade |

### VILLAGE_REVIEW (new Phase IV support table)

| Column | Oracle type | Null? | Constraint / default | Why / description |
|---|---|---|---|---|
| `review_id` | NUMBER(12) | No | `pk_village_review`, DEFAULT `seq_village_review.NEXTVAL` | Surrogate key for independently created review observations |
| `village_id` | VARCHAR2(100 CHAR) | No | `fk_vreview_village` CASCADE; composite UQ with reason | Review is meaningful only while its village exists |
| `snapshot_id` | VARCHAR2(40 CHAR) | Yes | `fk_vreview_snapshot` SET NULL | Optional provenance reference may be cleared without erasing a review |
| `review_reason` | VARCHAR2(30 CHAR) | No | `ck_vreview_reason`; `uq_vreview_village_reason` | Identifies SAME_CELL_NAME or MANUAL_REVIEW; no duplicate reason for same village |
| `review_status` | VARCHAR2(20 CHAR) | No | `ck_vreview_status`, DEFAULT OPEN | Review lifecycle OPEN, CONFIRMED or RESOLVED |
| `review_note` | VARCHAR2(500 CHAR) | No | NN | Explains that two identical names with different IDs must not be merged casually |
| `created_at` | TIMESTAMP | No | DEFAULT SYSTIMESTAMP | Records when a derived review flag was created |

### Staging structures (excluded from physical business ERD)

`STG_RAW_UNIT` holds `raw_file, raw_level, raw_id, raw_name, raw_parent_id, raw_nep, clean_id, clean_name, clean_parent_id`, all as VARCHAR2. `STG_RAW_SOURCE` holds the eleven unconverted root/provenance fields including `source_date_text`, all as VARCHAR2. These structures deliberately have no source-data PK/FK checks; raw ingestion is followed by quality gates.


### Oracle referential-action support (required explanation table)

| Rule | Oracle support | What happens to the child rows | When and why to apply it |
|---|---|---|---|
| `ON DELETE CASCADE` | Supported | Dependent child rows are automatically deleted when the referenced parent is deleted | Apply only when the child has no independent meaning, as for `VILLAGE_REVIEW` flags; do **not** cascade official geography |
| `ON DELETE SET NULL` | Supported only with nullable child FK | Child rows remain, and their reference becomes `NULL` | Use for optional provenance on a review; retaining review history matters when source metadata is removed |
| Default `NO ACTION` | Supported; omit ON DELETE clause. `RESTRICT` keyword not accepted | Oracle rejects the parent deletion if it would leave referenced children | Protect real province/district/sector/cell/village records and mandatory source links |
| `ON UPDATE CASCADE` | **Not supported** by Oracle foreign keys | Oracle does not automatically rewrite child keys when a parent PK changes | Treat real IDs as immutable; if remapping is required, update parent/child references through reviewed, ordered, auditable transactions |

### Foreign-key decision table: every FK covered

| Foreign key | Child → parent | Oracle rule | What happens if parent is deleted | Why used |
|---|---|---|---|---|
| `fk_province_snapshot` | PROVINCE → SOURCE_SNAPSHOT | NO ACTION | Reject deletion if provinces still reference file | Protect immutable source provenance |
| `fk_district_province` | DISTRICT → PROVINCE | NO ACTION | Reject deletion while districts exist | Never accidentally erase real districts |
| `fk_sector_district` | SECTOR → DISTRICT | NO ACTION | Reject deletion while sectors exist | Maintain official administrative chain |
| `fk_cell_sector` | CELL → SECTOR | NO ACTION | Reject deletion while cells exist | Avoid unintended geographic data loss |
| `fk_village_cell` | VILLAGE → CELL | NO ACTION | Reject deletion while villages exist | Preserve distinct village identities |
| `fk_vreview_village` | VILLAGE_REVIEW → VILLAGE | ON DELETE CASCADE | Related review flags are deleted | Flags are not independent official geography; clear only dependent notes |
| `fk_vreview_snapshot` | VILLAGE_REVIEW → SOURCE_SNAPSHOT | ON DELETE SET NULL | Review persists and its source reference becomes NULL | Retain a review even if an optional citation record is removed |

**Oracle update rule (4 lines):** Oracle does not support `ON UPDATE CASCADE` in an FK. Treat real external IDs as immutable wherever possible. When a source changes an identifier, insert the verified replacement parent, re-point child foreign keys with audited DML in a transaction, and delete the old parent only after no references remain. Never rename source identifiers by guessing or bypass constraints.

### Cardinality, optionality and data caveats

- Each PROVINCE has **exactly one** SOURCE_SNAPSHOT; each source snapshot may have **zero or many** provinces.
- Each DISTRICT has exactly one PROVINCE; each PROVINCE may have zero or many DISTRICTs.
- Each SECTOR has exactly one DISTRICT; each DISTRICT may have zero or many SECTORs.
- Each CELL has exactly one SECTOR; each SECTOR may have zero or many CELLs.
- Each VILLAGE has exactly one CELL; each CELL may have zero or many VILLAGEs.
- Each VILLAGE_REVIEW has exactly one VILLAGE; each VILLAGE may have zero or many reviews.
- Each VILLAGE_REVIEW has **zero or one** SOURCE_SNAPSHOT; each snapshot can have zero or many reviews.
- There is **no many-to-many relationship** in this real administrative source that would require a junction. An invented assignment junction would claim operational source records that do not exist yet.

### Index rationale and validation

| Index(es) | Why |
|---|---|
| PK and unique constraint indexes | Enforce stable source IDs, file identity and review de-duplication; explicitly in `ABANY_IDX` |
| `idx_province_snapshot`, `idx_district_province`, `idx_sector_district`, `idx_cell_sector` | Cover every required hierarchical FK for joins and parent delete checks |
| `idx_village_cell_name` | Composite + function-based index: starts with `cell_id` FK, then `UPPER(village_name)` for case-insensitive cell searches |
| `idx_vreview_village`, `idx_vreview_snapshot` | FK lookups for review child and source reference; help parent changes |

`03_indexes.sql` prints actual `DBMS_XPLAN` plans on 14,816 loaded village rows before and after the composite search index; optimizer choice must be verified rather than assumed.

### Views and loading count checks

`vw_village_location` joins the real five-level hierarchy for readable citizen location lookup (14,816 expected rows).
`vw_district_counts` groups villages/cells/sectors per real district (30 expected rows).
`vw_public_villages` exposes only village identifiers/names and cell IDs `WITH READ ONLY`; it does not expose private officer contacts (14,816 rows).

Expected raw staging: 17,409 nested location objects and five source-file roots. Expected physical: 5 SOURCE_SNAPSHOT + 5 PROVINCE + 30 DISTRICT + 416 SECTOR + 2,142 CELL + 14,816 VILLAGE = **17,414** rows across six tables because source snapshots add five metadata records. The 14 `VILLAGE_REVIEW` rows represent **generated review flags**, not extra Rwanda locations. The original 17,409 geographical observations reconcile exactly to the geography tables (5+30+416+2,142+14,816).
