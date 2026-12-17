> Historical Phase V record. The implementation and acceptance records are now on main. The 16 SQL screenshots are retained in the repository. The final single-operator workflow supersedes the approval and attendance workflow described below. See [Phase V documentation](../../plsql/README.md).

# Authority website usability correction — 14 December 2026

The owner found the first authority screen too hard to use. It exposed A/B parameters, typed record IDs, raw Oracle status names, ISO timestamps and a signed JSON text box. This revision changes the interface while retaining the existing Oracle workflow and role permissions.

The workspace now opens at a task overview and separates **Plan duties**, **Attendance**, **Duty contacts**, **Staff records**, and occasional **Settings**. Contextual buttons reflect the actual duty state. Staff, duty periods and locations appear by name; opaque IDs remain hidden form values. Staff upload uses a file picker with separate preview and save actions. The location form reads the original five-level geography through the existing restricted ABANY_WEB account. Calendar controls accept Kigali local time and the server supplies the explicit +02:00 offset required by Oracle. The database still checks eligibility, overlap, approval, attendance, visibility and authorization. Errors and success messages describe the next action in everyday language. Reports are readable tables under the task they support; history remains expandable.

The practice-data label is always visible. The UI does not claim a contact is public merely because it has been approved: the Plan duties status comes from Oracle's verified-contact view. A missing or ineligible officer is not shown as available for planning. Supervisor controls are absent from the administrator screen and the existing server/database checks still deny direct attempts.

Verification after the change:

- `npm test`: 20 passing tests before the follow-up, with a seventh authority presentation test added afterward, including date validation, role-specific controls, escaped text, and visibility wording.
- `node test/workflow-http.integration.js` against the owner's Oracle PDB: signed preview/save, calendar duty creation, real geography, proposal, supervisor approval, attendance, citizen publication, stopped-worker expiry, restart/replacement, release, fallback and fixture cleanup passed. See `screenshots/phase5_authority_usability_http.txt`.
- Isolated headless layout check: desktop 1365 px and phone 375 px fit without page overflow or JavaScript errors; real five-level Gihanga selection worked; a rejected date preserved the form values. See `screenshots/phase5_authority_usability_layout.txt`. This check used its own temporary browser profile and did not create owner evidence images.

The original C01–C09 SQL and HTTP evidence remains historical. Historical browser capture instructions are in [OWNER_SCREENSHOT_GUIDE.md](OWNER_SCREENSHOT_GUIDE.md). Phase V browser PNGs are not tracked in main. This is an academic practice workflow; feedback from actual nontechnical users would be needed to validate the final wording and navigation in use.

## Follow-up after owner review

The owner reported that the first revision still felt too complicated and that previous login details failed. Both configured roles were verified to sign in against the running server. The old role dropdown defaulted to supervisor, which could make the administrator password look wrong. Sign-in now uses two named job cards, with distinct local website passwords reset to memorable passphrases. The administrator's routine path is now: add one signed staff file, add one named location/village, then the supervisor approves its created practice contact. A saved staff file registers its configured signed source automatically. A new location creates its initial village coverage and practice contact in one Oracle transaction; rollback leaves none of those records if any step fails. Provider controls and extra village coverage remain available for occasional changes. The main navigation now uses role-specific plain labels, and worker details are under System status. The Oracle acceptance flow was rerun after these changes with preview rollback, source setup, compound post setup and public visibility checks.

Final follow-up checks: both new local website passwords returned HTTP 303 on sign-in and an HTTP 200 Oracle-backed dashboard; the new sign-in layout and all six task views fit desktop and 375 px phone widths; the authority presentation tests pass 7/7 and the full suite passed 20/20 before the extra login test. The revised connected run is `screenshots/phase5_authority_usability_simplified_http.txt`.

## Sliding role sign-in

After owner feedback about the two login cards stacking on a phone, sign-in now presents one role at a time with a sliding switch. The selected role has its own password label; an incorrect administrator login returns to the administrator card. The switch is keyboard operable and marks the offscreen form inert for focus and screen readers. With JavaScript unavailable, both forms remain visible as a fallback. The phone-width browser check confirmed one visible card and no horizontal overflow.

The signed roster upload limit is 5 MB of source JSON and 5,000 officer rows. The browser accepts the corresponding larger signed envelope. The same limits are enforced by the Oracle roster package and were recompiled in the private PDB on 15 December 2026. The upgrade evidence is `screenshots/phase5_roster_limit_upgrade.txt`.
