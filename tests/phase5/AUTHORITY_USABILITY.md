# Authority website usability correction — 14 December 2026

The owner found the first authority screen too hard to use. It exposed A/B parameters, typed record IDs, raw Oracle status names, ISO timestamps and a signed JSON text box. This revision changes the interface while retaining the existing Oracle workflow and role permissions.

The workspace now opens at a task overview and separates **Plan duties**, **Attendance**, **Duty contacts**, **Staff records**, and occasional **Settings**. Contextual buttons reflect the actual duty state. Staff, duty periods and locations appear by name; opaque IDs remain hidden form values. Staff upload uses a file picker with separate preview and save actions. The location form reads the original five-level geography through the existing restricted ABANY_WEB account. Calendar controls accept Kigali local time and the server supplies the explicit +02:00 offset required by Oracle. The database still checks eligibility, overlap, approval, attendance, visibility and authorization. Errors and success messages describe the next action in everyday language. Reports are readable tables under the task they support; history remains expandable.

The practice-data label is always visible. The UI does not claim a contact is public merely because it has been approved: the Plan duties status comes from Oracle's verified-contact view. A missing or ineligible officer is not shown as available for planning. Supervisor controls are absent from the administrator screen and the existing server/database checks still deny direct attempts.

Verification after the change:

- `npm test`: 20 passing tests, including date validation, role-specific controls, escaped text, and visibility wording.
- `node test/workflow-http.integration.js` against the owner's Oracle PDB: signed preview/save, calendar duty creation, real geography, proposal, supervisor approval, attendance, citizen publication, stopped-worker expiry, restart/replacement, release, fallback and fixture cleanup passed. See `screenshots/phase5_authority_usability_http.txt`.
- Isolated headless layout check: desktop 1365 px and phone 375 px fit without page overflow or JavaScript errors; real five-level Gihanga selection worked; a rejected date preserved the form values. See `screenshots/phase5_authority_usability_layout.txt`. This check used its own temporary browser profile and did not create owner evidence images.

The original C01–C09 SQL and HTTP evidence remains historical. Owner browser screenshots remain pending and must be captured from the revised page using [OWNER_SCREENSHOT_GUIDE.md](OWNER_SCREENSHOT_GUIDE.md). The branch must not be merged before owner review. This is an academic practice workflow; feedback from actual nontechnical users would be needed to validate the final wording and navigation in use.
