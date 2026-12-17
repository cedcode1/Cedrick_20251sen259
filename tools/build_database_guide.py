# Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"""Build the plain-English ABANYERONDO database guide. Requires reportlab."""
from pathlib import Path
from xml.sax.saxutils import escape
from reportlab.lib import colors
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import mm
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, PageBreak, Table, TableStyle

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "output" / "pdf" / "ABANYERONDO_Database_Guide.pdf"
OUT.parent.mkdir(parents=True, exist_ok=True)
navy = colors.HexColor("#17354A")
teal = colors.HexColor("#126B68")
gold = colors.HexColor("#D4A24C")
ink = colors.HexColor("#243845")
muted = colors.HexColor("#526574")
light = colors.HexColor("#EAF3F0")
styles = getSampleStyleSheet()
styles.add(ParagraphStyle(name="TitleA", fontName="Helvetica-Bold", fontSize=27, leading=32, textColor=navy, spaceAfter=12))
styles.add(ParagraphStyle(name="HeadA", fontName="Helvetica-Bold", fontSize=19, leading=24, textColor=navy, spaceAfter=13))
styles.add(ParagraphStyle(name="SubA", fontName="Helvetica-Bold", fontSize=12, leading=16, textColor=teal, spaceBefore=10, spaceAfter=4))
styles.add(ParagraphStyle(name="BodyA", fontName="Helvetica", fontSize=10.5, leading=15, textColor=ink, spaceAfter=7))
styles.add(ParagraphStyle(name="SmallA", fontName="Helvetica", fontSize=9, leading=13, textColor=muted, spaceAfter=6))
styles.add(ParagraphStyle(name="CodeA", fontName="Helvetica-Bold", fontSize=9, leading=13, textColor=navy, splitLongWords=1))
story = []
def para(s, style="BodyA"):
    story.append(Paragraph(escape(s), styles[style]))
def head(s):
    para(s, "HeadA")
def sub(s):
    para(s, "SubA")
def rows(items):
    data = [[Paragraph(escape(a), styles["CodeA"]), Paragraph(escape(b), styles["BodyA"])] for a,b in items]
    t=Table(data, colWidths=[180, 310], hAlign="LEFT")
    t.setStyle(TableStyle([("VALIGN",(0,0),(-1,-1),"TOP"),("BACKGROUND",(0,0),(0,-1),light),
        ("LINEBELOW",(0,0),(-1,-1),0.4,colors.HexColor("#D4E1DF")),
        ("LEFTPADDING",(0,0),(-1,-1),8),("RIGHTPADDING",(0,0),(-1,-1),8),
        ("TOPPADDING",(0,0),(-1,-1),5),("BOTTOMPADDING",(0,0),(-1,-1),2)]))
    story.append(t)
def page(): story.append(PageBreak())
def decorate(c, doc):
    w,h=A4
    c.setFillColor(navy); c.rect(0,h-12,w,12,fill=1,stroke=0)
    c.setFillColor(teal); c.setFont("Helvetica-Bold",9); c.drawString(48,h-32,"ABANYERONDO  /  DATABASE GUIDE")
    c.setStrokeColor(gold); c.line(48,38,w-48,38)
    c.setFillColor(muted); c.setFont("Helvetica",8); c.drawString(48,24,"Academic project  |  Plain-English reference")
    c.drawRightString(w-48,24,str(doc.page))
doc=SimpleDocTemplate(str(OUT),pagesize=A4,leftMargin=48,rightMargin=48,topMargin=57,bottomMargin=52,
                      title="ABANYERONDO Database Guide",author="ABANYERONDO Project")
