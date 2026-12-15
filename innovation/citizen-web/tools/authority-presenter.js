"use strict";
// IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO
// Presentation only. Oracle remains responsible for every authorization and duty decision.
const stateNames = {
 PROPOSED: 'Waiting for approval', APPROVED: 'Attendance needed', ACTIVE: 'On duty',
 RELEASED: 'Duty ended', CANCELLED: 'Cancelled', COMPLETED: 'Completed', DRAFT: 'Ready to plan',
 VERIFIED_CONTACT: 'Visible to citizens', ACTIVE_NOT_PUBLIC: 'Contact not visible',
 AWAITING_ATTENDANCE: 'Attendance needed', UNCOVERED: 'No officer available',
 DISABLED: 'Unavailable', CLOSED: 'Closed', SUSPENDED: 'Unavailable for duty', DISMISSED: 'Unavailable for duty',
 PENDING: 'Scheduled for later', APPLIED: 'Applied', STALE: 'Older update ignored', QUARANTINED: 'Needs review',
 CONFLICT: 'Conflicting update rejected'
};
const stateLabel = value => stateNames[value] || value;
const cleanName = value => String(value || '').replace(/^SYNTHETIC WORKFLOW /,'').replace(/^SYNTHETIC /,'');
function dateLabel(value) {
 if (!value) return 'Not yet received';
 const date = new Date(value);
 return Number.isFinite(date.getTime()) ? new Intl.DateTimeFormat('en-GB', {
  dateStyle:'medium', timeStyle:'short', timeZone:'Africa/Kigali'
 }).format(date) : 'Time unavailable';
}
function localTimestamp(value) {
 const match = typeof value === 'string' && value.match(/^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2}))?$/);
 if (!match) throw Error('Choose a valid date and time.');
 const [,year,month,day,hour,minute,second='00'] = match;
 const date = new Date(Date.UTC(+year,+month-1,+day,+hour,+minute,+second));
 if (date.getUTCFullYear()!==+year || date.getUTCMonth()!==+month-1 || date.getUTCDate()!==+day ||
     date.getUTCHours()!==+hour || date.getUTCMinutes()!==+minute || date.getUTCSeconds()!==+second) {
  throw Error('Choose a valid date and time.');
 }
 return `${year}-${month}-${day}T${hour}:${minute}:${second}+02:00`;
}
function dashboardModel(data, role, configuredSources, villages = {}, now = Date.now()) {
 const records = Object.fromEntries(data.map(report => [report.kind, report.records]));
 const posts = (records.POSTS || []).map(row => ({
  id:row.POST_ID, name:cleanName(row.POST_LABEL), enabled:row.ENABLED_FLAG==='Y',
  place:villages[row.HOME_VILLAGE_ID] || 'Location selected', villageId:row.HOME_VILLAGE_ID
 }));
 const postNames = new Map(posts.map(post=>[post.id,post.name]));
 const shifts = (records.SHIFTS || []).map(row=>({id:row.SHIFT_ID,
  name:`${dateLabel(row.SHIFT_START)} → ${dateLabel(row.SHIFT_END)}`, state:stateLabel(row.SHIFT_STATUS),
  open:row.SHIFT_STATUS!=='CANCELLED' && new Date(row.SHIFT_END).getTime()>now,
  draft:row.SHIFT_STATUS==='DRAFT' && new Date(row.SHIFT_END).getTime()>now
 }));
 const shiftNames = new Map(shifts.map(shift=>[shift.id,shift.name]));
 const staff = (records.OFFICERS || []).map(row=>({id:row.OFFICER_ID,name:row.PUBLIC_ALIAS,
  available:Number(row.ELIGIBLE)===1, state:row.ROSTER_PRESENT_FLAG==='N'?'Missing from the latest staff list':
   row.ELIGIBILITY_STATUS==='ACTIVE'?(Number(row.ELIGIBLE)===1?'Eligible for planning':'Unavailable — staff information needs review'):stateLabel(row.ELIGIBILITY_STATUS),
  pending:row.PENDING_EFFECTIVE_AT?dateLabel(row.PENDING_EFFECTIVE_AT):null,source:row.SOURCE_CODE
 }));
 const availableStaff = staff.filter(person=>person.available);
 const assignments = (records.ASSIGNMENTS || []).map(row=>({
  id:row.ASSIGNMENT_ID, staffName:row.PUBLIC_ALIAS, postName:postNames.get(row.POST_ID)||'Duty location',
  shiftName:shiftNames.get(row.SHIFT_ID)||'Duty period', state:stateLabel(row.ASSIGNMENT_STATUS),
  proposed:row.ASSIGNMENT_STATUS==='PROPOSED', attendanceNeeded:row.ASSIGNMENT_STATUS==='APPROVED',
  active:row.ASSIGNMENT_STATUS==='ACTIVE', canRelease:['APPROVED','ACTIVE'].includes(row.ASSIGNMENT_STATUS),
  canOverride:['PROPOSED','RELEASED','CANCELLED'].includes(row.ASSIGNMENT_STATUS),
  current:['PROPOSED','APPROVED','ACTIVE'].includes(row.ASSIGNMENT_STATUS),
  replacementOptions:availableStaff.filter(person=>person.id!==row.OFFICER_ID), reason:row.CHANGE_REASON,
  isSupervisor:role==='supervisor'
 }));
 const targets = (records.TARGETS || []).map(row=>({
  shiftId:row.SHIFT_ID, postId:row.POST_ID, postName:postNames.get(row.POST_ID)||cleanName(row.POST_LABEL),
  shiftName:shiftNames.get(row.SHIFT_ID)||`${dateLabel(row.SHIFT_START)} → ${dateLabel(row.SHIFT_END)}`, state:stateLabel(row.COVERAGE_STATUS),
  visible:row.COVERAGE_STATUS==='VERIFIED_CONTACT', uncovered:row.COVERAGE_STATUS==='UNCOVERED',
  removable:['PROPOSED','UNCOVERED'].includes(row.COVERAGE_STATUS) && shifts.some(shift=>shift.id===row.SHIFT_ID&&shift.draft)
 }));
 const contacts = (records.CONTACTS || []).map(row=>({id:row.CONTACT_ID,name:cleanName(row.DISPLAY_LABEL),
  postName:postNames.get(row.POST_ID)||'Duty location', approved:row.APPROVED_FLAG==='Y', isSupervisor:role==='supervisor'
 }));
 const sources = (records.SOURCES || []).map(row=>({code:row.SOURCE_CODE,
  name:row.SOURCE_CODE==='P5_ROSTER_LOCAL'?'Local practice staff records':cleanName(row.SOURCE_CODE.replace(/^P5_ROSTER_/, '').replaceAll('_',' ')),
  enabled:row.ENABLED_FLAG==='Y', lastReceived:dateLabel(row.LAST_SUCCESS_AT)
 }));
 const providerOptions = configuredSources.filter(code=>!sources.some(source=>source.code===code))
  .map(code=>({code,name:code==='P5_ROSTER_LOCAL'?'Local practice staff records':code.replace(/^P5_ROSTER_/,'').replaceAll('_',' ')}));
 const documents = (records.DOCUMENTS || []).map(row=>({name:row.DOCUMENT_ID,received:dateLabel(row.IMPORTED_AT),
  effective:dateLabel(row.EFFECTIVE_AT), count:row.OFFICER_COUNT, absent:row.ABSENT_COUNT}));
 const events = (records.EVENTS || []).map(row=>({name:row.MESSAGE_ID,person:row.EXTERNAL_REF,
  kind:({ENROLLED:'Staff added',TRANSFERRED:'Location changed',SUSPENDED:'Duty eligibility paused',DISMISSED:'Staff eligibility ended',REINSTATED:'Duty eligibility restored'})[row.EVENT_KIND]||row.EVENT_KIND,
  state:stateLabel(row.STATE), effective:dateLabel(row.EFFECTIVE_AT),detail:row.DETAIL}));
 return {posts,enabledPosts:posts.filter(post=>post.enabled),shifts,openShifts:shifts.filter(shift=>shift.open),
  draftShifts:shifts.filter(shift=>shift.draft),staff,sources,providerOptions,documents,events,contacts,targets,
  assignments:assignments.filter(assignment=>assignment.current),pastAssignments:assignments.filter(assignment=>!assignment.current),
  audit:(records.AUDIT||[]).map(row=>({who:row.ACTOR_LOGIN==='P5_WORKFLOW_SUPERVISOR'?'Duty supervisor':'Staff records administrator',
   action:row.ACTION_KIND.replaceAll('_',' ').toLowerCase(),detail:row.DETAIL,when:dateLabel(row.RECORDED_AT)})),
  stats:{approval:assignments.filter(a=>a.proposed).length,attendance:assignments.filter(a=>a.attendanceNeeded).length,
   visible:targets.filter(t=>t.visible).length,uncovered:targets.filter(t=>t.uncovered).length},
  restMinutes:records.POLICY?.[0]?.MIN_REST_MINUTES || 0,
  needsSource:role==='admin'&&sources.length===0,needsStaff:role==='admin'&&sources.length>0&&staff.length===0,
  needsPost:role==='admin'&&staff.length>0&&posts.length===0,
  needsPlan:targets.length===0, isSupervisor:role==='supervisor'};
}
function successMessage(action,result,preview,recovery) {
 let message;
 if(action==='FEED'){
  if(result.state==='CONFLICT') message='This update conflicts with an earlier file. The earlier update was kept; review the change history.';
  else if(result.state) message='Staff update received. Status: '+stateLabel(result.state)+'.';
  else if(result.replay==='Y') message='This staff file was already received. Nothing was changed.';
  else message=(preview?'Preview ready. ':'Staff list saved. ')+`${result.created} new staff, ${result.updated} updated, ${result.absent} missing from this file.`+(preview?' No changes have been saved.':'');
 }else message=({SOURCE:'Staff provider connected.',SOURCE_DISABLE:'Staff provider paused.',SOURCE_ENABLE:'Provider enabled. Upload a fresh staff file before planning duties.',
  POST:'Duty location added.',POST_DISABLE:'Duty location paused.',POST_ENABLE:'Duty location enabled.',COVERAGE:'Village added to this location.',COVERAGE_REMOVE:'Village removed from this location.',
  CONTACT:'Practice contact created. A supervisor must approve it before citizens can see it.',CONTACT_APPROVE:'Duty contact approved.',CONTACT_REVOKE:'Duty contact hidden from citizens.',CONTACT_EXPIRY:'Contact end time saved.',
  SHIFT:'Duty period created. Choose a location below to find available staff.',TARGET:'Duty location added to the plan.',TARGET_REMOVE:'Draft duty removed. Its unconfirmed proposal has been cancelled.',SHIFT_CANCEL:'Duty period cancelled.',
  APPROVE:'Duty approved. Confirm attendance when the officer arrives.',ARRIVAL:'Attendance recorded.',RELEASE:'Departure recorded. The previous duty contact is hidden.',OVERRIDE:'Replacement selected. Approval and attendance are still required.',RECONCILE:'Available staff checked.'})[action]||'Changes saved.';
 if(recovery?.pending) message+=' Automatic matching will try again.';
 else if(recovery?.created) message+=` ${recovery.created} new duty proposal${recovery.created===1?' is':'s are'} waiting for supervisor approval.`;
 else if(recovery?.uncovered) message+=' Some planned locations still have no available officer.';
 return message;
}
function errorText(err) {
 const message=String(err.message||'');
 if(message.includes('National practice data already exists'))return 'The national practice roster is already loaded or a provider is in use. Nothing was changed.';
 if(message.includes('National practice file'))return 'The national practice file could not be saved. Use the original national JSON, not a replacement list. Nothing was changed.';
 const known=[
  ['Choose a valid date and time.','Choose a valid date and time.'],
  ['Shift end must be later','Choose an end time after the start time and after the current time.'],
  ['Set rest policy before','End or cancel open duties before changing the rest time.'],
  ['Set targets before','This duty period has already been approved. Create a new period to plan another location.'],
  ['Configure village coverage first','Add at least one village under Settings → Duty locations before planning this location.'],
  ['Coverage must be','Choose a village in the same sector as this duty location.'],
  ['Coverage not found','This village is not covered by the selected duty location.'],
  ['meaningful reason','Please give a reason with at least five characters.'],
  ['Only draft targets','Only unapproved plans can be removed. Record a departure for confirmed duty.'],
  ['Confirmed duty protects','This duty is already confirmed. Record a departure instead of removing its plan.'],
  ['Duty must be approved','Approve the duty first. Attendance can only be recorded during its duty hours.'],
  ['Only PROPOSED assignments','This duty has changed. Refresh the page before approving it.'],
  ['Shift cancelled or already ended','This duty period has ended or was cancelled. Create a new period.'],
  ['Overlapping assignment','This officer is already assigned during these hours. Choose another officer or time.'],
  ['Post already has a live','This location already has duty during these hours. Review the existing plan.'],
  ['Stale upstream','The staff list is out of date. Ask the staff records administrator to upload a fresh file.'],
  ['Registered enabled','Connect and enable this staff provider in Settings before uploading its file.'],
  ['Preview is for snapshots','Preview is available for staff lists only. Use Save file for a staff change.']
 ];
 for(const [text,label] of known)if(message.includes(text))return label;
 if(err.errorNum===1)return 'This record already exists. Review the saved information before adding it again.';
 if(err.errorNum===20760)return 'Employee changes are not permitted on weekdays or public holidays.';
 if(err.errorNum===20860||err.errorNum===20501)return 'Your role cannot perform this action. Ask the duty supervisor or staff records administrator.';
 if(err.errorNum===20502||err.errorNum===20504||err.errorNum===20865)return 'This officer cannot take this duty. Check their eligibility, location and other duties, then choose another officer.';
 if(err.errorNum===2291||err.errorNum===1403)return 'The selected record could not be found. Refresh this page and choose again.';
 if(err.errorNum>=20840&&err.errorNum<=20859)return 'The staff file could not be saved. Check its date, contents and missing-staff confirmation, then choose the corrected file.';
 if(/envelope|encoding|signature|source mismatch|JSON|Untrusted|payload/i.test(message))return 'This file could not be verified. Choose the original signed practice file supplied by the staff provider.';
 return 'The change could not be saved. Check the selected details and refresh the page. If it still fails, ask the system administrator to check the service log.';
}
module.exports={dashboardModel,dateLabel,localTimestamp,successMessage,errorText};
