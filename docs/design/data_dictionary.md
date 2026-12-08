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

See [normalization.md](normalization.md) for row samples, UNF→3NF transformations, and full field mapping, and [phase2_logical_erd.png](phase2_logical_erd.png) for the original crow's-foot ERD.

---

## Phase IV – Physical Oracle 21c dictionary and design decisions

The Phase IV schema has **20 permanent business tables and 26 foreign keys**. The seven tables in this section include six sourced geography and provenance tables and **VILLAGE_REVIEW**, which holds derived data-quality flags and demonstrates CASCADE and SET NULL. The thirteen operational tables are documented below. Two all-text staging structures support ingestion and are outside the physical business ERD.

**Storage** uses `ABANY_DATA` for permanent tables and `ABANY_IDX` for PK/UQ and search/FK indexes. Source IDs are **natural string keys** kept unchanged. The review entity uses a **surrogate sequence-based NUMBER key** because flags are generated independently of upstream identifiers.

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

### Geography and review foreign-key decisions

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
`vw_public_villages` exposes village identifiers, names, and cell IDs (14,816 rows). Its named `WITH READ ONLY CONSTRAINT ck_vw_public_villages_ro` appears in Oracle as constraint type `O`, `ENABLED`, `NOT VALIDATED`. Oracle rejected an attempted update with ORA-42399. Table constraints of types `C`, `P`, `R`, and `U` are enabled and validated.

Expected raw staging: 17,409 nested location objects and five source-file roots. Expected physical: 5 SOURCE_SNAPSHOT + 5 PROVINCE + 30 DISTRICT + 416 SECTOR + 2,142 CELL + 14,816 VILLAGE = **17,414** rows across six tables because source snapshots add five metadata records. The 14 `VILLAGE_REVIEW` rows represent **generated review flags**, not extra Rwanda locations. The original 17,409 geographical observations reconcile exactly to the geography tables (5+30+416+2,142+14,816).

---
## Phase IV — Citizen-first operational physical dictionary (13 additional 3NF tables)

**Critical correction:** The previous seven-table design only loaded real geographic data. These thirteen additional tables implement the separate operational path needed for a citizen to find **verified on-duty approved contacts**. Real officers, phone numbers and shifts are **not** in the raw geographic source: demonstration fixtures are fictional and are rolled back in `database/tests/11_citizen_flow_tests.sql`.

All thirteen tables use `ABANY_DATA`; PK/UQ and lookup/FK indexes use `ABANY_IDX`. Every operational entity below stores data at one defined grain and keeps parent descriptions in separate tables, preserving 3NF. `POST_COVERAGE` is a true post-to-village **many-to-many junction**, while `DUTY_ASSIGNMENT` resolves officer-to-shift/post allocation. `AUTHORITY_USER` is not a citizen account.

### PERSONNEL_SOURCE — Authenticated upstream integration identity; hiring remains external

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `source_code` | `VARCHAR2(50 CHAR)` | No | PK; NN (named) | Authenticated upstream integration identity; hiring remains external |
| `source_label` | `VARCHAR2(150 CHAR)` | No | NN (named) | Readable source label for synchronization tracing |
| `last_success_at` | `TIMESTAMP WITH TIME ZONE` | Yes | Optional | Most recent successful source refresh; public display stops when stale |
| `max_age_minutes` | `NUMBER(6)` | No | ck_ps_age CK; DEFAULT 1440; NN (named) | Maximum accepted source age, default one day |
| `enabled_flag` | `CHAR(1)` | No | ck_ps_enabled CK; DEFAULT 'Y'; NN (named) | Disables a broken/untrusted upstream source without deleting history |

