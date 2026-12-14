"use strict";
// Student: IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I
// Project: ABANYERONDO. Opt-in live HTTP/Oracle integration, never run by CI.
// Requires a running local citizen server plus private ABANY_TEST_ADMIN_PASSWORD.
// Commits only uniquely tagged synthetic operational fixtures for cross-session
// visibility, then deletes only those new fixtures in finally. Geography is read-only.
require("dotenv").config();
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const readline = require("node:readline/promises");
const db = require("oracledb");
db.outFormat = db.OUT_FORMAT_OBJECT;
const base = process.env.ABANY_TEST_BASE_URL || "http://127.0.0.1:3000";
if (!/^http:\/\/(127\.0\.0\.1|localhost):\d+$/.test(base)) throw Error("Use a local test server only");
if (!process.env.ABANY_TEST_ADMIN_PASSWORD) throw Error("Set private ABANY_TEST_ADMIN_PASSWORD");
const rosterMode = process.env.ABANY_TEST_ROSTER === "1";
const manualDemo = process.env.ABANY_DEMO_MANUAL === "1";
if (rosterMode && manualDemo) throw Error("Roster HTTP mode is automated; use the local authority console for owner screenshots.");
const input = manualDemo ? readline.createInterface({ input: process.stdin, output: process.stdout }) : null;
const demoAbort = new AbortController();
if (manualDemo) process.on("SIGINT", () => demoAbort.abort());
const output = process.env.ABANY_TEST_OUTPUT || path.resolve(__dirname, rosterMode ? '../../../screenshots/phase5_roster_http_output.txt' : manualDemo
 ? "../../../screenshots/phase4_manual_demo_output.txt"
 : process.env.ABANY_TEST_EVIDENCE === "phase5"
  ? "../../../screenshots/phase5_citizen_http_integration_output.txt"
  : "../../../screenshots/phase4_web_integration_output.txt");
