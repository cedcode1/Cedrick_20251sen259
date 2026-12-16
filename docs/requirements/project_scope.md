# ABANYERONDO — final owner-approved scope (16 December 2026)

The owner approved a **single-operator, exception-based scheduled-duty directory**. This supersedes the former supervisor-confirmed publication requirement for new automatic duty periods only. The November design and Phases IV–VI execution history remain in the previous commits/branches. Do not alter historical attendance records or pretend that the revised policy was tested in those older sessions.

## Purpose
Help citizens find the approved duty contact expected to cover their selected area. This is an academic demonstration using fictional personnel and service channels, not official dispatch, surveillance, personnel discipline or proof of physical attendance.

## One operator
- One interactive operator sign-in (the existing integration-administrator credential, now used as the operator); no routine supervisor approval or check-in.
- Import staff JSON through the existing authenticated, signature-validated process, or the exact pinned national practice file. Preview and save remain transactional.
- The owner approved two consecutive 12-hour periods, 06:00–18:00 and 18:00–06:00 next day, Kigali time. Night duty belongs to its starting date. Scheduling provides a 24-hour window, subject to eligible staff and fresh records.
- The worker creates one practice duty location per staffed cell, maps all villages in that cell, and schedules one eligible officer per location/period. Initial planning is batched; report actual coverage, not an assumed nationwide result.
- Select province, district, sector, cell and optionally officer alias/reference. Record a credible report of unavailability or explicitly restore an availability hold. No movement tracking or personal investigation.
- A report is separate from official personnel status. It persists across shifts, restarts and roster updates; new citizen searches exclude the held officer immediately after commit. Replacement processing is automatic and may take time. Do not revive an old assignment or override official ineligibility on restoration.

## Citizen-first requirements
- Anonymous saved-home or selected district/sector/cell/village search; alternate search must not overwrite saved home.
- Current scheduled window, including the overnight period; valid assignment; eligible officer within the same cell for automatic coverage; no unavailability hold; fresh authorized source and approved, unexpired duty contact. Existing historical manual periods retain their original attendance gate.
- Automatic schedule approval is policy-based, never a PRESENT attendance record. The public UI must explicitly say that physical presence is not verified.
- Scheduled contacts expire at shift end or earlier authoritative/contact freshness deadline. New searches immediately exclude a committed availability change; open browser results expire under the existing maximum 60-second validity policy. No push/instant browser guarantee.
- Preserve 112 fallback and anonymous lookup audit. Never publish unapproved personal phone numbers or treat the fictional practice channel as callable.

## Preserved guarantees
All original 17,409 geographic objects, source/event ordering and signatures, duplicate/replay protection, rest and overlap checks, transactional imports, local least-privilege accounts, citizen facade restrictions and Phase VI employee calendar/audit rules remain in scope. Day and night duties require distinct officers. Adjacent automatic shifts also require distinct officers across midnight. If there is no eligible person, show the location as uncovered.

## Acceptance
See [single-operator delivery and tests](../SINGLE_OPERATOR_FINAL.md). Existing historical manual-mode tests may run on a recoverable isolated idle baseline before activation. The revised automatic path must be tested independently through actual Oracle and both websites. No claim of completion until the observed evidence exists.
