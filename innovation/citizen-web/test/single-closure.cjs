// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
// Local closure checks. Supply ABANY_TEST_ADMIN_PASSWORD privately.
require('dotenv').config({path:require('node:path').join(__dirname,'../.env.authority'),quiet:true});
require('dotenv').config({path:require('node:path').join(__dirname,'../.env'),quiet:true});
const db=require('oracledb'), assert=require('node:assert/strict');
const {spawn}=require('node:child_process'), path=require('node:path'), crypto=require('node:crypto');
const {validateNationalBundle}=require('../tools/national-roster');
const fs=require('node:fs');
db.outFormat=db.OUT_FORMAT_OBJECT;
const cwd=path.join(__dirname,'..'), marker='Synthetic closure '+crypto.randomUUID();
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
let owner, citizen, operator;
const held=new Set();
const rows=async(sql,binds={})=>(await owner.execute(sql,binds)).rows;
const count=async(sql,binds={})=>Number((await rows(sql,binds))[0].N);
async function poll(fn,ms=180000){
 const end=Date.now()+ms; let last;
 while(Date.now()<end){try{const x=await fn();if(x)return x;}catch(e){last=e;if(e.code?.startsWith('NJS')||e.errorNum||e.code==='ERR_ASSERTION')throw e;}await sleep(1000);}
 throw Error('Timed out waiting for acceptance condition'+(last?' ('+(last.code||last.message)+')':''));
}
function launch(file,extra){
 const p=spawn(process.execPath,[file],{cwd,env:{...process.env,...extra},stdio:['ignore','pipe','pipe'],windowsHide:true});
 p.on('error',e=>console.error('Child launch failed',file,e.code));
 p.stderr.on('data',b=>{const s=b.toString();console.error('Child error',file,(s.match(/Error: [^\r\n]+|ORA-\d{5}|NJS-\d{3}/)||['startup failure'])[0]);});
 p.stdout.resume();return p;
}
async function stop(p){if(!p||p.exitCode!==null)return;const done=new Promise(r=>p.once('exit',r));p.kill();await done;}
async function ready(url){await poll(async()=>{const r=await fetch(url);return r.ok;},30000);}
async function hold(id){
 await owner.execute("BEGIN pkg_abany_operator.report_availability(:id,'Y',:reason); END;",{id,reason:marker});
 await owner.commit();held.add(id);
}
async function restore(id){
 const r=await rows('SELECT reported_unavailable_reason REASON FROM officer_reference WHERE officer_id=:id',{id});
 assert.equal(r[0].REASON,marker,'Refusing to restore a hold owned by someone else');
 await owner.execute("BEGIN pkg_abany_operator.report_availability(:id,'N',:reason); END;",{id,reason:marker});
 await owner.commit();held.delete(id);
}
async function search(village){
 const base='http://127.0.0.1:3300';
 const home=await fetch(base);assert.equal(home.status,200);
 const html=await home.text(), token=html.match(/name="csrf" value="([^"]+)"/);
 assert(token,'Missing citizen CSRF');
 const cookie=home.headers.getSetCookie().map(x=>x.split(';')[0]).join('; ');
 const r=await fetch(base+'/search',{method:'POST',headers:{cookie,'content-type':'application/x-www-form-urlencoded'},
  body:new URLSearchParams({csrf:token[1],search_level:'village',search_key:village,action:'search'})});
 assert.equal(r.status,200);const body=await r.text();
 assert(!/ORA-\d{5}|temporarily unavailable/i.test(body),'Citizen error');
 assert(body.includes('tel:112'),'Missing emergency fallback');return body;
}
async function rejection(doc,fragment){
 try{await owner.execute('BEGIN pkg_abany_operator.verify_practice_renewal(:p); END;',{p:{val:JSON.stringify(doc),type:db.CLOB}});}
 catch(e){assert.equal(e.errorNum,20871);assert(e.message.includes(fragment),e.message);await owner.rollback();return;}
 throw Error('Expected business rejection: '+fragment);
}
async function main(){
 assert(process.env.ABANY_TEST_ADMIN_PASSWORD,'Private owner password required');
 owner=await db.getConnection({user:'CEDRICK_ADMIN',password:process.env.ABANY_TEST_ADMIN_PASSWORD,connectString:process.env.ABANY_AUTH_DB_CONNECT});
 owner.callTimeout=60000;
 const identity=await rows("SELECT USER U,SYS_CONTEXT('USERENV','CON_NAME') P FROM dual");
 assert.equal(identity[0].U,'CEDRICK_ADMIN');assert.equal(identity[0].P,'MON_20251SEN259_CEDRICK_AB_DB');
 if(process.argv.includes('--inspect')){
  console.log('Closure holds',await rows("SELECT officer_id,reported_unavailable_reason FROM officer_reference WHERE reported_unavailable_reason LIKE 'Synthetic closure %'"));
  return;
 }
 if(process.argv.includes('--constraints')){
  console.log(await rows("SELECT constraint_name,table_name,constraint_type,status,validated,search_condition_vc FROM user_constraints WHERE validated<>'VALIDATED' OR status<>'ENABLED'"));
  console.log('Owner privileges',await rows("SELECT privilege FROM session_privs WHERE privilege IN ('CREATE USER','CREATE PLUGGABLE DATABASE','SYSDBA') ORDER BY privilege"));return;
 }
 if(process.argv.includes('--integrity')){
  const checks={
   invalid:"SELECT COUNT(*) N FROM user_objects WHERE status<>'VALID'",
   disabled:"SELECT COUNT(*) N FROM user_constraints WHERE status<>'ENABLED'",
   unvalidated:"SELECT COUNT(*) N FROM user_constraints c JOIN user_tables t ON t.table_name=c.table_name WHERE c.validated<>'VALIDATED'",
   triggers:"SELECT COUNT(*) N FROM user_triggers WHERE trigger_name LIKE 'TRG_P6_%' AND status='ENABLED'",
   nationalSources:"SELECT COUNT(*) N FROM personnel_source WHERE REGEXP_LIKE(source_code,'^P5_ROSTER_NAT26_[0-9]{3}$')",
   uniqueOfficers:"SELECT COUNT(DISTINCT external_officer_ref) N FROM officer_reference WHERE REGEXP_LIKE(source_code,'^P5_ROSTER_NAT26_[0-9]{3}$')",
   mappedVillages:"SELECT COUNT(DISTINCT c.village_id) N FROM post_coverage c JOIN patrol_post p ON p.post_id=c.post_id WHERE p.auto_cell_id IS NOT NULL",
   duplicateSlots:`SELECT COUNT(*) N FROM (SELECT shift_id,post_id FROM duty_assignment WHERE assignment_status IN ('PROPOSED','APPROVED','ACTIVE') GROUP BY shift_id,post_id HAVING COUNT(*)>1)`,
   conflictingDays:`SELECT COUNT(*) N FROM (SELECT d.officer_id,s.auto_day FROM duty_assignment d JOIN duty_shift s ON s.shift_id=d.shift_id WHERE s.auto_day IS NOT NULL AND d.assignment_status IN ('PROPOSED','APPROVED','ACTIVE') GROUP BY d.officer_id,s.auto_day HAVING COUNT(DISTINCT s.auto_slot)>1)`,
   autoAttendance:`SELECT COUNT(*) N FROM duty_attendance a JOIN duty_assignment d ON d.assignment_id=a.assignment_id JOIN duty_shift s ON s.shift_id=d.shift_id WHERE s.auto_day IS NOT NULL`,
   publicDirectGrants:`SELECT COUNT(*) N FROM user_tab_privs_made WHERE grantee='ABANY_WEB' AND table_name IN ('OFFICER_REFERENCE','DUTY_ASSIGNMENT','PERSONNEL_SOURCE')`
  };
  const result={};for(const [k,sql] of Object.entries(checks))result[k]=await count(sql);
  console.log('Integrity',result);
  assert.deepEqual(result,{invalid:0,disabled:0,unvalidated:0,triggers:26,nationalSources:53,uniqueOfficers:25958,mappedVillages:14816,duplicateSlots:0,conflictingDays:0,autoAttendance:0,publicDirectGrants:0});
  const privileges=await rows("SELECT privilege FROM session_privs WHERE privilege IN ('CREATE USER','CREATE PLUGGABLE DATABASE','SYSDBA') ORDER BY privilege");
  console.log('Available owner session privileges',privileges);return;
 }
 if(process.argv.includes('--sql-checks')){
  const dbOut=()=>({dir:db.BIND_OUT,type:db.NUMBER});
  async function ingest(document){
   const r=await owner.execute("BEGIN pkg_p5_workflow.import_roster('P5_WORKFLOW_ADMIN',:p,'N','N',:c,:u,:a,:r); END;",
    {p:{val:document,type:db.CLOB},c:dbOut(),u:dbOut(),a:dbOut(),r:{dir:db.BIND_OUT,type:db.STRING,maxSize:1}});
   return r.outBinds;
  }
  async function denied(document,num,fragment){
   try{await ingest(document);}catch(e){assert.equal(e.errorNum,num);assert(e.message.includes(fragment),e.message);return;}
   throw Error('Expected roster rejection '+fragment);
  }
  const protectedState=async()=> (await rows(`SELECT
   (SELECT COUNT(*) FROM officer_reference) OFFICERS,
   (SELECT COUNT(*) FROM personnel_roster_document) DOCUMENTS,
   (SELECT COUNT(*) FROM p5_feed_event) EVENTS FROM dual`))[0];
  const before=await protectedState();
  try{
   const doc=(await owner.execute("SELECT payload FROM personnel_roster_document WHERE source_code='P5_ROSTER_NAT26_001' AND ROWNUM=1",
    {},{fetchInfo:{PAYLOAD:{type:db.STRING}}})).rows[0].PAYLOAD;
   const replay=await ingest(doc);assert.equal(replay.r,'Y');assert.equal(replay.c,0);assert.equal(replay.u,0);
   const conflict=JSON.parse(doc);conflict.officers[0].public_alias='CHANGED';
   await denied(JSON.stringify(conflict),20852,'Document ID already used with different content');
   await denied('{bad json',20850,'strict JSON');
   const original=JSON.parse(doc);
   const timestamp=(await rows(`SELECT TO_CHAR(SYS_EXTRACT_UTC(SYSTIMESTAMP)-NUMTODSINTERVAL(1,'SECOND'),
    'YYYY-MM-DD"T"HH24:MI:SS')||'+00:00' T FROM dual`))[0].T;
   const testDoc={...original,document_id:'CLOSE_'+crypto.randomUUID().replaceAll('-',''),effective_at:timestamp};
   const bad=structuredClone(testDoc);bad.officers[0].village_id='village-00000000';
   await denied(JSON.stringify(bad),20855,'Unknown authoritative village ID');
   const duplicate=structuredClone(testDoc);duplicate.officers[1]=duplicate.officers[0];
   await denied(JSON.stringify(duplicate),20855,'Invalid or duplicate synthetic officer row');
   await denied(JSON.stringify({...testDoc,source_code:'UNAUTHORIZED'}),20851,'Only registered synthetic roster sources');
   console.log('PASS exact replay, conflicting replay, malformed JSON, invalid village, duplicate officer, unauthorized source');
  }finally{await owner.rollback();}
  assert.deepEqual(await protectedState(),before);
  const id=(await rows("SELECT officer_id ID,source_code SRC FROM officer_reference WHERE source_code='P5_ROSTER_NAT26_001' AND reported_unavailable_at IS NULL FETCH FIRST 1 ROW ONLY"))[0];
  assert.equal(await count('SELECT fn_p5_officer_eligible(:id) N FROM dual',{id:id.ID}),1);
  try{
   await owner.execute("UPDATE personnel_source SET last_success_at=SYSTIMESTAMP-NUMTODSINTERVAL(max_age_minutes+1,'MINUTE') WHERE source_code=:src",{src:id.SRC});
   assert.equal(await count('SELECT fn_p5_officer_eligible(:id) N FROM dual',{id:id.ID}),0);
  }finally{await owner.rollback();}
  assert.equal(await count('SELECT fn_p5_officer_eligible(:id) N FROM dual',{id:id.ID}),1);
  console.log('PASS stale source exclusion and rollback; protected counts unchanged');
  return;
 }
 if(process.argv.includes('--audit')){
  assert(process.env.ABANY_TEST_EMPLOYEE_PASSWORD,'Private employee password required');
  const start=(await rows(`SELECT TO_CHAR(SYS_EXTRACT_UTC(SYSTIMESTAMP),'YYYY-MM-DD"T"HH24:MI:SS.FF6') T FROM dual`))[0].T;
  const tag='closure_'+crypto.randomUUID().replaceAll('-','');
  const employee=await db.getConnection({user:'ABANY_EMPLOYEE',password:process.env.ABANY_TEST_EMPLOYEE_PASSWORD,connectString:process.env.ABANY_AUTH_DB_CONNECT});
  try{
   await assert.rejects(()=>employee.execute('UPDATE /* '+tag+' */ cedrick_admin.officer_reference SET public_alias=public_alias WHERE 1=0'),e=>e.errorNum===942||e.errorNum===1031);
   await employee.rollback();
  }finally{await employee.close();}
  const events=await poll(async()=>{
   const r=await rows(`SELECT dbusername,action_name,object_name,return_code,unified_audit_policies
    FROM unified_audit_trail WHERE dbusername='ABANY_EMPLOYEE' AND action_name='UPDATE'
    AND object_name='OFFICER_REFERENCE' AND return_code IN (942,1031,2004)
    AND unified_audit_policies LIKE '%P6_EMP_FAILED_DML%'
    AND event_timestamp_utc>=TO_TIMESTAMP(:cutoff,'YYYY-MM-DD"T"HH24:MI:SS.FF6')
    AND DBMS_LOB.INSTR(sql_text,:tag)>0`,{cutoff:start,tag});
   return r.length?r:null;
  },30000);
  console.log('PASS fresh denied employee DML audit',events);return;
 }
 if(process.argv.includes('--schedule')){
  assert(require("../tools/operator-vault").current().password,'Private operator password required');
  const sample=await rows(`SELECT d.assignment_id ID,d.officer_id OFFICER,d.shift_id SHIFT,d.post_id POST
   FROM duty_assignment d JOIN duty_shift s ON s.shift_id=d.shift_id
   WHERE s.auto_day IS NOT NULL AND s.shift_start>SYSTIMESTAMP AND d.assignment_status='APPROVED'
   FETCH FIRST 20 ROWS ONLY`);
  assert.equal(sample.length,20);
  operator=launch('tools/operator-server.js',{ABANY_AUTH_PORT:'3301'});
  const base='http://127.0.0.1:3301';await ready(base);
  const home=await fetch(base), html=await home.text(), csrf=html.match(/name="csrf" value="([^"]+)"/)?.[1];
  assert(csrf);const cookie=home.headers.getSetCookie().map(x=>x.split(';')[0]).join('; ');
  const login=await fetch(base+'/login',{method:'POST',redirect:'manual',headers:{cookie,'content-type':'application/x-www-form-urlencoded'},
   body:new URLSearchParams({csrf,password:require("../tools/operator-vault").current().password})});
  assert.equal(login.status,303);
  const auth=login.headers.getSetCookie().map(x=>x.split(';')[0]).join('; ');
  async function status(){const r=await fetch(base+'/summary',{headers:{cookie:auth}});assert.equal(r.status,200);return (await r.json()).workerStatus;}
  const first=await poll(async()=>{const s=await status();return s.startsWith('Last check:')?s:null;},180000);
  const second=await poll(async()=>{await sleep(5500);const s=await status();return s.startsWith('Last check:')&&s!==first?s:null;},180000);
  assert(second);
  for(const x of sample)assert.equal(await count(`SELECT COUNT(*) N FROM duty_assignment WHERE assignment_id=:id
   AND officer_id=:officer AND shift_id=:shift AND post_id=:post AND assignment_status='APPROVED'`,
   {id:x.ID,officer:x.OFFICER,shift:x.SHIFT,post:x.POST}),1);
  console.log('PASS two automatic worker checks and 20 unchanged upcoming assignments');return;
 }
 const baseline=async()=>({
  officers:await count("SELECT COUNT(*) N FROM officer_reference WHERE SUBSTR(source_code,1,15)='P5_ROSTER_NAT26'"),
  posts:await count('SELECT COUNT(*) N FROM patrol_post WHERE auto_cell_id IS NOT NULL'),
  villages:await count('SELECT COUNT(*) N FROM village'),
  geography:await count('SELECT (SELECT COUNT(*) FROM province)+(SELECT COUNT(*) FROM district)+(SELECT COUNT(*) FROM sector)+(SELECT COUNT(*) FROM cell)+(SELECT COUNT(*) FROM village) N FROM dual'),
  invalid:await count("SELECT COUNT(*) N FROM user_objects WHERE status='INVALID'"),
  autoAttendance:await count('SELECT COUNT(*) N FROM duty_attendance a JOIN duty_assignment d ON d.assignment_id=a.assignment_id JOIN duty_shift s ON s.shift_id=d.shift_id WHERE s.auto_day IS NOT NULL')
 });
 const before=await baseline();console.log('Baseline',before);
 assert.deepEqual(before,{officers:25958,posts:2142,villages:14816,geography:17409,invalid:0,autoAttendance:0});
 const raw=fs.readFileSync(path.join(cwd,'../../demo-data/national-cell-roster/ABANYERONDO_National_Officers.json'),'utf8');
 const pack=validateNationalBundle(raw);
 assert.throws(()=>validateNationalBundle(raw+' '),/original approved JSON/);
 const doc=structuredClone(pack.documents[0]);
 await rejection({...doc,source_code:'UNAUTHORIZED'},'limited to the national synthetic roster');
 for(const change of [o=>o.status='SUSPENDED',o=>o.village_id='invalid-village',o=>o.public_alias='CHANGED',o=>o.external_ref='UNKNOWN']){
  const changed=structuredClone(doc);change(changed.officers[0]);
  await rejection(changed,'no longer matches saved official fields');
 }
 console.log('PASS tamper and official-field business rejections');
 // Bound the candidate search before invoking the eligibility function.
 const slots=await rows(`SELECT d.assignment_id ASSIGNMENT,o.public_alias ALIAS,d.officer_id OFFICER,
  d.shift_id SHIFT,d.post_id POST,p.auto_cell_id CELL,
  (SELECT MIN(v.village_id) FROM village v WHERE v.cell_id=p.auto_cell_id) VILLAGE,
  CASE WHEN s.shift_start<=SYSTIMESTAMP THEN 1 ELSE 0 END LIVE
  FROM duty_assignment d JOIN duty_shift s ON s.shift_id=d.shift_id JOIN patrol_post p ON p.post_id=d.post_id
  JOIN officer_reference o ON o.officer_id=d.officer_id
  WHERE s.auto_day IS NOT NULL AND s.shift_end>SYSTIMESTAMP AND d.assignment_status='APPROVED'
  AND p.auto_cell_id IS NOT NULL FETCH FIRST 40 ROWS ONLY`);
 let x;
 for(const slot of slots){
  const n=await count(`SELECT COUNT(*) N FROM officer_reference r JOIN village w ON w.village_id=r.current_village_id
   WHERE w.cell_id=:cell AND r.officer_id<>:old AND r.reported_unavailable_at IS NULL
   AND fn_p5_officer_eligible(r.officer_id)=1
   AND NOT EXISTS(SELECT 1 FROM duty_assignment z WHERE z.officer_id=r.officer_id AND z.shift_id=:shift)`,
   {cell:slot.CELL,old:slot.OFFICER,shift:slot.SHIFT});
  if(n&&await count('SELECT fn_p5_officer_eligible(:id) N FROM dual',{id:slot.OFFICER})===1){x=slot;break;}
 }
 assert(x,'No suitable automatic slot with a replacement');
 console.log('Selected bounded automatic slot',x);
 const live=Boolean(x.LIVE);
 assert.equal(await count('SELECT fn_p5_officer_eligible(:id) N FROM dual',{id:x.OFFICER}),1);
 citizen=launch('server.js',{PORT:'3300'});await ready('http://127.0.0.1:3300/');
 operator=launch('tools/operator-server.js',{ABANY_AUTH_PORT:'3301'});await ready('http://127.0.0.1:3301/');
 console.log('Local acceptance servers ready');
 if(live)assert((await search(x.VILLAGE)).includes(x.ALIAS),'Normal contact missing');
 else assert((await search(x.VILLAGE)).includes('No current local duty contact is listed'),'Expected off-hours fallback');
 await hold(x.OFFICER);
 console.log('Temporary hold committed');
 assert(!(await search(x.VILLAGE)).includes(x.ALIAS),'Held contact still visible');
 assert.equal(await count("SELECT COUNT(*) N FROM duty_assignment WHERE officer_id=:id AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE')",{id:x.OFFICER}),0);
 assert.equal(await count("SELECT COUNT(*) N FROM duty_assignment WHERE assignment_id=:id AND assignment_status='RELEASED'",{id:x.ASSIGNMENT}),1);
 console.log('Release verified; restarting worker');
 await stop(operator);operator=launch('tools/operator-server.js',{ABANY_AUTH_PORT:'3301'});await ready('http://127.0.0.1:3301/');
 console.log('Worker restarted; waiting for slot replacement');
 const replacement=await poll(async()=>{
  const r=await rows(`SELECT d.officer_id ID,o.public_alias ALIAS,fn_p5_officer_eligible(d.officer_id) ELIGIBLE
   FROM duty_assignment d JOIN officer_reference o ON o.officer_id=d.officer_id
   WHERE d.shift_id=:shift AND d.post_id=:post AND d.assignment_status='APPROVED'`,{shift:x.SHIFT,post:x.POST});
  assert(r.length<=1,'Duplicate replacement');
  return r.find(a=>a.ID!==x.OFFICER&&a.ELIGIBLE===1);
 });
 assert.equal(await count('SELECT COUNT(*) N FROM officer_reference WHERE officer_id=:id AND reported_unavailable_at IS NOT NULL AND reported_unavailable_reason=:reason',{id:x.OFFICER,reason:marker}),1);
 assert.equal(await count(`SELECT COUNT(*) N FROM (SELECT shift_id,post_id FROM duty_assignment
  WHERE assignment_status IN ('PROPOSED','APPROVED','ACTIVE') GROUP BY shift_id,post_id HAVING COUNT(*)>1)`),0);
 assert.equal(await count(`SELECT COUNT(*) N FROM (SELECT d.officer_id,s.auto_day FROM duty_assignment d JOIN duty_shift s ON s.shift_id=d.shift_id
  WHERE s.auto_day IS NOT NULL AND d.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')
  GROUP BY d.officer_id,s.auto_day HAVING COUNT(DISTINCT s.auto_slot)>1)`),0);
 if(live)await poll(async()=>(await search(x.VILLAGE)).includes(replacement.ALIAS));
 console.log('PASS actual worker restart and eligible replacement',live?'current':'upcoming; off-hours citizen fallback');
 const candidates=await rows(`SELECT o.officer_id ID FROM officer_reference o JOIN village v ON v.village_id=o.current_village_id
  JOIN personnel_source s ON s.source_code=o.source_code WHERE v.cell_id=:cell AND o.reported_unavailable_at IS NULL
  AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(s.source_label) LIKE 'SYNTHETIC%'`,{cell:x.CELL});
 assert(candidates.length<=20,'Refusing broad test state');
 for(const c of candidates)await hold(c.ID);
 const fallback=await search(x.VILLAGE);
 assert(fallback.includes('No current local duty contact is listed'));assert(!fallback.includes('Synthetic duty officer (demonstration only)'));
 assert(!fallback.includes('Synthetic duty officer'));assert(fallback.includes('112'));
 console.log('PASS citizen no-candidate fallback');
 for(const id of [...held])await restore(id);
 if(live){await poll(async()=>/duty contacts for this/i.test(await search(x.VILLAGE))&&!(await search(x.VILLAGE)).includes('No current local duty contact is listed'));console.log('PASS restored citizen lookup');}
 else {assert((await search(x.VILLAGE)).includes('No current local duty contact is listed'));console.log('PASS off-hours lookup after restoration; daytime contact display not tested');}
 const after=await baseline();console.log('After',after);assert.deepEqual(after,before);
}
main().catch(e=>{console.error('Closure failed:',e.code||'',e.message);process.exitCode=1;}).finally(async()=>{
 for(const id of [...held]){try{await restore(id);}catch(e){console.error('RESTORE REQUIRED for officer ID',id,e.code||e.message);process.exitCode=1;}}
 await stop(operator);await stop(citizen);if(owner)await owner.close();
});
