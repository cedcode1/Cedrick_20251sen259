// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Explicitly authorized local academic run only. Restores its own committed hold.
require("dotenv").config({path:require("node:path").join(__dirname,"../.env.authority"),quiet:true});
const db=require("oracledb"),assert=require("node:assert/strict"),crypto=require("node:crypto");
const {profileFor}=require("../tools/fictional-profiles");
db.outFormat=db.OUT_FORMAT_OBJECT;
const connectString="//localhost:1521/MON_20251SEN259_CEDRICK_AB_DB";
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
async function main(){
 if(!process.argv.includes("--confirm-synthetic-test")||!process.env.ABANY_TEST_ADMIN_PASSWORD||
    !require("../tools/operator-vault").current().password)throw Error("Private local credentials and explicit test approval required");
 const conn=await db.getConnection({user:"CEDRICK_ADMIN",password:process.env.ABANY_TEST_ADMIN_PASSWORD,connectString});
 const rows=async(sql,b={})=>(await conn.execute(sql,b)).rows;
 const reason="Synthetic academic personal emergency "+crypto.randomUUID();let held=false,chosen;
 async function report(id,flag){await conn.execute("BEGIN pkg_abany_operator.report_availability(:id,:flag,:reason); END;",{id,flag,reason});}
 async function citizen(village,name){
  const home=await fetch("http://127.0.0.1:3000/");const html=await home.text();
  const token=html.match(/name="csrf" value="([^"]+)"/);assert(token);
  const cookie=home.headers.getSetCookie().map(x=>x.split(";")[0]).join("; ");
  const res=await fetch("http://127.0.0.1:3000/search",{method:"POST",headers:{cookie,"content-type":"application/x-www-form-urlencoded"},
   body:new URLSearchParams({csrf:token[1],search_level:"village",search_key:village,action:"search"})});
  const body=await res.text();assert.equal(res.status,200);
  assert(body.includes("112"));
  if(name){assert(body.includes(name));assert(body.includes("0788 311 155"));assert(!body.includes("7XX XXX XXX"));}
  return body;
 }
 try{
  const identity=(await rows("SELECT USER U,SYS_CONTEXT('USERENV','CON_NAME') P FROM dual"))[0];
  assert.equal(identity.U,"CEDRICK_ADMIN");assert.equal(identity.P,"MON_20251SEN259_CEDRICK_AB_DB");
  const candidates=await rows("SELECT a.officer_id O,a.shift_id S,a.post_id P,p.auto_cell_id C,o.external_officer_ref R,o.current_village_id V FROM duty_assignment a JOIN duty_shift s ON s.shift_id=a.shift_id JOIN patrol_post p ON p.post_id=a.post_id JOIN officer_reference o ON o.officer_id=a.officer_id WHERE s.auto_day IS NOT NULL AND s.shift_status='APPROVED' AND s.shift_start<=SYSTIMESTAMP AND s.shift_end>SYSTIMESTAMP AND a.assignment_status='APPROVED' AND o.source_code LIKE 'P5_ROSTER_NAT26_%' FETCH FIRST 30 ROWS ONLY");
  for(const x of candidates){
   const alt=await rows("SELECT o.officer_id FROM officer_reference o JOIN village v ON v.village_id=o.current_village_id WHERE v.cell_id=:c AND o.officer_id<>:o AND fn_p5_officer_eligible(o.officer_id)=1 AND NOT EXISTS(SELECT 1 FROM duty_assignment a JOIN duty_shift s ON s.shift_id=a.shift_id JOIN duty_shift t ON t.shift_id=:s WHERE a.officer_id=o.officer_id AND a.assignment_status IN ('APPROVED','ACTIVE','PROPOSED') AND s.shift_status<>'CANCELLED' AND s.shift_start<=t.shift_end AND s.shift_end>=t.shift_start) FETCH FIRST 1 ROW ONLY",{c:x.C,o:x.O,s:x.S});
   if(alt.length&&profileFor(x.R)){chosen=x;break;}
  }
  assert(chosen,"No suitable current synthetic test slot");
  const initial=profileFor(chosen.R).name;
  await citizen(chosen.V,initial);
  const login=await fetch("http://127.0.0.1:3001/");const loginHtml=await login.text();
  const token=loginHtml.match(/name="csrf" value="([^"]+)"/);assert(token);
  const cookie=login.headers.getSetCookie().map(x=>x.split(";")[0]).join("; ");
  const auth=await fetch("http://127.0.0.1:3001/login",{method:"POST",redirect:"manual",headers:{cookie,"content-type":"application/x-www-form-urlencoded"},
   body:new URLSearchParams({csrf:token[1],password:require("../tools/operator-vault").current().password})});
  assert.equal(auth.status,303);
  const session=auth.headers.getSetCookie().map(x=>x.split(";")[0]).join("; ");
  const staff=await fetch("http://127.0.0.1:3001/staff?"+new URLSearchParams({cell:chosen.C,q:initial}),{headers:{cookie:session}});
  assert.equal(staff.status,200);const found=await staff.json();
  const card=found.rows.find(x=>x.id===chosen.O&&x.name===initial&&x.reference===chosen.R);
  assert(card);
  const workspace=await fetch("http://127.0.0.1:3001/",{headers:{cookie:session}});
  const page=await workspace.text(),formToken=page.match(/name="csrf" value="([^"]+)"/);assert(formToken);
  async function operatorReport(flag){
   const r=await fetch("http://127.0.0.1:3001/availability",{method:"POST",headers:{cookie:session,"content-type":"application/x-www-form-urlencoded"},
    body:new URLSearchParams({csrf:formToken[1],officer:String(card.id),unavailable:flag,reason,confirmed:"Y"})});
   assert.equal(r.status,200);
  }
  console.log("PASS normal scheduled citizen result and operator name search");
  held=true;await operatorReport("Y");
  const hidden=(await rows("SELECT COUNT(*) N FROM vw_verified_duty_contacts WHERE assignment_id IN (SELECT assignment_id FROM duty_assignment WHERE officer_id=:o)",{o:chosen.O}))[0].N;
  assert.equal(hidden,0);
  let replacement;
  for(let i=0;i<180;i++){
   const r=await rows("SELECT o.external_officer_ref R FROM duty_assignment a JOIN officer_reference o ON o.officer_id=a.officer_id WHERE a.shift_id=:s AND a.post_id=:p AND a.officer_id<>:o AND a.assignment_status='APPROVED'",{s:chosen.S,p:chosen.P,o:chosen.O});
   if(r.length===1){replacement=profileFor(r[0].R);break;}await sleep(1000);
  }
  assert(replacement&&replacement.name!==initial,"Replacement not observed");
  await citizen(chosen.V,replacement.name);
  console.log("PASS reported unavailability and automatically displayed replacement");
  const own=(await rows("SELECT reported_unavailable_reason R FROM officer_reference WHERE officer_id=:o",{o:chosen.O}))[0].R;
  assert.equal(own,reason);await operatorReport("N");held=false;
  assert.equal((await rows("SELECT COUNT(*) N FROM officer_reference WHERE officer_id=:o AND reported_unavailable_at IS NULL",{o:chosen.O}))[0].N,1);
  console.log("PASS restoration of the controlled hold");
  try{
   const eligible=await rows("SELECT o.officer_id O FROM officer_reference o JOIN village v ON v.village_id=o.current_village_id WHERE v.cell_id=:c AND fn_p5_officer_eligible(o.officer_id)=1",{c:chosen.C});
   assert(eligible.length>0&&eligible.length<100);
   for(const x of eligible)await report(x.O,"Y");
   const result=await conn.execute("BEGIN pkg_abany_public.search_demo_duty(:level,:place,:client,:contacts,:total,:fallback,:checked); END;",{
    level:"CELL",place:chosen.C,client:crypto.randomUUID(),contacts:{dir:db.BIND_OUT,type:db.CURSOR},
    total:{dir:db.BIND_OUT,type:db.NUMBER},fallback:{dir:db.BIND_OUT,type:db.STRING,maxSize:1},checked:{dir:db.BIND_OUT,type:db.STRING,maxSize:40}});
   try{assert.equal(result.outBinds.total,0);assert.equal(result.outBinds.fallback,"Y");}finally{await result.outBinds.contacts.close();}
   console.log("PASS no-eligible-officer fallback in rollback-only transaction");
  }finally{await conn.rollback();}
  const transition=await rows("SELECT a.officer_id A,b.officer_id B FROM duty_shift d JOIN duty_shift n ON n.shift_start=d.shift_end AND n.auto_slot=2 JOIN duty_assignment a ON a.shift_id=d.shift_id AND a.assignment_status='APPROVED' JOIN duty_assignment b ON b.shift_id=n.shift_id AND b.post_id=a.post_id AND b.assignment_status='APPROVED' WHERE d.auto_slot=1 AND d.shift_end>SYSTIMESTAMP FETCH FIRST 1 ROW ONLY");
  assert(transition.length===1&&transition[0].A!==transition[0].B);
  console.log("PASS upcoming day-to-night transition with distinct officers");
 }finally{
  if(held){
   const own=(await rows("SELECT reported_unavailable_reason R FROM officer_reference WHERE officer_id=:o",{o:chosen.O}))[0].R;
   if(own===reason){await report(chosen.O,"N");await conn.commit();}else if(own)throw Error("Test hold ownership changed; operator review required");
  }
  await conn.rollback();await conn.close();
 }
}
main().catch(e=>{console.error("Controlled profile check failed",e.errorNum||e.code||e.message);process.exitCode=1;});