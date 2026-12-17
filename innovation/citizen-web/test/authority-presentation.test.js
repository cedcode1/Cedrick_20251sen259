// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const handlebars=require('handlebars').create();
const {dashboardModel,localTimestamp,successMessage,errorText}=require('../tools/authority-presenter');
const tools=path.join(__dirname,'../tools');
handlebars.registerPartial('token','<input type="hidden" name="csrf" value="{{@root.csrf}}">');
handlebars.registerPartial('villagePicker',fs.readFileSync(path.join(tools,'authority-assets/village-picker.hbs'),'utf8'));
const template=handlebars.compile(fs.readFileSync(path.join(tools,'authority.hbs'),'utf8'));
const reports=entries=>Object.entries(entries).map(([kind,records])=>({kind,records}));
test('sign-in makes each job and its password field explicit',()=>{
 const html=template({login:true,csrf:'test-token'});
 assert.match(html,/name="role" value="admin"/);
 assert.match(html,/name="role" value="supervisor"/);
 assert.match(html,/Staff records password/);
 assert.match(html,/Duty supervisor password/);
 assert.match(html,/role="tablist"/);
 assert.match(html,/aria-controls="supervisor-login"/);
 assert.match(html,/aria-controls="admin-login"/);
 assert.doesNotMatch(html,/<select name="role">/);
});
function fixture(status='PROPOSED',coverage='PROPOSED') {
 return reports({POLICY:[{MIN_REST_MINUTES:30}],POSTS:[{POST_ID:7,POST_LABEL:'SYNTHETIC WORKFLOW Gihanga post',HOME_VILLAGE_ID:'village-a',ENABLED_FLAG:'Y'}],
  SHIFTS:[{SHIFT_ID:9,SHIFT_START:'2026-12-14T18:00:00Z',SHIFT_END:'2026-12-15T04:00:00Z',SHIFT_STATUS:'DRAFT'}],
  TARGETS:[{SHIFT_ID:9,POST_ID:7,COVERAGE_STATUS:coverage}],
  OFFICERS:[{OFFICER_ID:12,PUBLIC_ALIAS:'SYNTHETIC ALPHA <script>',ROSTER_PRESENT_FLAG:'Y',ELIGIBILITY_STATUS:'ACTIVE',ELIGIBLE:1},
   {OFFICER_ID:13,PUBLIC_ALIAS:'SYNTHETIC BETA',ROSTER_PRESENT_FLAG:'Y',ELIGIBILITY_STATUS:'ACTIVE',ELIGIBLE:1}],
  ASSIGNMENTS:[{ASSIGNMENT_ID:17,SHIFT_ID:9,POST_ID:7,OFFICER_ID:12,PUBLIC_ALIAS:'SYNTHETIC ALPHA <script>',ASSIGNMENT_STATUS:status}],
  CONTACTS:[{CONTACT_ID:21,POST_ID:7,DISPLAY_LABEL:'SYNTHETIC Practice contact',APPROVED_FLAG:'N'}]});
}
function render(role,status,coverage) {
 return template({csrf:'private-test-token',loggedIn:true,isAdmin:role==='admin',...dashboardModel(fixture(status,coverage),role,['P5_ROSTER_LOCAL'],{},Date.parse('2026-12-14T18:10:00Z'))});
}
test('Kigali calendar entry preserves overnight dates and rejects impossible or ambiguous input',()=>{
 assert.equal(localTimestamp('2026-12-14T20:30'),'2026-12-14T20:30:00+02:00');
 assert.equal(localTimestamp('2026-12-15T06:00'),'2026-12-15T06:00:00+02:00');
 for(const value of ['2026-02-30T20:00','2026-12-14T24:00','2026-13-01T10:00','2026-12-14T10:60','2026-12-14T20:00Z','',null,[]])assert.throws(()=>localTimestamp(value));
});
test('approved staff is not described as present or public; only verified target counts as public',()=>{
 const model=dashboardModel(fixture('APPROVED','AWAITING_ATTENDANCE'),'supervisor',[],{},Date.parse('2026-12-14T18:10:00Z'));
 assert.equal(model.stats.attendance,1);assert.equal(model.stats.visible,0);assert.equal(model.assignments[0].active,false);
 assert.equal(model.staff[0].state,'Eligible for planning');
 const active=dashboardModel(fixture('ACTIVE','ACTIVE_NOT_PUBLIC'),'supervisor',[]);
 assert.equal(active.stats.visible,0);
 const verified=dashboardModel(fixture('ACTIVE','VERIFIED_CONTACT'),'supervisor',[]);
 assert.equal(verified.stats.visible,1);
});
test('rendered proposal uses names, contextual buttons and hidden record references; escapes names',()=>{
 const html=render('supervisor','PROPOSED','PROPOSED');
 assert.match(html,/Approve duty/);assert.doesNotMatch(html,/Mark present/);
 assert.match(html,/name="a" value="17"/);assert.match(html,/Gihanga post/);
 assert.match(html,/SYNTHETIC ALPHA &lt;script&gt;/);assert.doesNotMatch(html,/<script>/);
 assert.match(html,/name="csrf" value="private-test-token"/);
 assert.doesNotMatch(html,/>Assignment ID|>Shift ID|>Contact ID|>A <|>B </);
});
test('attendance controls follow duty state and are absent from administrator view',()=>{
 assert.match(render('supervisor','APPROVED','AWAITING_ATTENDANCE'),/name="b" value="Y"[^>]*>Mark present/);
 const active=render('supervisor','ACTIVE','ACTIVE_NOT_PUBLIC');
 assert.match(active,/Confirm departure/);assert.doesNotMatch(active,/Mark present|>Approve duty</);
 const admin=render('admin','APPROVED','AWAITING_ATTENDANCE');
 assert.doesNotMatch(admin,/Mark present|Confirm departure|>Approve duty</);
 assert.match(admin,/Only a duty supervisor/);
});
test('administrator setup uses a cascading village picker and hides JSON entry',()=>{
 const html=render('admin','PROPOSED','PROPOSED');
 assert.match(html,/type="datetime-local" name="start"/);
 assert.match(html,/data-level="village" name="b" required disabled/);
 assert.match(html,/type="hidden" id="envelope" name="envelope"/);
 assert.doesNotMatch(html,/<textarea|Integration administrator|ISO timestamp|Numeric ID/);
 const supervisor=render('supervisor','PROPOSED','PROPOSED');
 assert.doesNotMatch(supervisor,/id="settings"|id="feed-form"/);
});
test('notices distinguish previews, exact replays and conflicting updates without claiming success',()=>{
 assert.match(successMessage('FEED',{created:2,updated:0,absent:0},true),/No changes have been saved/);
 assert.match(successMessage('FEED',{replay:'Y'},false),/already received/);
 assert.match(successMessage('FEED',{state:'CONFLICT'},false),/conflicts.*earlier update was kept/);
 assert.match(errorText({errorNum:20517,message:'Duty must be approved and currently within shift hours.'}),/during its duty hours/);
 assert.doesNotMatch(errorText({message:'secret password / private stack'}),/secret password/);
});
