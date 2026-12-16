// Local acceptance only. Credentials are supplied through the private environment.
require('dotenv').config({path:require('node:path').join(__dirname,'../.env.authority')});
const db=require('oracledb'),fs=require('node:fs'),assert=require('node:assert/strict');
const {renewNationalBundle,validateNationalBundle}=require('../tools/national-roster');
db.outFormat=db.OUT_FORMAT_OBJECT;
const raw=fs.readFileSync(require('node:path').join(__dirname,'../../../demo-data/national-cell-roster/ABANYERONDO_National_Officers.json'),'utf8');
const env=process.env;
async function main(){
 const owner=await db.getConnection({user:'CEDRICK_ADMIN',password:env.ABANY_TEST_ADMIN_PASSWORD,connectString:env.ABANY_AUTH_DB_CONNECT});
 const admin=await db.getConnection({user:'ABANY_AUTH_ADMIN',password:env.ABANY_AUTH_ADMIN_DB_PASSWORD,connectString:env.ABANY_AUTH_DB_CONNECT});
 const rows=async(sql,b={})=>(await owner.execute(sql,b)).rows;
 try{
  const mode=process.argv[2];
  if(['--hold','--restart-check','--restore'].includes(mode)){
   const id=(await rows("SELECT MIN(officer_id) ID FROM officer_reference WHERE source_code='P5_ROSTER_NAT26_001'"))[0].ID;
   if(mode==='--restart-check'){
    assert.equal(Number((await rows('SELECT COUNT(*) N FROM officer_reference WHERE officer_id=:id AND reported_unavailable_at IS NOT NULL',{id}))[0].N),1);
    assert.equal(Number((await rows("SELECT COUNT(*) N FROM duty_assignment WHERE officer_id=:id AND assignment_status IN ('APPROVED','ACTIVE','PROPOSED')",{id}))[0].N),0);
    const replacements=Number((await rows("SELECT COUNT(*) N FROM duty_assignment old JOIN duty_assignment replacement ON replacement.shift_id=old.shift_id AND replacement.post_id=old.post_id AND replacement.officer_id<>old.officer_id JOIN duty_shift s ON s.shift_id=old.shift_id WHERE old.officer_id=:id AND old.assignment_status='RELEASED' AND replacement.assignment_status='APPROVED' AND s.auto_day IS NOT NULL AND s.shift_end>SYSTIMESTAMP",{id}))[0].N);
    console.log('PASS persisted hold and no live assignment after restart; current/upcoming replacements',replacements);
   }else{
    if(mode==='--restore')assert.equal((await rows('SELECT reported_unavailable_reason reason FROM officer_reference WHERE officer_id=:id',{id}))[0].REASON,'Synthetic restart acceptance');
    await owner.execute('BEGIN pkg_abany_operator.report_availability(:id,:flag,:reason); END;',{id,flag:mode==='--hold'?'Y':'N',reason:'Synthetic restart acceptance'});await owner.commit();console.log('PASS',mode);
   }
   return;
  }
  const pack=validateNationalBundle(raw);assert.throws(()=>validateNationalBundle(raw+' '));console.log('PASS original validation and tamper rejection');
  const id=(await rows("SELECT officer_id FROM officer_reference WHERE source_code='P5_ROSTER_NAT26_001' FETCH FIRST 1 ROW ONLY"))[0].OFFICER_ID;
  const hold=async flag=>{await owner.execute('BEGIN pkg_abany_operator.report_availability(:id,:flag,:reason); END;',{id,flag,reason:'Synthetic final acceptance report'});await owner.commit();};
  await hold('Y');
  try{
   if(!process.argv.includes('--fallback')){
   const preview=await renewNationalBundle(admin,'P5_WORKFLOW_ADMIN',db,raw,true);assert.equal(preview.updated,25958);console.log('PASS national renewal preview',preview.updated);
   const saved=await renewNationalBundle(admin,'P5_WORKFLOW_ADMIN',db,raw,false);assert.equal(saved.updated,25958);console.log('PASS national renewal saved',saved.updated);
   assert.equal(Number((await rows('SELECT COUNT(*) N FROM officer_reference WHERE officer_id=:id AND reported_unavailable_at IS NOT NULL',{id}))[0].N),1);console.log('PASS hold preserved');
   const doc={...pack.documents[0],document_id:'FINAL_NEGATIVE',effective_at:new Date().toISOString()};doc.officers=doc.officers.map(x=>({...x}));doc.officers[0].status='SUSPENDED';
   let denied=false;try{await owner.execute('BEGIN pkg_abany_operator.verify_practice_renewal(:p); END;',{p:{val:JSON.stringify(doc),type:db.CLOB}});}catch(e){denied=true;}assert(denied);console.log('PASS changed official status rejected');
   }
   // Hold every synthetic candidate in one cell inside a rollback-only transaction.
   const cell=(await rows('SELECT v.cell_id FROM officer_reference o JOIN village v ON v.village_id=o.current_village_id WHERE o.officer_id=:id',{id}))[0].CELL_ID;
   const candidates=await rows("SELECT o.officer_id FROM officer_reference o JOIN village v ON v.village_id=o.current_village_id JOIN personnel_source s ON s.source_code=o.source_code WHERE v.cell_id=:cell AND o.reported_unavailable_at IS NULL AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' AND UPPER(s.source_label) LIKE 'SYNTHETIC%'",{cell});
   for(const x of candidates)await owner.execute('BEGIN pkg_abany_operator.report_availability(:id,\'Y\',\'Rollback-only no-candidate test\'); END;',{id:x.OFFICER_ID});
   const n=Number((await rows('SELECT COUNT(*) N FROM vw_verified_duty_contacts v JOIN patrol_post p ON p.post_id=v.post_id WHERE v.cell_id=:cell AND p.auto_cell_id=:cell',{cell}))[0].N);console.log('automatic visible after holds',n);assert.equal(n,0);console.log('PASS no eligible automatic contact in held cell (rollback-only)');
   await owner.rollback();
  }finally{await owner.rollback();await hold('N');console.log('PASS test hold restored');}
 }finally{await owner.close();await admin.close();}
}
main().catch(e=>{console.error(e.code||e.message);process.exitCode=1});