**3NF reason:** Every non-key attribute describes this table's own personnel source record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### AUTHORITY_USER — Synthetic supervisor/administrator role record key

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `user_id` | `NUMBER(12)` | No | PK; DEFAULT seq_auth_user.NEXTVAL; NN (named) | Synthetic supervisor/administrator role record key |
| `login_name` | `VARCHAR2(100 CHAR)` | No | uq_au_login UQ; NN (named) | Unique sign-in identifier; real authorization later needs backend authentication |
| `user_role` | `VARCHAR2(20 CHAR)` | No | ck_au_role CK; NN (named) | Separates supervisors from citizens, whose search is anonymous |
| `active_flag` | `CHAR(1)` | No | ck_au_active CK; DEFAULT 'Y'; NN (named) | Prevents inactive authorities from confirming public duty |

**3NF reason:** Every non-key attribute describes this table's own authority user record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### OFFICER_REFERENCE — Local reference key, not an employment decision

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `officer_id` | `NUMBER(12)` | No | PK; DEFAULT seq_officer.NEXTVAL; NN (named) | Local reference key, not an employment decision |
| `source_code` | `VARCHAR2(50 CHAR)` | No | uq_or_source_ref UQ; fk_or_source FK; NN (named) | Source identity for upstream record lineage |
| `external_officer_ref` | `VARCHAR2(100 CHAR)` | No | uq_or_source_ref UQ; NN (named) | Unique original upstream officer reference within one source |
| `public_alias` | `VARCHAR2(100 CHAR)` | No | NN (named) | Public display alias; no publication of private identity |
| `current_village_id` | `VARCHAR2(100 CHAR)` | No | fk_or_village FK; NN (named) | Current authorized village supplied by upstream, not a patrol assignment |
| `eligibility_status` | `VARCHAR2(20 CHAR)` | No | ck_or_status CK; DEFAULT 'ACTIVE'; NN (named) | Derived eligibility from external employment events only |
| `last_event_at` | `TIMESTAMP WITH TIME ZONE` | No | NN (named) | Effective timestamp of most recent authoritative event |
| `last_synced_at` | `TIMESTAMP WITH TIME ZONE` | No | NN (named) | Last successful sync of this person's eligibility/area |

**3NF reason:** Every non-key attribute describes this table's own officer reference record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### PERSONNEL_EVENT — Append-only locally numbered event receipt

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `event_id` | `NUMBER(12)` | No | PK; DEFAULT seq_personnel_event.NEXTVAL; NN (named) | Append-only locally numbered event receipt |
| `source_code` | `VARCHAR2(50 CHAR)` | No | uq_pe_source_event UQ; fk_pe_source FK; NN (named) | Upstream issuer of personnel change |
| `external_event_id` | `VARCHAR2(100 CHAR)` | No | uq_pe_source_event UQ; NN (named) | Upstream unique ID for idempotency |
| `officer_id` | `NUMBER(12)` | No | fk_pe_officer FK; NN (named) | Officer affected by authoritative external decision |
| `event_kind` | `VARCHAR2(25 CHAR)` | No | ck_pe_kind CK; NN (named) | Kind of upstream employment/area change, not our own decision |
| `effective_at` | `TIMESTAMP WITH TIME ZONE` | No | NN (named) | When official change takes effect; governs event ordering |
| `occurred_at` | `TIMESTAMP WITH TIME ZONE` | No | NN (named) | When official upstream says the event occurred |
| `received_at` | `TIMESTAMP WITH TIME ZONE` | No | DEFAULT SYSTIMESTAMP; NN (named) | When our system received the event |
| `event_status` | `VARCHAR2(20 CHAR)` | No | ck_pe_state CK; DEFAULT 'APPLIED'; NN (named) | Applied or marked stale/quarantined for audit |
| `new_village_id` | `VARCHAR2(100 CHAR)` | Yes | fk_pe_village FK | Official new village only for transfer events |
| `event_note` | `VARCHAR2(400 CHAR)` | Yes | Optional | Optional short external message for investigation |

