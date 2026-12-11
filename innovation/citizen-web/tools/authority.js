"use strict";
// IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO
// Trusted LOCAL owner console, not a public website or real authenticated authority service.
require("dotenv").config();
const db=require("oracledb");
const output={dir:db.BIND_OUT,type:db.NUMBER};
const [command,...args]=process.argv.slice(2);
const usage="Commands: register-source CODE | create-supervisor LOGIN | create-post LABEL VILLAGE | add-coverage POST VILLAGE | create-shift START END | plan SHIFT | assignments SHIFT | approve ASSIGNMENT SUPERVISOR | arrive ASSIGNMENT SUPERVISOR Y/N | release ASSIGNMENT SUPERVISOR REASON | release-and-replace ASSIGNMENT SUPERVISOR REASON | replace ASSIGNMENT SUPERVISOR REASON | create-contact POST LABEL | approve-contact CONTACT SUPERVISOR | revoke-contact CONTACT SUPERVISOR";
function id(x){if(!/^\d+$/.test(x||"")||!Number.isSafeInteger(Number(x))||Number(x)<1)throw Error("Positive numeric ID required.");return Number(x);}
function text(x,max){if(typeof x!=="string"||!x.trim()||x.length>max)throw Error("Invalid text argument.");return x.trim();}
function stamp(x){if(!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}[+-]\d{2}:\d{2}$/.test(x||""))throw Error("ISO timestamp with explicit offset required.");return x;}
function demo(x,max){x=text(x,max);if(!x.startsWith("SYNTHETIC "))throw Error("Use SYNTHETIC label.");return x;}
async function main(){
 if(process.env.ABANY_AUTH_DB_USER?.toUpperCase()!=="CEDRICK_ADMIN"||!process.env.ABANY_AUTH_DB_PASSWORD||!process.env.ABANY_AUTH_DB_CONNECT)throw Error("Set private ABANY_AUTH_DB_USER/PASSWORD/CONNECT.");
 const conn=await db.getConnection({user:process.env.ABANY_AUTH_DB_USER,password:process.env.ABANY_AUTH_DB_PASSWORD,connectString:process.env.ABANY_AUTH_DB_CONNECT});
 try{
 const ex=(sql,bind={})=>conn.execute(sql,bind);
 const check=await ex("SELECT USER,SYS_CONTEXT('USERENV','CON_NAME') FROM dual");
 if(check.rows[0][0]!=="CEDRICK_ADMIN"||check.rows[0][1]!=="MON_20251SEN259_CEDRICK_AB_DB")throw Error("Wrong PDB/schema.");
 const count=async(sql,bind)=>Number((await ex(sql,bind)).rows[0][0]);
 const sup=async(s)=>{if(await count("SELECT COUNT(*) FROM authority_user WHERE user_id=:s AND active_flag='Y' AND user_role IN ('ADMIN','SUPERVISOR') AND login_name LIKE 'P5_ROSTER_%'",{s})!==1)throw Error("Synthetic authorized supervisor required.");};
 const post=async(p)=>{if(await count("SELECT COUNT(*) FROM patrol_post WHERE post_id=:p AND post_label LIKE 'SYNTHETIC %'",{p})!==1)throw Error("Synthetic post required.");};
 const assignment=async(a)=>{if(await count("SELECT COUNT(*) FROM duty_assignment a JOIN patrol_post p ON p.post_id=a.post_id JOIN officer_reference o ON o.officer_id=a.officer_id WHERE a.assignment_id=:a AND p.post_label LIKE 'SYNTHETIC %' AND SUBSTR(o.source_code,1,10)='P5_ROSTER_'",{a})!==1)throw Error("Synthetic roster assignment required.");};
 const emit=async(sql,bind)=>{const r=await ex(sql,bind);console.log(r.outBinds||r.rows||"OK");};
 let p,a,s,c;
 switch(command){
 case "register-source":
  if(!/^P5_ROSTER_[A-Z0-9_]{1,40}$/.test(args[0]||""))throw Error("Use P5_ROSTER_ source code.");
  await emit("INSERT INTO personnel_source(source_code,source_label) VALUES(:code,'SYNTHETIC owner roster source')",{code:args[0]});break;
 case "create-supervisor":
  if(!/^P5_ROSTER_[A-Z0-9_]{1,80}$/.test(args[0]||""))throw Error("Use P5_ROSTER_ login.");
  await emit("INSERT INTO authority_user(login_name,user_role) VALUES(:name,'SUPERVISOR') RETURNING user_id INTO :result",{name:args[0],result:output});break;
 case "create-post":
  await emit("INSERT INTO patrol_post(post_label,home_village_id) VALUES(:label,:v) RETURNING post_id INTO :result",{label:demo(args[0],150),v:text(args[1],100),result:output});break;
 case "add-coverage":
  p=id(args[0]);await post(p);
  await emit("INSERT INTO post_coverage(post_id,village_id) SELECT p.post_id,v.village_id FROM patrol_post p JOIN village pv ON pv.village_id=p.home_village_id JOIN cell pc ON pc.cell_id=pv.cell_id JOIN village v ON v.village_id=:v JOIN cell vc ON vc.cell_id=v.cell_id WHERE p.post_id=:p AND pc.sector_id=vc.sector_id",{p,v:text(args[1],100)});
  if(await count("SELECT COUNT(*) FROM post_coverage WHERE post_id=:p AND village_id=:v",{p,v:args[1]})!==1)throw Error("Coverage must be within post sector.");break;
 case "create-shift":
  await emit("INSERT INTO duty_shift(shift_start,shift_end) VALUES(TO_TIMESTAMP_TZ(:a,'YYYY-MM-DD\"T\"HH24:MI:SSTZH:TZM'),TO_TIMESTAMP_TZ(:b,'YYYY-MM-DD\"T\"HH24:MI:SSTZH:TZM')) RETURNING shift_id INTO :result",{a:stamp(args[0]),b:stamp(args[1]),result:output});break;
 case "plan":
  // The baseline generator sees all posts. Refuse outside isolated roster-only demo.
  if(await count("SELECT COUNT(*) FROM patrol_post WHERE enabled_flag='Y' AND post_label NOT LIKE 'SYNTHETIC %'")||await count("SELECT COUNT(*) FROM officer_reference WHERE eligibility_status='ACTIVE' AND SUBSTR(source_code,1,10)<>'P5_ROSTER_'"))throw Error("Plan only in an isolated roster demo; other operational data exists.");
  await emit("BEGIN pkg_abanyerondo.generate_duty_plan(:s,:made,:missing); END;",{s:id(args[0]),made:output,missing:output});break;
 case "assignments":
  await emit("SELECT a.assignment_id,a.assignment_status,p.post_label,o.public_alias FROM duty_assignment a JOIN patrol_post p ON p.post_id=a.post_id JOIN officer_reference o ON o.officer_id=a.officer_id WHERE a.shift_id=:s AND p.post_label LIKE 'SYNTHETIC %' AND SUBSTR(o.source_code,1,10)='P5_ROSTER_' ORDER BY a.assignment_id",{s:id(args[0])});break;
 case "approve":
 case "arrive":
 case "release":
 case "release-and-replace":
 case "replace":
  a=id(args[0]);s=id(args[1]);await assignment(a);await sup(s);
  if(command==="approve")await emit("BEGIN pkg_abanyerondo.supervisor_approve(:a,:s); END;",{a,s});
  if(command==="arrive"){if(!["Y","N"].includes(args[2]))throw Error("Attendance requires Y/N.");await emit("BEGIN pkg_abanyerondo.confirm_arrival(:a,:s,:present); END;",{a,s,present:args[2]});}
  if(command==="release"||command==="release-and-replace"){
   await emit("BEGIN pkg_abanyerondo.emergency_release(:a,:s,:reason); END;",{a,s,reason:text(args[2],400)});
   if(command==="release-and-replace"){await conn.commit();console.log("Release committed first; old duty remains hidden even if replacement fails.");}
  }
  if(command==="replace"||command==="release-and-replace"){
   if(await count("SELECT COUNT(*) FROM officer_reference WHERE eligibility_status='ACTIVE' AND SUBSTR(source_code,1,10)<>'P5_ROSTER_'"))throw Error("Replace only in isolated roster demo.");
   await emit("BEGIN pkg_p5_roster.propose_replacement(:a,:s,:reason,:replacement); END;",{a,s,reason:text(args[2],400),replacement:output});
  }break;
 case "create-contact":
  p=id(args[0]);await post(p);
  await emit("INSERT INTO public_duty_contact(post_id,display_label,contact_value,channel_type) VALUES(:p,:label,'NOT-A-REAL-NUMBER','SERVICE_PHONE') RETURNING contact_id INTO :result",{p,label:demo(args[1],150),result:output});break;
 case "approve-contact":
 case "revoke-contact":
  c=id(args[0]);s=id(args[1]);await sup(s);
  if(await count("SELECT COUNT(*) FROM public_duty_contact c JOIN patrol_post p ON p.post_id=c.post_id WHERE c.contact_id=:c AND p.post_label LIKE 'SYNTHETIC %' AND c.contact_value='NOT-A-REAL-NUMBER'",{c})!==1)throw Error("Synthetic non-callable contact required.");
  await emit("UPDATE public_duty_contact SET approved_flag=:flag,approved_by=:s,approved_at=SYSTIMESTAMP WHERE contact_id=:c",{flag:command==="approve-contact"?"Y":"N",s,c});break;
 default:throw Error(usage);
 }
 await conn.commit();console.log("Committed local synthetic operation.");
 }catch(err){await conn.rollback();throw err;}finally{await conn.close();}
}
main().catch(err=>{console.error(err.message);process.exitCode=1;});
