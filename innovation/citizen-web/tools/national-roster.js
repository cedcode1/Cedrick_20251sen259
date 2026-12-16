// IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO
"use strict";
const crypto=require('node:crypto');
const FORMAT='ABANYERONDO_SYNTHETIC_ROSTER_BUNDLE_V1';
const SHA256='104fa2812fd74eac5a3eb1d5874f3d5e493bcd4ec44592cb4ab43221445f6120';
const TOTAL=25958, SHARDS=53;
// This pinned, one-time local academic fixture is NOT an unsigned external feed.
// General ROSTER and EVENT files must still pass original source-specific HMAC verification.
function validateNationalBundle(raw){
 if(typeof raw!=='string'||Buffer.byteLength(raw,'utf8')!==3432760||
    crypto.createHash('sha256').update(raw,'utf8').digest('hex')!==SHA256)
  throw Error('National practice file is not the original approved JSON.');
 const pack=JSON.parse(raw);
 if(pack.format!==FORMAT||pack.total_officers!==TOTAL||pack.cell_count!==2142||
    pack.village_count!==14816||!Array.isArray(pack.documents)||pack.documents.length!==SHARDS)
  throw Error('National practice file counts do not match.');
 const refs=new Set(), villages=new Set();
 for(const [i,d] of pack.documents.entries()){
  const n=String(i+1).padStart(3,'0');
  if(d.source_code!=='P5_ROSTER_NAT26_'+n||d.document_id!=='NAT26_'+n+'_PREPARE_LOCALLY'||
     d.effective_at!==null||!Array.isArray(d.officers)||!d.officers.length||d.officers.length>500)
   throw Error('National practice file has an invalid snapshot.');
  for(const o of d.officers){
   if(!/^NAT26-\d{8}-\d{2}$/.test(o.external_ref)||o.public_alias!=='SYNTHETIC '+o.external_ref||
      !/^village-\d{8}$/.test(o.village_id)||o.status!=='ACTIVE'||refs.has(o.external_ref))
    throw Error('National practice file has an invalid or duplicate officer.');
   refs.add(o.external_ref);villages.add(o.village_id);
  }
 }
 if(refs.size!==TOTAL||villages.size!==14816)throw Error('National practice file coverage does not match.');
 return pack;
}
// Single Oracle transaction: no existing source may be reused or refreshed.
// On a late failure even the first newly registered source and its officers roll back.
async function importNationalBundle(conn,actor,db,raw,preview){
 const pack=validateNationalBundle(raw);
 const outNum=()=>({dir:db.BIND_OUT,type:db.NUMBER});
 const workflow='cedrick_admin.pkg_p5_workflow';
 try{
  const result=await conn.execute("SELECT TO_CHAR(SYS_EXTRACT_UTC(SYSTIMESTAMP)-NUMTODSINTERVAL(1,'SECOND'),'YYYY-MM-DD\"T\"HH24:MI:SS')||'+00:00' AS T FROM dual");
  const effective=result.rows[0].T;
  let created=0;
  for(const d of pack.documents){
   try{
    await conn.execute("BEGIN "+workflow+".configure(:actor,'SOURCE',:source,NULL,:result); END;",
     {actor,source:d.source_code,result:outNum()});
   }catch(err){
    if(err.errorNum===1)throw Error('National practice data already exists or a source code is in use. No records changed.');
    throw err;
   }
   const document=JSON.stringify({...d,document_id:d.document_id.replace('_PREPARE_LOCALLY','_INITIAL'),effective_at:effective});
   const r=await conn.execute("BEGIN "+workflow+".import_roster(:actor,:payload,'N','N',:created,:updated,:absent,:replay); END;",
    {actor,payload:{val:document,type:db.CLOB},created:outNum(),updated:outNum(),absent:outNum(),
     replay:{dir:db.BIND_OUT,type:db.STRING,maxSize:1}});
   const b=r.outBinds;
   if(b.created!==d.officers.length||b.updated!==0||b.absent!==0||b.replay!=='N')
    throw Error('National practice file import did not match expected new records. No records changed.');
   created+=b.created;
  }
  if(created!==TOTAL)throw Error('National practice file total did not match. No records changed.');
  if(preview)await conn.rollback();else await conn.commit();
  return {created,updated:0,absent:0,replay:'N'};
 }catch(err){await conn.rollback();throw err;}
}

// An explicit local academic renewal of unchanged synthetic data, not a real feed heartbeat.
// Oracle checks current official fields under the same mutex before any renewed snapshot.
async function renewNationalBundle(conn,actor,db,raw,preview){
 const pack=validateNationalBundle(raw),outNum=()=>({dir:db.BIND_OUT,type:db.NUMBER});
 const nonce=crypto.randomBytes(8).toString('hex').toUpperCase();
 try{
  const result=await conn.execute("SELECT TO_CHAR(SYS_EXTRACT_UTC(SYSTIMESTAMP)-NUMTODSINTERVAL(1,'SECOND'),'YYYY-MM-DD\"T\"HH24:MI:SS')||'+00:00' AS T FROM dual");
  const effective=result.rows[0].T;let updated=0;
  for(const d of pack.documents){
   const document=JSON.stringify({...d,document_id:d.document_id.replace('_PREPARE_LOCALLY','_RENEW_'+nonce),effective_at:effective});
   const payload={val:document,type:db.CLOB};
   await conn.execute("BEGIN cedrick_admin.pkg_abany_operator.verify_practice_renewal(:payload); END;",{payload});
   const r=await conn.execute("BEGIN cedrick_admin.pkg_p5_workflow.import_roster(:actor,:payload,'N','N',:created,:updated,:absent,:replay); END;",{actor,payload,created:outNum(),updated:outNum(),absent:outNum(),replay:{dir:db.BIND_OUT,type:db.STRING,maxSize:1}});
   const b=r.outBinds;
   if(b.created!==0||b.updated!==d.officers.length||b.absent!==0||b.replay!=='N')throw Error("National practice file renewal did not match existing records.");
   updated+=b.updated;
  }
  if(updated!==TOTAL)throw Error("National practice file renewal total did not match.");
  if(preview)await conn.rollback();else await conn.commit();
  return {created:0,updated,absent:0,replay:'N'};
 }catch(e){await conn.rollback();throw e;}
}
module.exports={FORMAT,TOTAL,validateNationalBundle,importNationalBundle,renewNationalBundle};