const demoState = path.resolve(__dirname, "../.manual-demo-state.json");
fs.writeFileSync(output, "Live HTTP and Oracle integration, " + new Date().toISOString() + "\n");
function log(s) { console.log(s); fs.appendFileSync(output, s + "\n"); }
async function pauseForOwner(stage, village) {
 if (!manualDemo) return;
 log(`MANUAL DEMO ${stage}: select village ${village} in the separate local browser at ${base}.`);
 await input.question("Capture the actual browser result, then press Enter to continue; Ctrl+C requests cleanup. ", {signal:demoAbort.signal});
}
const jar = new Map();
let csrf, client, conn, created = false, sup, post, shift, officerA, officerB, assignmentA, assignmentB;
const tag = (rosterMode ? "P5_ROSTER_HTTP_" : "P4WEB_") + Date.now();
const channel = "DEMO-NOT-A-REAL-NUMBER";
function persistDemoState(villageId) {
 if (!manualDemo) return;
 fs.writeFileSync(demoState, JSON.stringify({tag,clientKey:client,villageId,post,shift,sup}) + "\n", {mode:0o600});
}
async function request(url, fields) {
 const response = await fetch(base + url, {
  method: fields ? "POST" : "GET", redirect: "manual",
  headers: { Cookie: [...jar].map(([k,v]) => k + "=" + v).join("; "),
   ...(fields ? { "Content-Type": "application/x-www-form-urlencoded" } : {}) },
  ...(fields ? { body: new URLSearchParams(fields) } : {})
 });
 for (const cookie of response.headers.getSetCookie()) {
  const pair = cookie.split(";",1)[0], pos = pair.indexOf("=");
  jar.set(pair.slice(0,pos),pair.slice(pos+1));
 }
 const html = await response.text();
 const token = html.match(/name="csrf" value="([^"]+)"/);
 if (token) csrf = token[1];
 if (jar.has("abany_citizen")) client = JSON.parse(Buffer.from(decodeURIComponent(jar.get("abany_citizen")),"base64")).clientKey;
 assert(!/ORA-\d+|NJS-\d+|DPI-\d+/.test(html), "Database error leaked to visitor");
 return { response, html };
}
async function row(sql, binds={}) { return (await conn.execute(sql,binds)).rows[0]; }
async function insert(sql, binds, column) {
 const r = await conn.execute(sql + " RETURNING " + column + " INTO :newId", {
  ...binds, newId: { dir:db.BIND_OUT,type:db.NUMBER }
 }); return r.outBinds.newId[0];
}
async function search(level, key, visible, message, extra={}) {
 const {response,html} = await request("/search", {csrf,action:"search",search_level:level,search_key:key,...extra});
 assert.equal(response.status,200,message);
 assert.equal(html.includes(channel),visible,message);
 assert.equal(html.includes("No verified local duty contact"),!visible,message);
 assert.equal(response.headers.get("cache-control"),"no-store");
 if (!visible) assert(html.includes('href="tel:112"'));
 log("PASS: " + message);
}
async function importRoster(version,effective,village,statusB) {
 const document=JSON.stringify({source_code:tag,document_id:version,effective_at:effective,officers:[
 {external_ref:"WEB-A",public_alias:"SYNTHETIC A",village_id:village,status:"ACTIVE"},
 {external_ref:"WEB-B",public_alias:"SYNTHETIC B",village_id:"village-11010103",status:statusB}]});
 const out={dir:db.BIND_OUT,type:db.NUMBER};
 return conn.execute("BEGIN pkg_p5_roster.replace_document(:doc,'N',:c,:u,:m,:r); END;",{doc:{val:document,type:db.CLOB},c:out,u:out,m:out,r:{dir:db.BIND_OUT,type:db.STRING,maxSize:1}});
}
async function counts() {
 return row("SELECT (SELECT COUNT(*) FROM province) provinces,(SELECT COUNT(*) FROM district) districts," +
  "(SELECT COUNT(*) FROM sector) sectors,(SELECT COUNT(*) FROM cell) cells,(SELECT COUNT(*) FROM village) villages FROM dual");
}
async function cleanup() {
 if (!conn || !created) return;
 if (client) {
  await conn.execute("DELETE FROM contact_lookup_audit WHERE client_key=:c",{c:client});
  await conn.execute("DELETE FROM citizen_location_pref WHERE client_key=:c",{c:client});
 }
 const owned = "SELECT assignment_id FROM duty_assignment WHERE officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=:tag)";
 await conn.execute("DELETE FROM duty_attendance WHERE assignment_id IN ("+owned+")",{tag});
 await conn.execute("DELETE FROM duty_change_log WHERE assignment_id IN ("+owned+")",{tag});
 await conn.execute("DELETE FROM duty_assignment WHERE officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=:tag)",{tag});
 if (post) {
  await conn.execute("DELETE FROM public_duty_contact WHERE post_id=:p",{p:post});
  await conn.execute("DELETE FROM post_coverage WHERE post_id=:p",{p:post});
  await conn.execute("DELETE FROM patrol_post WHERE post_id=:p",{p:post});
 }
 if (shift) await conn.execute("DELETE FROM duty_shift WHERE shift_id=:s",{s:shift});
 await conn.execute("DELETE FROM personnel_event WHERE source_code=:tag",{tag});
 await conn.execute("DELETE FROM officer_reference WHERE source_code=:tag",{tag});
 if (rosterMode) await conn.execute("DELETE FROM personnel_roster_document WHERE source_code=:tag",{tag});
 await conn.execute("DELETE FROM personnel_source WHERE source_code=:tag",{tag});
 if (sup) await conn.execute("DELETE FROM authority_user WHERE user_id=:s",{s:sup});
 await conn.commit();
 log("PASS: only newly created synthetic web fixtures and this test client's rows cleaned up");
}
(async () => {
 let baseline, failure;
 try {
  conn = await db.getConnection({user:process.env.ABANY_TEST_ADMIN_USER || "cedrick_admin",
   password:process.env.ABANY_TEST_ADMIN_PASSWORD,connectString:process.env.ABANY_DB_CONNECT});
  const identity=await row("SELECT USER connected_user,SYS_CONTEXT('USERENV','CON_NAME') pdb_name,SYSTIMESTAMP captured_at FROM dual");
  assert.equal(identity.PDB_NAME,"MON_20251SEN259_CEDRICK_AB_DB");
  log("Actual Oracle identity: "+JSON.stringify(identity));
  baseline=await counts(); assert.equal(baseline.VILLAGES,14816);
  assert.equal((await row("SELECT COUNT(*) n FROM vw_verified_duty_contacts")).N,0,"Use an isolated demo database without existing live duty contacts");
  const place=await row("SELECT * FROM vw_village_location WHERE village_id='village-11010102'");
  const home=await request("/"); assert.equal(home.response.status,200); assert(csrf);
  assert(home.html.includes("Choose a province")); assert(!home.html.includes('type="password"'));
  log("PASS: anonymous homepage loads real Oracle provinces without registration");
  for(const [level,parent,id] of [["district",place.PROVINCE_ID,place.DISTRICT_ID],["sector",place.DISTRICT_ID,place.SECTOR_ID],["cell",place.SECTOR_ID,place.CELL_ID],["village",place.CELL_ID,place.VILLAGE_ID]]) {
   const r=await request("/location-options?"+new URLSearchParams({level,parent}));
   assert.equal(r.response.status,200); assert(JSON.parse(r.html).some(x=>x.ID===id));
   log("PASS: real "+level+" options contain the expected source location");
  }
  assert.equal((await request("/location-options?level=constructor&parent=x")).response.status,400);
  assert.equal((await request("/save-home",{csrf:"invalid",search_level:"VILLAGE",search_key:place.VILLAGE_ID})).response.status,403);
  log("PASS: invalid level and invalid form token rejected without Oracle details");
  await conn.execute("INSERT INTO personnel_source(source_code,source_label,last_success_at) VALUES(:tag,'SYNTHETIC HTTP TEST',SYSTIMESTAMP)",{tag}); created=true;
  if (manualDemo) {
   persistDemoState(place.VILLAGE_ID);
   log(`MANUAL DEMO TAG: ${tag}; emergency cleanup uses node test/cleanup-demo.js`);
  }
  sup=await insert("INSERT INTO authority_user(login_name,user_role) VALUES(:name,'SUPERVISOR')",{name:tag},"user_id");
  persistDemoState(place.VILLAGE_ID);
  if (rosterMode) {
   const initialTime = new Date(Date.now()-120000).toISOString().slice(0,19)+"+00:00";
   await importRoster("v1",initialTime,place.VILLAGE_ID,"ACTIVE");
   officerA=(await row("SELECT officer_id FROM officer_reference WHERE source_code=:tag AND external_officer_ref='WEB-A'",{tag})).OFFICER_ID;
   officerB=(await row("SELECT officer_id FROM officer_reference WHERE source_code=:tag AND external_officer_ref='WEB-B'",{tag})).OFFICER_ID;
   await conn.commit();
   await search("VILLAGE",place.VILLAGE_ID,false,"imported document alone does not publish a duty contact");
  } else {
  officerA=await insert("INSERT INTO officer_reference(source_code,external_officer_ref,public_alias,current_village_id,last_event_at,last_synced_at) VALUES(:tag,'WEB-A','SYNTHETIC A',:v,SYSTIMESTAMP-NUMTODSINTERVAL(2,'DAY'),SYSTIMESTAMP)",{tag,v:place.VILLAGE_ID},"officer_id");
  officerB=await insert("INSERT INTO officer_reference(source_code,external_officer_ref,public_alias,current_village_id,last_event_at,last_synced_at) VALUES(:tag,'WEB-B','SYNTHETIC B',:v,SYSTIMESTAMP-NUMTODSINTERVAL(2,'DAY'),SYSTIMESTAMP)",{tag,v:"village-11010103"},"officer_id");
  }
  post=await insert("INSERT INTO patrol_post(post_label,home_village_id) VALUES(:label,:v)",{label:`SYNTHETIC DEMO ${tag} - NOT AN EMERGENCY SERVICE`,v:place.VILLAGE_ID},"post_id");
  persistDemoState(place.VILLAGE_ID);
  await conn.execute("INSERT INTO post_coverage(post_id,village_id) VALUES(:p,:v)",{p:post,v:place.VILLAGE_ID});
  await conn.execute("INSERT INTO post_coverage(post_id,village_id) VALUES(:p,'village-11010103')",{p:post});
  shift=await insert("INSERT INTO duty_shift(shift_start,shift_end) VALUES(SYSTIMESTAMP-NUMTODSINTERVAL(5,'MINUTE'),SYSTIMESTAMP+NUMTODSINTERVAL(60,'MINUTE'))",{},"shift_id");
  persistDemoState(place.VILLAGE_ID);
  await conn.execute("INSERT INTO public_duty_contact(post_id,display_label,contact_value,channel_type) VALUES(:p,'SYNTHETIC TEST ONLY',:c,'SERVICE_PHONE')",{p:post,c:channel});
  const gen=await conn.execute("BEGIN pkg_abanyerondo.generate_duty_plan(:s,:made,:missing); END;",{s:shift,made:{dir:db.BIND_OUT,type:db.NUMBER},missing:{dir:db.BIND_OUT,type:db.NUMBER}});
  assert.equal(gen.outBinds.made,1); assignmentA=(await row("SELECT assignment_id FROM duty_assignment WHERE shift_id=:s",{s:shift})).ASSIGNMENT_ID;
  await conn.commit();
  await search("VILLAGE",place.VILLAGE_ID,false,"generated proposal stays hidden in the real website");
  await pauseForOwner("1 - proposed, contact hidden", place.VILLAGE_NAME);
  await conn.execute("BEGIN pkg_abanyerondo.supervisor_approve(:a,:s); END;",{a:assignmentA,s:sup}); await conn.commit();
  await search("VILLAGE",place.VILLAGE_ID,false,"supervisor-approved duty without attendance stays hidden");
  await pauseForOwner("2 - approved, no attendance, contact hidden", place.VILLAGE_NAME);
  await conn.execute("BEGIN pkg_abanyerondo.confirm_arrival(:a,:s,'Y'); END;",{a:assignmentA,s:sup}); await conn.commit();
  await search("VILLAGE",place.VILLAGE_ID,false,"attendance without publication approval stays hidden");
  await pauseForOwner("3 - attended, contact unapproved and hidden", place.VILLAGE_NAME);
  await conn.execute("UPDATE public_duty_contact SET approved_flag='Y',approved_by=:s,approved_at=SYSTIMESTAMP WHERE post_id=:p",{s:sup,p:post}); await conn.commit();
  for(const [level,id] of [["DISTRICT",place.DISTRICT_ID],["SECTOR",place.SECTOR_ID],["CELL",place.CELL_ID],["VILLAGE",place.VILLAGE_ID]]) await search(level,id,true,"verified approved synthetic contact appears for "+level);
  if(rosterMode) {
   const page=await request("/search",{csrf,search_level:"VILLAGE",search_key:place.VILLAGE_ID});
   assert(page.html.includes("SYNTHETIC A")); assert(!page.html.includes("SYNTHETIC B"));
   log("PASS: approved current roster alias only");
  }
  await pauseForOwner("4 - fully verified synthetic contact visible", place.VILLAGE_NAME);
  const saved=await request("/save-home",{csrf,search_level:"VILLAGE",search_key:place.VILLAGE_ID}); assert.equal(saved.response.status,303);
  await request("/?saved=1");
  await search("VILLAGE","village-11010103",true,"alternate village search works");
  assert.equal((await row("SELECT saved_village_id FROM citizen_location_pref WHERE client_key=:c",{c:client})).SAVED_VILLAGE_ID,place.VILLAGE_ID);
  await search("VILLAGE","not-a-location",true,"saved-home button resolves the stored home instead of submitted key",{action:"home"});
  log("PASS: explicit saved home survives alternate-area and saved-home searches");
  await conn.execute("UPDATE public_duty_contact SET valid_until=SYSTIMESTAMP-NUMTODSINTERVAL(1,'MINUTE') WHERE post_id=:p",{p:post}); await conn.commit();
  await search("VILLAGE",place.VILLAGE_ID,false,"expired duty contact is hidden with honest 112 fallback");
  await pauseForOwner("5 - approved contact expired and hidden", place.VILLAGE_NAME);
  await conn.execute("UPDATE public_duty_contact SET valid_until=NULL WHERE post_id=:p",{p:post});
  await conn.execute("UPDATE personnel_source SET last_success_at=SYSTIMESTAMP-NUMTODSINTERVAL(1500,'MINUTE') WHERE source_code=:tag",{tag}); await conn.commit();
  await search("VILLAGE",place.VILLAGE_ID,false,"stale upstream feed hides the contact in the real website");
  await conn.execute("UPDATE personnel_source SET last_success_at=SYSTIMESTAMP WHERE source_code=:tag",{tag});
  const repl=await conn.execute("BEGIN pkg_abanyerondo.manual_replacement(:old,:officer,:sup,'Synthetic HTTP replacement test',:replacement); END;",{old:assignmentA,officer:officerB,sup,replacement:{dir:db.BIND_OUT,type:db.NUMBER}}); assignmentB=repl.outBinds.replacement; await conn.commit();
  await search("VILLAGE",place.VILLAGE_ID,false,"emergency replacement stays hidden until new attendance");
  await conn.execute("BEGIN pkg_abanyerondo.confirm_arrival(:a,:s,'Y'); END;",{a:assignmentB,s:sup}); await conn.commit();
  await search("VILLAGE",place.VILLAGE_ID,true,"replacement becomes visible only after attendance confirmation");
  if(rosterMode){
   const page=await request("/search",{csrf,search_level:"VILLAGE",search_key:place.VILLAGE_ID});
   assert(page.html.includes("SYNTHETIC B")); assert(!page.html.includes("SYNTHETIC A"));
   await importRoster("v2",new Date(Date.now()-1000).toISOString().slice(0,19)+"+00:00",place.VILLAGE_ID,"SUSPENDED");
   await conn.commit();
   log("PASS: newer full roster document committed; older officer alias not returned");
  }else{
  await conn.execute("BEGIN pkg_abanyerondo.apply_personnel_event(:tag,'WEB-SUSPENSION',:officer,'SUSPENDED',SYSTIMESTAMP-NUMTODSINTERVAL(1,'MINUTE'),SYSTIMESTAMP); END;",{tag,officer:officerB}); await conn.commit();
  }
  await search("VILLAGE",place.VILLAGE_ID,false,"official suspension immediately hides the contact");
  assert((await row("SELECT COUNT(*) n FROM contact_lookup_audit WHERE client_key=:c",{c:client})).N>=12);
  log("PASS: actual HTTP searches create Oracle audit rows");
  const invalid=await request("/search",{csrf,search_level:"VILLAGE",search_key:"invalid-source-id"}); assert.equal(invalid.response.status,400);
  log("PASS: invalid source location returns a sanitized 400 response");
 } catch(err) { failure=err; log("FAIL: "+(err.code || err.message)); }
 finally {
  try { await cleanup(); if(manualDemo && created) fs.rmSync(demoState,{force:true}); if(conn&&baseline) {assert.deepEqual(await counts(),baseline); log("PASS: all original geographic row counts unchanged");} }
  catch(err) { failure=failure||err; log("FAIL CLEANUP: "+(err.code||err.message)); }
  if(conn) await conn.close();
  if(input) input.close();
 }
 if(failure) process.exitCode=1; else log("ALL LIVE HTTP / ORACLE INTEGRATION TESTS PASSED");
})().catch(err=>{log("FAIL: "+(err.code||err.message));process.exitCode=1;});