**3NF reason:** Every non-key attribute describes this table's own personnel event record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### PATROL_POST — System-owned patrol post key

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `post_id` | `NUMBER(12)` | No | PK; DEFAULT seq_post.NEXTVAL; NN (named) | System-owned patrol post key |
| `post_label` | `VARCHAR2(150 CHAR)` | No | NN (named) | Operational post description for supervisors/citizens |
| `home_village_id` | `VARCHAR2(100 CHAR)` | No | fk_post_village FK; NN (named) | Village locating the post; independent of officer home area |
| `enabled_flag` | `CHAR(1)` | No | ck_post_enabled CK; DEFAULT 'Y'; NN (named) | Allows disabling a post before publishing contacts |

**3NF reason:** Every non-key attribute describes this table's own patrol post record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### POST_COVERAGE — One end of many-to-many post/village coverage bridge

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `post_id` | `NUMBER(12)` | No | PK; fk_pc_post FK; NN (named) | One end of many-to-many post/village coverage bridge |
| `village_id` | `VARCHAR2(100 CHAR)` | No | PK; fk_pc_village FK; NN (named) | One covered village to match citizen-selected areas |

**3NF reason:** Every non-key attribute describes this table's own post/village membership record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### DUTY_SHIFT — System-managed shift key

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `shift_id` | `NUMBER(12)` | No | PK; DEFAULT seq_shift.NEXTVAL; NN (named) | System-managed shift key |
| `shift_start` | `TIMESTAMP WITH TIME ZONE` | No | ck_ds_times CK; NN (named) | TZ-aware shift start; permits overnight schedules |
| `shift_end` | `TIMESTAMP WITH TIME ZONE` | No | ck_ds_times CK; NN (named) | TZ-aware end; CK requires end after start |
| `shift_status` | `VARCHAR2(15 CHAR)` | No | ck_ds_status CK; DEFAULT 'DRAFT'; NN (named) | Draft/approved/cancelled lifecycle, not automatic evidence of attendance |
| `created_at` | `TIMESTAMP WITH TIME ZONE` | No | DEFAULT SYSTIMESTAMP; NN (named) | When scheduling record was created |

**3NF reason:** Every non-key attribute describes this table's own duty shift record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### DUTY_ASSIGNMENT — System-managed duty allocation key

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `assignment_id` | `NUMBER(12)` | No | PK; DEFAULT seq_assignment.NEXTVAL; NN (named) | System-managed duty allocation key |
| `shift_id` | `NUMBER(12)` | No | uq_da_shift_officer UQ; fk_da_shift FK; NN (named) | Link to exact working time period |
| `officer_id` | `NUMBER(12)` | No | uq_da_shift_officer UQ; fk_da_officer FK; NN (named) | Eligible officer chosen by hybrid scheduler |
| `post_id` | `NUMBER(12)` | No | fk_da_post FK; NN (named) | Patrol post selected by scheduling algorithm/supervisor |
| `assignment_origin` | `VARCHAR2(10 CHAR)` | No | ck_da_origin CK; DEFAULT 'AUTO'; NN (named) | Automatic or authorized manual allocation |
| `assignment_status` | `VARCHAR2(20 CHAR)` | No | ck_da_status CK; ck_da_approval CK; ck_da_active CK; DEFAULT 'PROPOSED'; NN (named) | Proposed/approved/active/released/cancelled/completed lifecycle |
| `approved_by` | `NUMBER(12)` | Yes | fk_da_approver FK; ck_da_approval CK | Supervisor who actually approved the assignment |
| `approved_at` | `TIMESTAMP WITH TIME ZONE` | Yes | ck_da_approval CK | When supervisor approved; needed before attendance confirmation |
| `activated_at` | `TIMESTAMP WITH TIME ZONE` | Yes | ck_da_active CK | When supervisor marked attendance PRESENT |
| `released_at` | `TIMESTAMP WITH TIME ZONE` | Yes | Optional | When assignment ended early or was cancelled |
| `change_reason` | `VARCHAR2(400 CHAR)` | Yes | Optional | Justification for human override/emergency exception |

