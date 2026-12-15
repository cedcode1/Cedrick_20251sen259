// IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO
"use strict";
const test=require('node:test'), assert=require('node:assert/strict'), fs=require('node:fs'), path=require('node:path');
const {validateNationalBundle,importNationalBundle}=require('../tools/national-roster');
const raw=fs.readFileSync(path.resolve(__dirname,'../../../demo-data/national-cell-roster/ABANYERONDO_National_Officers.json'),'utf8');
test('published original national bundle passes exact digest and data validation',()=>{
 const p=validateNationalBundle(raw);
 assert.equal(p.documents.length,53);
 assert.equal(p.documents.reduce((n,d)=>n+d.officers.length,0),25958);
 assert.ok(Buffer.byteLength(new URLSearchParams({envelope:raw,action:'FEED',preview:'N',csrf:'x'.repeat(64)}).toString())<8*1024*1024);
 assert.throws(()=>validateNationalBundle(raw.replace('SYNTHETIC NAT26','ALTERED NAT26')),/original approved/);
});
function fake(failAt=0){
 let calls=0, inserts=0, commits=0, rollbacks=0;
 const conn={
  async execute(sql,b){
   if(sql.startsWith('SELECT'))return {rows:[{T:'2026-12-15T08:00:00+00:00'}]};
   if(sql.includes('.configure(')){calls++;if(calls===failAt)throw Object.assign(Error('duplicate'),{errorNum:1});return {};}
   const d=JSON.parse(b.payload.val);assert.equal(d.effective_at,'2026-12-15T08:00:00+00:00');assert.ok(d.officers.length<=500);
   inserts+=d.officers.length;return {outBinds:{created:d.officers.length,updated:0,absent:0,replay:'N'}};
  },async commit(){commits++},async rollback(){rollbacks++}
 };
 return {conn,stats:()=>({calls,inserts,commits,rollbacks})};
}
test('preview is one rollback, save is one commit, and late source collision rolls everything back',async()=>{
 const db={BIND_OUT:1,NUMBER:2,CLOB:3,STRING:4};
 const preview=fake();await importNationalBundle(preview.conn,'P5_WORKFLOW_ADMIN',db,raw,true);
 assert.deepEqual(preview.stats(),{calls:53,inserts:25958,commits:0,rollbacks:1});
 const save=fake();await importNationalBundle(save.conn,'P5_WORKFLOW_ADMIN',db,raw,false);
 assert.deepEqual(save.stats(),{calls:53,inserts:25958,commits:1,rollbacks:0});
 const conflict=fake(53);await assert.rejects(importNationalBundle(conflict.conn,'P5_WORKFLOW_ADMIN',db,raw,false),/already exists/);
 assert.equal(conflict.stats().commits,0);assert.equal(conflict.stats().rollbacks,1);
});