para("How the database works", "TitleA")
para("A simple guide to the ABANYERONDO Oracle database", "SubA")
para("The database is the shared record behind the citizen and authority websites. It stores locations, officers, scheduled duties, availability reports and audit history. Both websites ask Oracle for information through controlled entry points.")
sub("A typical search")
para("1. A citizen chooses a location. 2. Oracle checks the current shift, officer eligibility and source freshness. 3. The website shows the scheduled officers for that location. 4. If none qualify, it shows the emergency fallback.")
sub("A typical availability report")
para("1. The operator selects a scheduled officer and reports them unavailable. 2. Oracle records the hold and releases open assignments. 3. The scheduler looks for another eligible officer. 4. New citizen searches exclude the held officer. Open result pages check for changes every five seconds.")
sub("Important distinction")
para("Scheduled duty means the system planned a duty. It does not prove that the person is physically present. The academic officer identities and phone numbers are fictional. The system does not create automatic PRESENT attendance records.")
para("This guide describes the cleaned project schema. Historical evidence remains available for review.", "SmallA")
page()
head("1 / Tables: places and people")
para("A table is like a spreadsheet. Each row is one record. A key connects a record to the right record in another table.")
rows([
("PROVINCE, DISTRICT, SECTOR, CELL, VILLAGE","The location ladder. A village belongs to a cell, a cell to a sector, a sector to a district, and a district to a province."),
("OFFICER_REFERENCE","The officer record, home village, official eligibility and any reported unavailability."),
("ACADEMIC_OFFICER_PHONE","Unique fictional academic numbers linked to original officer IDs. The websites use the matching fictional profile mapping."),
("PERSONNEL_SOURCE","The source that supplied staff records and when it was last checked."),
("PERSONNEL_ROSTER_DOCUMENT","Records of uploaded roster documents and their identity."),
("PERSONNEL_EVENT","Recorded personnel changes, such as transfer or suspension."),
("AUTHORITY_USER","Authority identities used by database workflows. The operator website uses one interactive operator."),
("CITIZEN_LOCATION_PREF","A citizen's saved home village, when they choose to save it.")
])
page()
head("2 / Tables: duties and evidence")
rows([
("PATROL_POST, POST_COVERAGE","A duty point and the villages it covers. Automatic duty points are linked to cells."),
("DUTY_SHIFT","The start and end of a duty period. Day runs 06:00-18:00 and night runs 18:00-06:00 Kigali time."),
("DUTY_ASSIGNMENT","Links an officer, a shift and a post. A post can have two scheduled officers."),
("DUTY_ATTENDANCE","Historical attendance records. Automatic schedules do not invent attendance."),
("DUTY_CHANGE_LOG","Changes to assignment status, with reasons."),
("PUBLIC_DUTY_CONTACT","Approved contact channels associated with a post."),
("P5_OPER_LOCK, P5_PLAN_TARGET","Shared schedule settings and the list of posts the scheduler needs to fill."),
("P5_FEED_EVENT, P5_WORKFLOW_AUDIT","Incoming change processing and a record of operator actions."),
("P5_SEARCH_RESULT","Temporary session-private search results used during a citizen lookup."),
("HOLIDAYS","Dates used by the Phase VI calendar restrictions."),
("CONTACT_LOOKUP_AUDIT, P6_DML_AUDIT","Search audit records and records of database changes checked by Phase VI rules."),
("SOURCE_SNAPSHOT, STG_RAW_SOURCE, STG_RAW_UNIT, VILLAGE_REVIEW","Preserved source and location review evidence from earlier academic work.")
])
page()
head("3 / Functions and packages")
para("A function takes information and returns an answer. A procedure performs a task. A package groups related functions and procedures in one place.")
rows([
("FN_P5_OFFICER_ELIGIBLE","Returns 1 when an officer passes the eligibility checks and 0 otherwise."),
("FN_P6_RESTRICTION","Checks a day and returns WEEKDAY, HOLIDAY or OPEN for the Phase VI rule."),
("PKG_ABANY_PUBLIC","The citizen doorway. Saves or reads a home village, searches approved duty results and returns an opaque availability revision."),
("PKG_ABANY_OPERATOR","The operator doorway. Sets up coverage, schedules officers, finds current staff, records or removes availability holds and checks roster renewal."),
("PKG_ABANYERONDO","The core duty engine. Checks assignments and supports the protected search. Older internal supervisor operations remain in the package for compatibility."),
("PKG_P5_ROSTER, PKG_P5_WORKFLOW","Import and check roster changes, process due events and provide controlled workflow operations."),
("PKG_P6_GUARD, PKG_P6_TEST_CLOCK","The guard checks restricted changes and records them. The test clock supports controlled calendar tests.")
])
page()
head("4 / Procedures in everyday words")
rows([
("SETUP, SYNC_COVERAGE","Prepare the automatic schedule and connect duty points to their villages."),
("RUN_SCHEDULE","Creates upcoming shifts and fills vacant positions with eligible officers. It retries in batches."),
("FIND_STAFF, SUMMARY","Find the selected cell's current scheduled officers or reported-unavailable officers. Summarize schedule status."),
("REPORT_AVAILABILITY","Records a reason for a hold or removes a hold. A removed hold does not automatically make an ineligible officer eligible."),
("VERIFY_PRACTICE_RENEWAL","Checks that a practice roster renewal matches the stored official-style information."),
("SEARCH_DEMO_DUTY, SEARCH_CONTACTS","Return allowed citizen search results for the chosen place. GET_AVAILABILITY_REVISION lets an open page notice availability changes."),
("SAVE_HOME, GET_HOME","Save or retrieve the citizen's chosen home village."),
("AUTO_ASSIGN","Checks the officer, shift and post before creating an assignment. Overlap and rest rules still apply."),
("IMPORT_ROSTER, SUBMIT_EVENT, APPLY_DUE","Receive staff data and process changes when they become due. The workflow also supports controlled reconciliation and reports.")
])
page()
head("More package actions")
para("Some packages also contain older or test-only actions. They remain available for controlled academic checks and compatibility. The single operator does not perform routine attendance confirmation.")
rows([
("GENERATE_DUTY_PLAN, SUPERVISOR_APPROVE","Older planning and approval actions in the core package."),
("CONFIRM_ARRIVAL, EMERGENCY_RELEASE, MANUAL_REPLACEMENT","Older actions for recording actual arrival, releasing a duty or proposing a replacement. The current automatic workflow does not invent arrival."),
("APPLY_PERSONNEL_EVENT","Applies a personnel change received from a trusted source."),
("REPLACE_DOCUMENT, PROPOSE_REPLACEMENT","Roster package actions for controlled document replacement and replacement planning."),
("CONFIGURE, CREATE_SHIFT, DUTY_ACTION","Workflow actions for older controlled setup and duty operations."),
("RECONCILE, LIST_DATA","Review workflow state and return controlled reports."),
("CHECK_STATEMENT, FINISH_STATEMENT","The Phase VI guard checks a change and finishes its audit record."),
("SET_DAY, CLEAR_DAY, GET_DAY","The test clock sets, clears or reads a test date for calendar checks. Access is restricted.")
])
page()
head("5 / Triggers and protection")
para("A trigger runs automatically when a table changes. In the list below, a name starting with an underscore shares the TRG_P6 prefix. The Phase VI triggers call PKG_P6_GUARD to check the calendar rule and record the statement in P6_DML_AUDIT. A blocked action must not change the protected data.")
rows([
("TRG_P6_PROVINCE, _DISTRICT, _SECTOR, _CELL, _VILLAGE","Protect the location tables."),
("TRG_P6_SOURCE_SNAPSHOT, _VILLAGE_REVIEW","Protect the preserved location source and review records."),
("TRG_P6_AUTHORITY_USER, _OFFICER_REFERENCE, _PERSONNEL_SOURCE","Protect authority, officer and source records."),
("TRG_P6_PERSONNEL_EVENT, _PERSONNEL_ROSTER_DOCUMENT, _P5_FEED_EVENT","Protect personnel changes and roster evidence."),
("TRG_P6_PATROL_POST, _POST_COVERAGE, _PUBLIC_DUTY_CONTACT","Protect duty points, coverage and contact channels."),
("TRG_P6_DUTY_SHIFT, _DUTY_ASSIGNMENT, _DUTY_ATTENDANCE, _DUTY_CHANGE_LOG","Protect shifts, assignments, attendance and change history."),
("TRG_P6_P5_OPER_LOCK, _P5_PLAN_TARGET, _P5_WORKFLOW_AUDIT","Protect schedule settings, targets and workflow audit records."),
("TRG_P6_CITIZEN_LOCATION_PREF, _CONTACT_LOOKUP_AUDIT, _HOLIDAYS","Protect saved homes, search audits and holiday rules."),
("TRG_P5_EVENT_SOURCE_GUARD","Checks personnel event source rules before accepting a change.")
])
page()
head("6 / Views, keys and indexes")
para("A view is a saved question. It presents selected data without making a separate copy of the tables.")
rows([
("VW_VERIFIED_DUTY_CONTACTS","The protected search view. It checks current shifts, eligibility, freshness and holds. Scheduled duty is not physical attendance."),
("P6_EMPLOYEE_DRAFT_POSTS","A controlled view for the Phase VI employee restriction exercise."),

])
sub("Keys and constraints")
para("A primary key identifies one row. A foreign key links it to a valid row in another table. A unique rule prevents duplicate values. Check rules reject values outside the allowed range. For example, one officer cannot be assigned twice in the same shift.")
sub("Indexes")
para("An index is like a book's index. It helps Oracle find a record quickly. Examples include indexes on village links, assignment officers and posts, and shift times. Some indexes also enforce unique keys. Removing them can slow searches or break rules.")
sub("Sequences")
para("A sequence supplies new numbers for IDs. The project uses sequences for officers, shifts, assignments, contacts, audit entries and other records. IDs connect records; they do not identify a person's real-world identity.")
page()
head("7 / What was cleaned and kept")
para("The cleanup removed four old standalone procedures, three old standalone functions, six unused reporting views and one unused intake package. They had no database dependents or grants. Their definitions are archived in the project so historical exercises can be restored when needed.")
sub("Why some older records remain")
para("Location source evidence, historical attendance, older personnel changes and audit records support the academic record. They were kept. Deleting them could remove evidence or break links. The Phase VI test clock and employee view remain for controlled security testing.")
sub("How to explain one search")
para("The citizen website calls the public package. Oracle checks the protected duty view, finds assignments for the selected location and current shift, and excludes officers marked unavailable. The result returns through the public package. The website checks the availability revision so old results can be refreshed.")
sub("How to explain one report")
para("The operator submits the report. The operator package stores the hold and releases that officer's open assignments. The scheduler looks for an eligible replacement. The audit records the action. Restoring availability removes the hold only; other eligibility rules still apply.")
sub("Safety and limits")
para("The project is an academic demonstration. A schedule cannot prove physical presence. A person may be absent or no replacement may qualify. In an emergency the citizen page provides 112. Passwords and database credentials are managed separately from the source code.")
para("The cleanup left all operational data and audit history in place. Oracle reported zero invalid schema objects after cleanup.", "SmallA")
doc.build(story, onFirstPage=decorate, onLaterPages=decorate)
print(OUT)