**3NF reason:** Every non-key attribute describes this table's own duty assignment record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### DUTY_ATTENDANCE — Independent attendance confirmation key

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `attendance_id` | `NUMBER(12)` | No | PK; DEFAULT seq_attendance.NEXTVAL; NN (named) | Independent attendance confirmation key |
| `assignment_id` | `NUMBER(12)` | No | uq_att_assignment UQ; fk_att_assignment FK; NN (named) | Specific assignment whose arrival is being checked |
| `supervisor_id` | `NUMBER(12)` | No | fk_att_supervisor FK; NN (named) | Authorized supervisor who confirmed presence/absence |
| `attendance_status` | `VARCHAR2(15 CHAR)` | No | ck_att_status CK; NN (named) | PRESENT or ABSENT; scheduling alone is insufficient |
| `confirmed_at` | `TIMESTAMP WITH TIME ZONE` | No | DEFAULT SYSTIMESTAMP; NN (named) | Real confirmation timestamp for public freshness |

**3NF reason:** Every non-key attribute describes this table's own duty attendance record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### DUTY_CHANGE_LOG — Append-only operational amendment key

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `change_id` | `NUMBER(12)` | No | PK; DEFAULT seq_change_log.NEXTVAL; NN (named) | Append-only operational amendment key |
| `assignment_id` | `NUMBER(12)` | No | fk_ch_assignment FK; NN (named) | Assignment whose state was changed |
| `changed_by` | `NUMBER(12)` | No | fk_ch_user FK; NN (named) | Authority who approved an operational change |
| `old_status` | `VARCHAR2(20 CHAR)` | No | NN (named) | Previous assignment state for accountability |
| `new_status` | `VARCHAR2(20 CHAR)` | No | NN (named) | New assignment state for accountability |
| `change_reason` | `VARCHAR2(400 CHAR)` | No | NN (named) | Meaningful reason for manual change or release |
| `changed_at` | `TIMESTAMP WITH TIME ZONE` | No | DEFAULT SYSTIMESTAMP; NN (named) | Time of authorization/action |

**3NF reason:** Every non-key attribute describes this table's own duty change log record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### PUBLIC_DUTY_CONTACT — Public channel record key

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `contact_id` | `NUMBER(12)` | No | PK; DEFAULT seq_contact.NEXTVAL; NN (named) | Public channel record key |
| `post_id` | `NUMBER(12)` | No | uq_ct_post_value UQ; fk_ct_post FK; NN (named) | Patrol post supported by this duty contact |
| `display_label` | `VARCHAR2(150 CHAR)` | No | NN (named) | Display name for approved service contact |
| `contact_value` | `VARCHAR2(100 CHAR)` | No | uq_ct_post_value UQ; NN (named) | Official shared duty channel; must not be an officer personal number |
| `channel_type` | `VARCHAR2(20 CHAR)` | No | ck_ct_type CK; NN (named) | Type of official service phone/desk/hotline |
| `approved_flag` | `CHAR(1)` | No | ck_ct_approved CK; ck_ct_authority CK; DEFAULT 'N'; NN (named) | Public visibility switch, default NO |
| `approved_by` | `NUMBER(12)` | Yes | fk_ct_approver FK; ck_ct_authority CK | Authorized person who approved publication |
| `approved_at` | `TIMESTAMP WITH TIME ZONE` | Yes | ck_ct_authority CK | Time of public-channel approval |
| `valid_until` | `TIMESTAMP WITH TIME ZONE` | Yes | Optional | Optional expiration; expired channels disappear |

**3NF reason:** Every non-key attribute describes this table's own public duty contact record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### CITIZEN_LOCATION_PREF — Pseudonymous client key; no compulsory account or precise GPS

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `client_key` | `VARCHAR2(100 CHAR)` | No | PK; NN (named) | Pseudonymous client key; no compulsory account or precise GPS |
| `saved_village_id` | `VARCHAR2(100 CHAR)` | No | fk_cp_village FK; NN (named) | Saved village preference, changed ONLY by explicit save_home |
| `updated_at` | `TIMESTAMP WITH TIME ZONE` | No | DEFAULT SYSTIMESTAMP; NN (named) | When citizen explicitly saved/changed home |

