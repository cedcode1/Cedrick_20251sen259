// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Live-only Oracle serialization test for one synthetic roster, post and shift.
// Run after authority provisioning, with no operator mutations in progress.
require("dotenv").config({path:require("node:path").join(__dirname,"../.env.authority")});
require("dotenv").config();
const assert=require("node:assert/strict");
const crypto=require("node:crypto");
const path=require("node:path");
const fs=require("node:fs");
const db=require("oracledb");
db.outFormat=db.OUT_FORMAT_OBJECT;
const evidence=process.env.ABANY_TEST_OUTPUT||path.resolve(__dirname,"../../../screenshots/phase5_concurrency_output.txt");
const log=[];
function pass(s){log.push("PASS: "+s);}
function outNumber(){return {dir:db.BIND_OUT,type:db.NUMBER};}
function outString(maxSize=30){return {dir:db.BIND_OUT,type:db.STRING,maxSize};}
async function count(c,sql,binds={}){return Number((await c.execute(sql,binds)).rows[0].N);}
async function call(c,sql,binds){const r=await c.execute(sql,binds);await c.commit();return r.outBinds;}
function callBinds(){return {created:outNumber(),updated:outNumber(),absent:outNumber(),replay:outString(1)};}
async function main(){
 const owner=await db.getConnection({user:process.env.ABANY_TEST_ADMIN_USER||"cedrick_admin",password:process.env.ABANY_TEST_ADMIN_PASSWORD,connectString:process.env.ABANY_DB_CONNECT});
 const adminA=await db.getConnection({user:"ABANY_AUTH_ADMIN",password:process.env.ABANY_AUTH_ADMIN_DB_PASSWORD,connectString:process.env.ABANY_AUTH_DB_CONNECT});
 const adminB=await db.getConnection({user:"ABANY_AUTH_ADMIN",password:process.env.ABANY_AUTH_ADMIN_DB_PASSWORD,connectString:process.env.ABANY_AUTH_DB_CONNECT});
 const sup=await db.getConnection({user:"ABANY_AUTH_SUP",password:process.env.ABANY_AUTH_SUP_DB_PASSWORD,connectString:process.env.ABANY_AUTH_DB_CONNECT});
 const suffix=crypto.randomBytes(5).toString("hex").toUpperCase();
 const source="P5_ROSTER_CONCURRENCY_"+suffix, docId="DOC_"+suffix;
 const postLabel="SYNTHETIC WORKFLOW CONCURRENCY "+suffix, village="village-11010102";
 let postId,shiftId,startAudit=0,started=false,failed,stage="PDB identity and preflight";
 const ctx="SELECT USER AS U,SYS_CONTEXT('USERENV','CON_NAME') AS P FROM dual";
 try{
  for(const [c,user] of [[owner,"CEDRICK_ADMIN"],[adminA,"ABANY_AUTH_ADMIN"],[adminB,"ABANY_AUTH_ADMIN"],[sup,"ABANY_AUTH_SUP"]]){
   const r=await c.execute(ctx);assert.equal(r.rows[0].U,user);assert.equal(r.rows[0].P,"MON_20251SEN259_CEDRICK_AB_DB");
  }
  assert.equal(await count(owner,"SELECT COUNT(*) N FROM personnel_source WHERE source_code=:s",{s:source}),0);
  startAudit=await count(owner,"SELECT NVL(MAX(audit_id),0) N FROM p5_workflow_audit");
  const t=(await owner.execute("SELECT TO_CHAR(SYSTIMESTAMP-NUMTODSINTERVAL(1,'MINUTE'),'YYYY-MM-DD\"T\"HH24:MI:SSTZH:TZM') AS E, TO_CHAR(SYSTIMESTAMP-NUMTODSINTERVAL(5,'MINUTE'),'YYYY-MM-DD\"T\"HH24:MI:SSTZH:TZM') AS S, TO_CHAR(SYSTIMESTAMP+NUMTODSINTERVAL(40,'MINUTE'),'YYYY-MM-DD\"T\"HH24:MI:SSTZH:TZM') AS F FROM dual")).rows[0];
  const configure="BEGIN cedrick_admin.pkg_p5_workflow.configure(:actor,:action,:a,:b,:result); END;";
  await call(adminA,configure,{actor:"P5_WORKFLOW_ADMIN",action:"SOURCE",a:source,b:null,result:outNumber()});
  const p=await call(adminA,configure,{actor:"P5_WORKFLOW_ADMIN",action:"POST",a:"Concurrency "+suffix,b:village,result:outNumber()});postId=p.result;
  await call(adminA,configure,{actor:"P5_WORKFLOW_ADMIN",action:"COVERAGE",a:String(postId),b:village,result:outNumber()});
  pass("Isolated synthetic source and post configured; authority sessions use the target PDB");

  stage="concurrent exact roster imports";
  const doc={source_code:source,document_id:docId,effective_at:t.E,officers:[
   {external_ref:"A_"+suffix,public_alias:"SYNTHETIC CONCURRENT A",village_id:village,status:"ACTIVE"},
   {external_ref:"B_"+suffix,public_alias:"SYNTHETIC CONCURRENT B",village_id:village,status:"ACTIVE"}
  ]};
  const payload=JSON.stringify(doc);
  const importSql="BEGIN cedrick_admin.pkg_p5_workflow.import_roster(:actor,:payload,'N','N',:created,:updated,:absent,:replay); END;";
  const runImport=c=>call(c,importSql,{actor:"P5_WORKFLOW_ADMIN",payload:{val:payload,type:db.CLOB},...callBinds()});
  const imported=await Promise.all([runImport(adminA),runImport(adminB)]);
  assert.equal(imported[0].created+imported[1].created,2);
  assert.equal(imported.filter(x=>x.replay==="Y").length,1);
  assert.equal(await count(owner,"SELECT COUNT(*) N FROM personnel_roster_document WHERE source_code=:s AND document_id=:d",{s:source,d:docId}),1);
  assert.equal(await count(owner,"SELECT COUNT(*) N FROM officer_reference WHERE source_code=:s",{s:source}),2);
  pass("Two concurrent imports serialized to one document, two officers and one exact replay");

  const shift=await call(sup,"BEGIN cedrick_admin.pkg_p5_workflow.create_shift(:actor,:start_at,:end_at,:result); END;",{actor:"P5_WORKFLOW_SUPERVISOR",start_at:t.S,end_at:t.F,result:outNumber()});shiftId=shift.result;
  stage="targeted concurrent reconciliation";
  await call(adminA,configure,{actor:"P5_WORKFLOW_ADMIN",action:"TARGET",a:String(shiftId),b:String(postId),result:outNumber()});
  const reconcile="BEGIN cedrick_admin.pkg_p5_workflow.reconcile(:actor,:shift,:created,:uncovered); END;";
  const runReconcile=(c,actor)=>call(c,reconcile,{actor,shift:shiftId,created:outNumber(),uncovered:outNumber()});
  const plans=await Promise.all([runReconcile(adminA,"P5_WORKFLOW_ADMIN"),runReconcile(adminB,"P5_WORKFLOW_ADMIN")]);
  assert.equal(plans[0].created+plans[1].created,1);
  assert.equal(plans[0].uncovered+plans[1].uncovered,0);
  const live=await count(owner,"SELECT COUNT(*) N FROM duty_assignment WHERE shift_id=:s AND post_id=:p AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE')",{s:shiftId,p:postId});
  assert.equal(live,1);
  assert.equal(await count(owner,"SELECT COUNT(*) N FROM vw_verified_duty_contacts WHERE post_id=:p",{p:postId}),0);
  pass("Two concurrent reconciliations created exactly one live proposal; it remains hidden before approval and arrival");
  await Promise.all([
   call(sup,"BEGIN cedrick_admin.pkg_p5_workflow.configure(:actor,'TARGET_REMOVE',:shift,:post,:result,:reason); END;",{
    actor:'P5_WORKFLOW_SUPERVISOR',shift:String(shiftId),post:String(postId),result:outNumber(),reason:'Synthetic concurrent draft correction'}),
   runReconcile(adminB,'P5_WORKFLOW_ADMIN')
  ]);
  assert.equal(await count(owner,'SELECT COUNT(*) N FROM p5_plan_target WHERE shift_id=:h AND post_id=:p',{h:shiftId,p:postId}),0);
  assert.equal(await count(owner,"SELECT COUNT(*) N FROM duty_assignment WHERE shift_id=:h AND post_id=:p AND assignment_status IN ('PROPOSED','APPROVED','ACTIVE')",{h:shiftId,p:postId}),0);
  pass('Concurrent draft removal and recovery preserve cancellation and never recreate the removed target');
  started=true;
 }catch(err){failed=err;log.push("FAILED during "+stage+": "+(err.code||"")+" "+err.message);}
 finally{
  for(const c of [adminA,adminB,sup]){try{await c.rollback();}catch{}}
  const cleanup=[];
  try{
   if(!started&&failed){
    const p=await owner.execute("SELECT post_id FROM patrol_post WHERE post_label=:l",{l:postLabel});if(p.rows.length)postId=p.rows[0].POST_ID;
    const s=await owner.execute("SELECT shift_id FROM duty_shift WHERE shift_id=:s",{s:shiftId||-1});if(s.rows.length)shiftId=s.rows[0].SHIFT_ID;
   }
   const common={s:source,p:postId||-1,h:shiftId||-1};
   const ass="(SELECT assignment_id FROM duty_assignment WHERE post_id=:p OR shift_id=:h OR officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=:s))";
   await owner.execute("DELETE FROM duty_attendance WHERE assignment_id IN "+ass,common);
   await owner.execute("DELETE FROM duty_change_log WHERE assignment_id IN "+ass,common);
   await owner.execute("DELETE FROM duty_assignment WHERE post_id=:p OR shift_id=:h OR officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=:s)",common);
   await owner.execute("DELETE FROM p5_plan_target WHERE post_id=:p OR shift_id=:h",{p:postId||-1,h:shiftId||-1});
   await owner.execute("DELETE FROM p5_workflow_audit WHERE audit_id>:aid AND actor_login IN ('P5_WORKFLOW_ADMIN','P5_WORKFLOW_SUPERVISOR')",{aid:startAudit});
   await owner.execute("DELETE FROM personnel_event WHERE source_code=:s",{s:source});
   await owner.execute("DELETE FROM personnel_roster_document WHERE source_code=:s",{s:source});
   await owner.execute("DELETE FROM p5_feed_event WHERE source_code=:s",{s:source});
   await owner.execute("DELETE FROM officer_reference WHERE source_code=:s",{s:source});
   await owner.execute("DELETE FROM post_coverage WHERE post_id=:p",{p:postId||-1});
   await owner.execute("DELETE FROM patrol_post WHERE post_id=:p",{p:postId||-1});
   await owner.execute("DELETE FROM duty_shift WHERE shift_id=:h",{h:shiftId||-1});
   await owner.execute("DELETE FROM personnel_source WHERE source_code=:s",{s:source});
   await owner.commit();
   const left=await count(owner,"SELECT (SELECT COUNT(*) FROM personnel_source WHERE source_code=:s)+(SELECT COUNT(*) FROM patrol_post WHERE post_label=:l) N FROM dual",{s:source,l:postLabel});
   assert.equal(left,0);cleanup.push("PASS: unique synthetic source, post, shift, roster, assignments and audit rows cleaned up");
  }catch(err){try{await owner.rollback();}catch{};failed=failed||err;cleanup.push("CLEANUP ERROR: "+(err.code||err.message));}
  await Promise.allSettled([owner.close(),adminA.close(),adminB.close(),sup.close()]);
  log.push(...cleanup);
 }
 fs.writeFileSync(evidence,log.join("\n")+"\n",{encoding:"utf8"});
 if(failed)throw failed;
}
main().then(()=>{for(const line of log)console.log(line);console.log("Concurrent workflow integration passed.");}).catch(err=>{console.error("Concurrent workflow integration failed:",err.code||err.message);process.exitCode=1;});
