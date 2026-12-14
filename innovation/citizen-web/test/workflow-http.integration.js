"use strict";
// IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO
// C09 real HTTP/Oracle scenario. Starts only its own loopback server processes.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const {spawn} = require('node:child_process');
const {once} = require('node:events');
require('dotenv').config({path:path.join(__dirname,'../.env.authority')});
require('dotenv').config({path:path.join(__dirname,'../.env')});
const db = require('oracledb');
const {signEnvelope} = require('../tools/feed-envelope');
db.outFormat = db.OUT_FORMAT_OBJECT;
const root = path.resolve(__dirname,'..');
const run = 'HTTP_'+Date.now().toString(36).toUpperCase();
const source = 'P5_ROSTER_'+run;
const postLabel = 'SYNTHETIC WORKFLOW '+run;
const evidence = path.resolve(root,process.env.ABANY_TEST_OUTPUT||'../../screenshots/phase5_final_integrated_http.txt');
const logs = [];
const pass = message => { const line='PASS '+new Date().toISOString()+' '+message; logs.push(line); console.log(line); };
const sleep = ms => new Promise(resolve=>setTimeout(resolve,ms));
const outNumber = () => ({dir:db.BIND_OUT,type:db.NUMBER});
const iso = date => new Date(date).toISOString().replace(/\.\d{3}Z$/,'+00:00');
const keys = JSON.parse(process.env.ABANY_FEED_KEYS);
const key = Object.values(keys)[0];
const children = new Set();
function start(file, extra) {
 const child=spawn(process.execPath,[file],{cwd:root,env:{...process.env,...extra},windowsHide:true,stdio:['ignore','pipe','pipe']});
 children.add(child);
 child.stdout.on('data',()=>{});
 child.stderr.on('data',chunk=>logs.push('SERVER '+chunk.toString().trim()));
 return child;
}
async function stop(child) { if(child && child.exitCode===null){const done=once(child,'exit'); child.kill(); await done;} children.delete(child); }
class Browser {
 constructor(port){this.url='http://127.0.0.1:'+port;this.cookies=new Map();this.csrf='';}
 async request(route, fields) {
  const response=await fetch(this.url+route,{method:fields?'POST':'GET',redirect:'manual',headers:{Cookie:[...this.cookies].map(([k,v])=>k+'='+v).join('; '),...(fields?{'Content-Type':'application/x-www-form-urlencoded'}:{})},body:fields?new URLSearchParams({csrf:this.csrf,...fields}):undefined,signal:AbortSignal.timeout(20000)});
  for(const cookie of response.headers.getSetCookie()){const pair=cookie.split(';')[0], at=pair.indexOf('=');this.cookies.set(pair.slice(0,at),pair.slice(at+1));}
  const html=await response.text();
  const token=html.match(/name="csrf" value="([^"]+)"/); if(token)this.csrf=token[1];
  return {status:response.status,html};
 }
 async action(fields,status=303){const r=await this.request('/action',fields);assert.equal(r.status,status,r.html.slice(0,400));return r;}
 async login(role){await this.request('/');const r=await this.request('/login',{role,password:process.env[role==='admin'?'ABANY_AUTH_ADMIN_PASSWORD':'ABANY_AUTH_SUP_PASSWORD']});assert.equal(r.status,303);await this.request('/');}
}
async function ready(browser){for(let i=0;i<80;i++){try{const r=await browser.request('/');if(r.status===200)return;}catch{}await sleep(250);}throw Error('Local server failed to become ready');}
async function main(){
 const owner=await db.getConnection({user:'CEDRICK_ADMIN',password:process.env.ABANY_TEST_ADMIN_PASSWORD,connectString:process.env.ABANY_DB_CONNECT});
 const adminDb=await db.getConnection({user:'ABANY_AUTH_ADMIN',password:process.env.ABANY_AUTH_ADMIN_DB_PASSWORD,connectString:process.env.ABANY_AUTH_DB_CONNECT});
 const one=async(sql,binds={})=>(await owner.execute(sql,binds)).rows[0];
 let authority,citizen,post,shift,contact,first,replacement,clientKey,startAudit,failed;
 const rosterAuditIds=[];
 const admin=new Browser(3401), supervisor=new Browser(3401), publicBrowser=new Browser(3400);
 const authorityEnv={ABANY_AUTH_PORT:'3401',ABANY_FEED_KEYS:JSON.stringify({...keys,[source]:key})};
 try{
  const identity=await one("SELECT USER U,SYS_CONTEXT('USERENV','CON_NAME') PDB,SYSTIMESTAMP T FROM dual");
  assert.equal(identity.PDB,'MON_20251SEN259_CEDRICK_AB_DB'); pass('Actual owner identity '+JSON.stringify(identity));
  const existing=await one('SELECT (SELECT COUNT(*) FROM p5_plan_target)+(SELECT COUNT(*) FROM officer_reference) N FROM dual');
  assert.equal(existing.N,0,'Integration requires the documented idle academic operational baseline');
  startAudit=(await one('SELECT NVL(MAX(audit_id),0) N FROM p5_workflow_audit')).N;
  citizen=start('server.js',{PORT:'3400'});authority=start('tools/authority-server.js',authorityEnv);
  await ready(publicBrowser);await ready(admin);await admin.login('admin');await supervisor.login('supervisor');
  const unauthenticated=new Browser(3401);
  assert.equal((await unauthenticated.request('/places?level=district&parent=province-1')).status,303);
  assert.equal((await supervisor.request('/places?level=district&parent=province-1')).status,403);
  assert.equal((await admin.request('/places?level=__proto__&parent=test')).status,400);
  const places=await admin.request('/places?level=province&parent=test');assert.equal(places.status,400);
  const chain=await one("SELECT d.province_id P,d.district_id D,s.sector_id S,c.cell_id C FROM village v JOIN cell c ON c.cell_id=v.cell_id JOIN sector s ON s.sector_id=c.sector_id JOIN district d ON d.district_id=s.district_id WHERE v.village_id='village-11010102'");
  for(const [level,parent] of [['district',chain.P],['sector',chain.D],['cell',chain.S],['village',chain.C]]){
   const result=await admin.request('/places?level='+level+'&parent='+parent);assert.equal(result.status,200);assert(JSON.parse(result.html).length>0);
  }
  const initialAdmin=await admin.request('/');assert.match(initialAdmin.html,/Staff records administrator/);assert.match(initialAdmin.html,/data-level="province"/);
  assert.doesNotMatch(initialAdmin.html,/>Assignment ID|>Shift ID|>Contact ID|<textarea/);
  pass('Simplified authority UI: real geography choices, role gates and no manual record-ID or JSON input');
  const duplicate=await one('SELECT cell_id C,village_name N FROM village GROUP BY cell_id,village_name HAVING COUNT(*)>1 FETCH FIRST 1 ROW ONLY');
  const options=await publicBrowser.request('/location-options?level=village&parent='+encodeURIComponent(duplicate.C));
  assert.equal(options.status,200);
  const matches=JSON.parse(options.html).filter(row=>row.NAME===duplicate.N);
  assert(matches.length>1);
  assert.equal(new Set(matches.map(row=>row.DISPLAY_NAME)).size,matches.length);
  for(const row of matches)assert(row.DISPLAY_NAME.includes(row.ID));
  pass('Actual repeated same-cell village labels expose distinct original identifiers');
  const databaseNow=async()=>Date.parse((await one("SELECT TO_CHAR(SYS_EXTRACT_UTC(SYSTIMESTAMP),'YYYY-MM-DD\"T\"HH24:MI:SS.FF3\"Z\"') T FROM dual")).T);
  const roster=async(id,officers)=>({source_code:source,document_id:id,effective_at:iso(await databaseNow()-1000),officers});
  const officers=['A','B'].map(external_ref=>({external_ref,public_alias:'SYNTHETIC '+run+' '+external_ref,village_id:'village-11010102',status:'ACTIVE'}));
  const send=async(document,options={})=>{
   const result=await admin.action({action:'FEED',envelope:JSON.stringify(signEnvelope(document.officers?'ROSTER':'EVENT',Buffer.from(JSON.stringify(document)),key)),...options});
   if(document.officers && !options.preview){
    const ownAudit=await one("SELECT MAX(audit_id) ID FROM p5_workflow_audit WHERE audit_id>:id AND action_kind='ROSTER_IMPORT' AND actor_login='P5_WORKFLOW_ADMIN'",{id:startAudit});
    if(ownAudit.ID)rosterAuditIds.push(ownAudit.ID);
   }
   return result;
  };
  const document=await roster('initial',officers);
  await send(document,{preview:'Y'});
  assert.equal((await one('SELECT COUNT(*) N FROM officer_reference WHERE source_code=:s',{s:source})).N,0);
  assert.equal((await one('SELECT COUNT(*) N FROM personnel_source WHERE source_code=:s',{s:source})).N,0);
  pass('Signed roster preview persisted neither staff nor automatic provider setup');
  await send(document);assert.equal((await one('SELECT COUNT(*) N FROM officer_reference WHERE source_code=:s',{s:source})).N,2);pass('Signed roster committed and provider connected in one action');
  await admin.action({action:'POST',a:run,b:'village-11010102',setup:'Y'});post=(await one('SELECT post_id ID FROM patrol_post WHERE post_label=:label',{label:postLabel})).ID;
  assert.equal((await one('SELECT COUNT(*) N FROM post_coverage WHERE post_id=:p',{p:post})).N,1);
  contact=(await one('SELECT contact_id ID FROM public_duty_contact WHERE post_id=:p',{p:post})).ID;
  pass('One location form created its coverage and practice contact atomically');
  const beforeInvalid=(await one('SELECT COUNT(*) N FROM duty_shift')).N;
  const invalidDate=await supervisor.action({action:'SHIFT',start:'2026-02-30T20:00',end:'2026-12-31T06:00'},400);
  assert.match(invalidDate.html,/Choose a valid date and time/);assert.equal((await one('SELECT COUNT(*) N FROM duty_shift')).N,beforeInvalid);
  const now=await databaseNow();
  const local=date=>new Date(date+2*60*60*1000).toISOString().slice(0,19);
  await supervisor.action({action:'SHIFT',start:local(now-60000),end:local(now+3600000)});
  shift=(await one("SELECT TO_NUMBER(object_ref) ID FROM p5_workflow_audit WHERE audit_id>:id AND action_kind='CREATE_SHIFT' ORDER BY audit_id DESC FETCH FIRST 1 ROW ONLY",{id:startAudit})).ID;
  await supervisor.action({action:'TARGET',a:shift,b:post});
  const assignment=async()=>one("SELECT a.assignment_id ID,a.assignment_status STATUS,o.external_officer_ref REF FROM duty_assignment a JOIN officer_reference o ON o.officer_id=a.officer_id WHERE a.shift_id=:h AND a.post_id=:p AND a.assignment_status IN ('PROPOSED','APPROVED','ACTIVE')",{h:shift,p:post});
  first=await assignment();assert.equal(first.STATUS,'PROPOSED');
  const planningPage=await supervisor.request('/');assert.match(planningPage.html,/Approve duty/);assert.match(planningPage.html,/Waiting for approval/);assert.match(planningPage.html,new RegExp(run));
  const privateAdmin=await admin.request('/');assert.doesNotMatch(privateAdmin.html,/>Approve duty</);
  pass('Calendar duty entry saved through real Oracle; named proposal cards show supervisor-only approval');
  const search=async(expected,alias)=>{const r=await publicBrowser.request('/search',{search_level:'VILLAGE',search_key:'village-11010102',action:'search'});assert.equal(r.status,200);assert.match(r.html,new RegExp(expected+' verified contacts'));if(alias)assert(r.html.includes(alias));if(!expected)assert(r.html.includes('112'));return r;};
  await search(0);pass('Proposed officer hidden from anonymous citizen HTTP');
  for(const action of ['APPROVE','ARRIVAL','RELEASE','OVERRIDE'])await admin.action({action,a:first.ID,b:'Y',reason:'Synthetic denied action'},403);
  for(const action of ['APPROVE','ARRIVAL','RELEASE','OVERRIDE']){
   await assert.rejects(adminDb.execute("BEGIN cedrick_admin.pkg_p5_workflow.duty_action('P5_WORKFLOW_ADMIN',:action,:id,'Y','Synthetic denial',:r); END;",{action,id:first.ID,r:outNumber()}),error=>error.errorNum===20860);
  }
  pass('Integration admin denied supervisor decisions through HTTP and valid direct Oracle call');
  await supervisor.action({action:'APPROVE',a:first.ID});await search(0);
  const attendancePage=await supervisor.request('/');assert.match(attendancePage.html,/>Mark present</);assert.match(attendancePage.html,/>Mark absent</);assert.doesNotMatch(attendancePage.html,/>Approve duty</);
  pass('Supervisor approval alone remains hidden; authority card now asks for attendance');
  await supervisor.action({action:'CONTACT_APPROVE',a:contact});await supervisor.action({action:'ARRIVAL',a:first.ID,b:'Y'});await search(1,'SYNTHETIC '+run+' '+first.REF);pass('Independent supervisor attendance publishes only the verified synthetic contact');
  const eventNow=await databaseNow(), effective=eventNow+15000;
  await send({source_code:source,event_id:'suspend_A',external_ref:first.REF,event_kind:'SUSPENDED',effective_at:iso(effective),occurred_at:iso(eventNow)});
  await stop(authority);authority=null;
  await search(1,'SYNTHETIC '+run+' '+first.REF);pass('Worker process stopped and future event does not hide the current duty prematurely');
  while(await databaseNow()<effective+1000)await sleep(400);
  await search(0);assert.equal((await one("SELECT state S FROM p5_feed_event WHERE source_code=:s AND message_id='suspend_A'",{s:source})).S,'PENDING');
  pass('At effective boundary citizen hides duty while actual event remains PENDING and authority process is stopped');
  authority=start('tools/authority-server.js',authorityEnv);await ready(admin);
  for(let i=0;i<80;i++){if((await one("SELECT state S FROM p5_feed_event WHERE source_code=:s AND message_id='suspend_A'",{s:source})).S==='APPLIED')break;await sleep(250);}
  assert.equal((await one("SELECT state S FROM p5_feed_event WHERE source_code=:s AND message_id='suspend_A'",{s:source})).S,'APPLIED');
  for(let i=0;i<80;i++){replacement=await assignment();if(replacement?.STATUS==='PROPOSED')break;await sleep(250);}
  assert.equal(replacement?.STATUS,'PROPOSED');assert.notEqual(replacement.ID,first.ID);await search(0);pass('Nonempty startup worker applied pending suspension and proposed a hidden replacement '+JSON.stringify(replacement));
  await supervisor.request('/');await supervisor.action({action:'APPROVE',a:replacement.ID});await search(0);await supervisor.action({action:'ARRIVAL',a:replacement.ID,b:'Y'});await search(1,'SYNTHETIC '+run+' '+replacement.REF);pass('Replacement appears only after new supervisor approval and presence');
  await supervisor.action({action:'RELEASE',a:replacement.ID,reason:'Synthetic emergency departure'});await search(0);pass('Emergency release and no-candidate fallback verified through both websites');
  const audit=await owner.execute('SELECT actor_login,action_kind,object_ref,detail FROM p5_workflow_audit WHERE audit_id>:id ORDER BY audit_id',{id:startAudit});logs.push('ACTUAL AUDIT '+JSON.stringify(audit.rows));
  const cookie=publicBrowser.cookies.get('abany_citizen');if(cookie)clientKey=JSON.parse(Buffer.from(decodeURIComponent(cookie),'base64').toString()).clientKey;
 }catch(error){failed=error;logs.push('FAIL '+(error.code||'')+' '+error.message);}
 finally{
  for(const child of [...children])await stop(child);
  try{
   const assignments='(SELECT assignment_id FROM duty_assignment WHERE officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=:s))';
   const args={s:source};
   await owner.execute('DELETE FROM duty_attendance WHERE assignment_id IN '+assignments,args);
   await owner.execute('DELETE FROM duty_change_log WHERE assignment_id IN '+assignments,args);
   await owner.execute('DELETE FROM duty_assignment WHERE officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=:s)',args);
   if(post){await owner.execute('DELETE FROM p5_plan_target WHERE post_id=:p',{p:post});await owner.execute('DELETE FROM public_duty_contact WHERE post_id=:p',{p:post});await owner.execute('DELETE FROM post_coverage WHERE post_id=:p',{p:post});await owner.execute('DELETE FROM patrol_post WHERE post_id=:p',{p:post});}
   if(shift)await owner.execute('DELETE FROM duty_shift WHERE shift_id=:h',{h:shift});
   for(const table of ['personnel_event','personnel_roster_document','p5_feed_event','officer_reference','personnel_source'])await owner.execute('DELETE FROM '+table+' WHERE source_code=:s',args);
   const refs=[source,String(post),String(shift),String(contact),String(first?.ID),String(replacement?.ID),source+':suspend_A'];
   for(const ref of refs)await owner.execute('DELETE FROM p5_workflow_audit WHERE audit_id>:id AND object_ref=:ref',{id:startAudit||0,ref});
   for(const id of rosterAuditIds)await owner.execute("DELETE FROM p5_workflow_audit WHERE audit_id=:id AND action_kind='ROSTER_IMPORT'",{id});
   const cookie=publicBrowser.cookies.get('abany_citizen');if(cookie)clientKey=JSON.parse(Buffer.from(decodeURIComponent(cookie),'base64').toString()).clientKey;
   if(clientKey){await owner.execute('DELETE FROM contact_lookup_audit WHERE client_key=:c',{c:clientKey});await owner.execute('DELETE FROM citizen_location_pref WHERE client_key=:c',{c:clientKey});}
   await owner.commit();assert.equal((await one('SELECT COUNT(*) N FROM personnel_source WHERE source_code=:s',args)).N,0);pass('Only tagged synthetic HTTP fixtures and test citizen history removed');
  }catch(error){await owner.rollback();failed=failed||error;logs.push('CLEANUP FAILED '+error.message);}
  await adminDb.rollback();await adminDb.close();await owner.close();fs.writeFileSync(evidence,logs.join('\n')+'\n');
 }
 if(failed)throw failed;
}
main().catch(error=>{console.error(error.code||error.message);process.exitCode=1;});