**3NF reason:** Every non-key attribute describes this table's own citizen location pref record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### CONTACT_LOOKUP_AUDIT — Audit record ID for search, not a citizen account

| Column | Oracle type | Null? | Constraints / defaults | Why / description |
|---|---|---|---|---|
| `lookup_id` | `NUMBER(12)` | No | PK; DEFAULT seq_lookup_audit.NEXTVAL; NN (named) | Audit record ID for search, not a citizen account |
| `client_key` | `VARCHAR2(100 CHAR)` | Yes | Optional | Optional pseudonymous client; anonymous searches supported |
| `search_level` | `VARCHAR2(15 CHAR)` | No | ck_la_level CK; NN (named) | Village/cell/sector/district scope selected per search |
| `search_key` | `VARCHAR2(250 CHAR)` | No | NN (named) | Exact validated administrative ID supplied by citizen |
| `result_count` | `NUMBER(8)` | No | ck_la_count CK; DEFAULT 0; NN (named) | Number of distinct visible approved contacts found |
| `fallback_used` | `CHAR(1)` | No | ck_la_fallback CK; DEFAULT 'N'; NN (named) | Whether no contacts triggered official emergency fallback |
| `looked_at` | `TIMESTAMP WITH TIME ZONE` | No | DEFAULT SYSTIMESTAMP; NN (named) | Timestamp of this search and result |

**3NF reason:** Every non-key attribute describes this table's own contact lookup audit record, not a transitively copied parent name. Delete/update rules follow the constraints in `06_operational_constraints.sql`.

### Additional foreign-key decisions (operational tables)

