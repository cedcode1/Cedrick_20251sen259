// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Local real Oracle access-control smoke test. No mutations and no password in output.
const assert=require("node:assert/strict");
const path=require("node:path");
require("dotenv").config({path:path.join(__dirname,"../.env.authority")});
require("dotenv").config({path:path.join(__dirname,"../.env")});
const db=require("oracledb");
async function denied(conn,sql,binds={},expected=942){let denied=false;try{const r=await conn.execute(sql,binds);if(r.outBinds?.rows)await r.outBinds.rows.close();}catch(err){assert.equal(err.errorNum,expected,"Unexpected denial reason");denied=true;console.log("PASS: prohibited action rejected",err.code||err.errorNum);}assert(denied,"Unexpected authorization success");}
async function check(user,password,connect,run){
 if(!password||!connect)throw Error("Missing private local database credentials.");
 const c=await db.getConnection({user,password,connectString:connect});
 try{const r=await c.execute("SELECT USER,SYS_CONTEXT('USERENV','CON_NAME') FROM dual");assert.equal(r.rows[0][0],user);assert.equal(r.rows[0][1],"MON_20251SEN259_CEDRICK_AB_DB");await run(c);}finally{await c.rollback();await c.close();}
}
const api="cedrick_admin.pkg_p5_workflow", out=()=>({dir:db.BIND_OUT,type:db.CURSOR});
(async()=>{
 const env=process.env, conn=env.ABANY_AUTH_DB_CONNECT;
 await check("ABANY_AUTH_ADMIN",env.ABANY_AUTH_ADMIN_DB_PASSWORD,conn,async c=>{
  const r=await c.execute("BEGIN "+api+".list_data('P5_WORKFLOW_ADMIN','DOCUMENTS',:rows); END;",{rows:out()});await r.outBinds.rows.close();
  await denied(c,"SELECT * FROM cedrick_admin.officer_reference WHERE ROWNUM=1");
  await denied(c,"BEGIN "+api+".list_data('P5_WORKFLOW_SUPERVISOR','TARGETS',:rows); END;",{rows:out()},20860);
 });
 await check("ABANY_AUTH_SUP",env.ABANY_AUTH_SUP_DB_PASSWORD,conn,async c=>{
  const r=await c.execute("BEGIN "+api+".list_data('P5_WORKFLOW_SUPERVISOR','TARGETS',:rows); END;",{rows:out()});await r.outBinds.rows.close();
  await denied(c,"BEGIN "+api+".list_data('P5_WORKFLOW_ADMIN','DOCUMENTS',:rows); END;",{rows:out()},20860);
  await denied(c,"BEGIN "+api+".list_data('P5_WORKFLOW_SUPERVISOR','EVENTS',:rows); END;",{rows:out()},20860);
  await denied(c,"SELECT * FROM cedrick_admin.personnel_roster_document WHERE ROWNUM=1");
 });
 await check("ABANY_WEB",env.ABANY_DB_PASSWORD,env.ABANY_DB_CONNECT||conn,async c=>{
  await denied(c,"BEGIN "+api+".list_data('P5_WORKFLOW_ADMIN','DOCUMENTS',:rows); END;",{rows:out()},6550);
  await denied(c,"SELECT * FROM cedrick_admin.p5_feed_event WHERE ROWNUM=1");
 });
 console.log("Actual Oracle authority and citizen role regression passed.");
})().catch(err=>{console.error("Role regression failed:",err.code||err.message);process.exitCode=1;});