| Constraint | Child → parent | Delete rule | Reason |
|---|---|---|---|
| `fk_or_source` | `OFFICER_REFERENCE` → `PERSONNEL_SOURCE` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_or_village` | `OFFICER_REFERENCE` → `VILLAGE` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_pe_source` | `PERSONNEL_EVENT` → `PERSONNEL_SOURCE` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_pe_officer` | `PERSONNEL_EVENT` → `OFFICER_REFERENCE` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_pe_village` | `PERSONNEL_EVENT` → `VILLAGE` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_post_village` | `PATROL_POST` → `VILLAGE` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_pc_post` | `POST_COVERAGE` → `PATROL_POST` | ON DELETE CASCADE | A post's coverage memberships are removed with the post. |
| `fk_pc_village` | `POST_COVERAGE` → `VILLAGE` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_da_shift` | `DUTY_ASSIGNMENT` → `DUTY_SHIFT` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_da_officer` | `DUTY_ASSIGNMENT` → `OFFICER_REFERENCE` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_da_post` | `DUTY_ASSIGNMENT` → `PATROL_POST` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_da_approver` | `DUTY_ASSIGNMENT` → `AUTHORITY_USER` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_att_assignment` | `DUTY_ATTENDANCE` → `DUTY_ASSIGNMENT` | NO ACTION | Each attendance row requires one assignment. `uq_att_assignment` allows zero or one attendance row per assignment. A recorded confirmation blocks assignment deletion. |
| `fk_att_supervisor` | `DUTY_ATTENDANCE` → `AUTHORITY_USER` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_ch_assignment` | `DUTY_CHANGE_LOG` → `DUTY_ASSIGNMENT` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_ch_user` | `DUTY_CHANGE_LOG` → `AUTHORITY_USER` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_ct_post` | `PUBLIC_DUTY_CONTACT` → `PATROL_POST` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_ct_approver` | `PUBLIC_DUTY_CONTACT` → `AUTHORITY_USER` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |
| `fk_cp_village` | `CITIZEN_LOCATION_PREF` → `VILLAGE` | NO ACTION | Parent deletion is blocked while dependent operational or audited records exist; historical references remain traceable. |

**Oracle updates:** Oracle has no `ON UPDATE CASCADE` FK rule. Immutable upstream IDs are preferred; verified changed identifiers require a reviewed parent/child remapping transaction. A transfer updates an officer's authoritative village reference through the externally supplied event; our system may cancel duty allocations but does not make employment or transfer decisions.

**Operational availability:** `vw_verified_duty_contacts` is deliberately a gated view: only eligible current officers with fresh external data, current approved shifts, supervisor-approved assignments, independently confirmed attendance, and non-expired approved public duty channels can appear. The citizen query must never read a raw officer or assignment table directly.

### Operational cardinality and keys

Each operational FK has one required parent per child except `fk_pe_village`, `fk_da_approver`, and `fk_ct_approver`, which allow zero or one. An assignment requires its approver for APPROVED and ACTIVE statuses. A public contact requires its approver when marked approved. Each parent permits zero or many referencing operational rows except an assignment's attendance, which permits zero or one.

Column tags in the ERD show key membership. The composite PK is `POST_COVERAGE(post_id, village_id)`. The composite UQs are `VILLAGE_REVIEW(village_id, review_reason)`, `OFFICER_REFERENCE(source_code, external_officer_ref)`, `PERSONNEL_EVENT(source_code, external_event_id)`, `DUTY_ASSIGNMENT(shift_id, officer_id)`, and `PUBLIC_DUTY_CONTACT(post_id, contact_value)`. Each UQ applies to the entire combination.

### Operational index rationale

| Index | Leading column(s) | Why |
|---|---|---|
| `idx_or_village` | `current_village_id` | Officer eligibility lookups by authorized village |
| `idx_pe_officer` | `officer_id` | Event history by officer |
| `idx_pe_village` | `new_village_id` | Transfer events by destination village |
| `idx_post_village` | `home_village_id` | Patrol posts by home village |
| `idx_pc_village` | `village_id` | Reverse lookup from a covered village to patrol posts |
| `idx_da_officer` | `officer_id` | Assignment history and scheduling checks by officer |
| `idx_da_post` | `post_id` | Assignments by patrol post |
| `idx_da_approver` | `approved_by` | Assignment approvals by authority |
| `idx_att_supervisor` | `supervisor_id` | Attendance confirmations by supervisor |
| `idx_ch_assignment` | `assignment_id` | Status-change history for one assignment |
| `idx_ch_user` | `changed_by` | Operational changes by authority |
| `idx_ct_approver` | `approved_by` | Contact-channel approvals by authority |
| `idx_cp_village` | `saved_village_id` | Saved preferences referencing a village |
| `idx_ds_status_times` | `shift_status, shift_start, shift_end` | Current-shift filtering by status and time |
| `idx_da_status_shift` | `assignment_status, shift_id` | Active assignment filtering by status and shift |
| `idx_la_search` | `search_level, search_key, looked_at` | Audit lookups by scope, location, and time |

The PK/UQ indexes also cover the FK columns `OFFICER_REFERENCE.source_code`, `PERSONNEL_EVENT.source_code`, `POST_COVERAGE.post_id`, `DUTY_ASSIGNMENT.shift_id`, `DUTY_ATTENDANCE.assignment_id`, and `PUBLIC_DUTY_CONTACT.post_id` as leading columns. Every operational FK has a supporting index through one of these keys or an explicit index.

Production use requires server-side identity verification and official upstream transport authentication.

**Scheduling process (business logic linked to this physical model):** `PKG_ABANYERONDO.GENERATE_DUTY_PLAN` creates PROPOSED duty assignments using current upstream eligibility, source freshness, authorized sector, and no-overlap checks. `SUPERVISOR_APPROVE` records the human decision; `CONFIRM_ARRIVAL` marks PRESENT/ACTIVE; `EMERGENCY_RELEASE` and `MANUAL_REPLACEMENT` preserve change history. Only the separate verified-duty contact view feeds anonymous citizen lookup. A shift proposal does NOT itself prove availability.
