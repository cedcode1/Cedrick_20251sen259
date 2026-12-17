// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Separate LOOPBACK academic authority UI. Never run the citizen app as an authority user.
const path=require("node:path");
require("dotenv").config({path:process.env.ABANY_AUTH_ENV_FILE||path.join(__dirname,"../.env.authority")});
require("dotenv").config({path:path.join(__dirname,"../.env")});
const crypto=require("node:crypto");
const operatorVault=require("./operator-vault");
const fs=require("node:fs");
const express=require("express");
const cookieSession=require("cookie-session");
const handlebars=require("handlebars");
const db=require("oracledb");
const {verifyEnvelope,keyOK,sourceOK}=require("./feed-envelope");
const {FORMAT,importNationalBundle,renewNationalBundle}=require("./national-roster");
const {dateLabel,successMessage,errorText}=require('./authority-presenter');
const {timeMinutes,staffCard}=require("./operator-presenter");
const {searchStaff}=require("./staff-profile-search");
const {readPlaces}=require('./authority-locations');
const app=express();
const port=Number(process.env.ABANY_AUTH_PORT||3001);
const env=process.env;
const adminLogin="P5_WORKFLOW_ADMIN";
const roles={admin:{login:adminLogin,dbUser:"ABANY_AUTH_ADMIN",dbPassword:env.ABANY_AUTH_ADMIN_DB_PASSWORD}};
if(!Number.isInteger(port)||port<1024||port>65535||!keyOK(env.ABANY_AUTH_SESSION_SECRET)||!env.ABANY_AUTH_DB_CONNECT||
   Object.values(roles).some(x=>!x.dbPassword))
  throw Error("Configure the restricted DB password, session secret and connection.");
if(Object.values(roles).some(x=>x.dbPassword.startsWith('REPLACE'))||env.ABANY_AUTH_SESSION_SECRET.startsWith('REPLACE'))throw Error('Replace all example authority secrets.');
operatorVault.current(); // Fail closed if owner has not provisioned the vault.
const rotationTimer=setInterval(()=>{try{operatorVault.current();}catch(e){console.error("Operator vault rotation unavailable.");}},60000);rotationTimer.unref();
const keys=JSON.parse(env.ABANY_FEED_KEYS||"{}");
if(!keys||Array.isArray(keys)||typeof keys!=="object"||!Object.keys(keys).length||
   Object.entries(keys).some(([source,key])=>!sourceOK(source)||!keyOK(key)||key.startsWith('REPLACE')))
  throw Error("Configure synthetic source HMAC keys in ABANY_FEED_KEYS.");
const outNum=()=>({dir:db.BIND_OUT,type:db.NUMBER});
const outStr=(maxSize=200)=>({dir:db.BIND_OUT,type:db.STRING,maxSize});
const template=handlebars.compile(fs.readFileSync(path.join(__dirname,"operator.hbs"),"utf8"));
handlebars.registerPartial('token','<input type="hidden" name="csrf" value="{{@root.csrf}}">');
handlebars.registerPartial('villagePicker',fs.readFileSync(path.join(__dirname,'authority-assets/village-picker.hbs'),'utf8'));
db.outFormat=db.OUT_FORMAT_OBJECT;
app.disable("x-powered-by");
app.use((req,res,next)=>{
  if(!["127.0.0.1:"+port,"localhost:"+port].includes(req.headers.host))return res.status(403).send("Local authority host required.");
  res.set({"Cache-Control":"no-store","X-Content-Type-Options":"nosniff","Referrer-Policy":"no-referrer","Content-Security-Policy":"default-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'; script-src 'self'; style-src 'self'"});
  next();
});
app.use(express.urlencoded({extended:false,limit:"8mb",parameterLimit:20}));
app.use(cookieSession({name:"abany_operator",keys:[env.ABANY_AUTH_SESSION_SECRET],sameSite:"strict",httpOnly:true,maxAge:2*60*60*1000}));
app.use("/assets",express.static(path.join(__dirname,"authority-assets"),{index:false,maxAge:0}));
function csrf(req){if(!req.session.csrf)req.session.csrf=crypto.randomBytes(32).toString("hex");return req.session.csrf;}
function secretEqual(a,b){return typeof a==="string"&&crypto.timingSafeEqual(crypto.createHash("sha256").update(a).digest(),crypto.createHash("sha256").update(b).digest());}
function authenticated(req){
 if(!Object.hasOwn(roles,req.session?.role||"")||!Number.isFinite(req.session.issued)||Date.now()-req.session.issued>=2*60*60*1000)return false;
 try{return req.session.credentialVersion===operatorVault.current().version;}catch{return false;}
}
function validCsrf(req){return typeof req.body?.csrf==="string"&&req.session?.csrf&&secretEqual(req.body.csrf,req.session.csrf);}
function requireAuth(req,res,next){if(!authenticated(req))return res.redirect(303,"/");if(req.method==="POST"&&!validCsrf(req))return res.status(403).send("Invalid form token.");next();}
let authFailures=0, blockedUntil=0, workerBusy=false, workerStatus="Automatic staff matching is starting.";
async function connect(role,run){
 const r=roles[role];
 const conn=await db.getConnection({user:r.dbUser,password:r.dbPassword,connectString:env.ABANY_AUTH_DB_CONNECT});
 try{
  const check=await conn.execute("SELECT USER AS U,SYS_CONTEXT('USERENV','CON_NAME') AS PDB FROM dual");
  if(check.rows[0].U!==r.dbUser||check.rows[0].PDB!=="MON_20251SEN259_CEDRICK_AB_DB")throw Error("Wrong authority database identity.");
  return await run(conn,r.login);
 }finally{await conn.close();}
}
async function mutate(role,sql,binds,preview=false){
 return connect(role,async(conn,actor)=>{
  try{
   const r=await conn.execute(sql,{actor,...binds});
   if(preview)await conn.rollback();else await conn.commit();
   return r.outBinds||{};
  }catch(e){await conn.rollback();throw e;}
 });
}
const workflow="cedrick_admin.pkg_p5_workflow";
async function importRoster(role,envelope,allowMissing,preview){
 return connect(role,async(conn,actor)=>{
  try{
   const sourceQuery=await conn.execute("BEGIN "+workflow+".list_data(:actor,'SOURCES',:rows); END;",{actor,rows:{dir:db.BIND_OUT,type:db.CURSOR}});
   const cursor=sourceQuery.outBinds.rows;let sources;
   try{sources=await cursor.getRows(500);}finally{await cursor.close();}
   if(!sources.some(source=>source.SOURCE_CODE===envelope.source)){
    await conn.execute("BEGIN "+workflow+".configure(:actor,'SOURCE',:source,NULL,:result); END;",{actor,source:envelope.source,result:outNum()});
   }
   const imported=await conn.execute("BEGIN "+workflow+".import_roster(:actor,:payload,:allow_missing,:preview,:created,:updated,:absent,:replay); END;",{
    actor,payload:{val:envelope.document,type:db.CLOB},allow_missing:allowMissing?'Y':'N',preview:preview?'Y':'N',
    created:outNum(),updated:outNum(),absent:outNum(),replay:outStr(1)});
   if(preview)await conn.rollback();else await conn.commit();
   return imported.outBinds;
  }catch(err){await conn.rollback();throw err;}
 });
}

const operator="cedrick_admin.pkg_abany_operator";
let needsCoverageSync=true;
async function tick(){
 if(workerBusy)return;
 workerBusy=true;
 try{
  await mutate("admin","BEGIN "+workflow+".apply_due(:actor,:n); END;",{n:outNum()});
  if(needsCoverageSync){
   needsCoverageSync=false;
   try{await connect("admin",async conn=>{try{await conn.execute("BEGIN "+operator+".sync_coverage(:n); END;",{n:outNum()});await conn.commit();}catch(e){await conn.rollback();throw e;}});}
   catch(e){needsCoverageSync=true;throw e;}
  }
  const result=await connect("admin",async conn=>{
   try{
    const r=await conn.execute("BEGIN "+operator+".run_schedule(:created,:pending,:uncovered); END;",{created:outNum(),pending:outNum(),uncovered:outNum()});
    await conn.commit();return r.outBinds;
   }catch(e){await conn.rollback();throw e;}
  });
  workerStatus="Last check: "+dateLabel(new Date())+" (Kigali). "+result.pending+" locations or future duties waiting for an initial check; "+result.uncovered+" current locations without a scheduled officer.";
 }catch(e){workerStatus="Automatic scheduling could not complete its last check. Saved unavailability reports remain in effect; the service will retry.";console.error("Operator worker:",e.code||e.message);}
 finally{workerBusy=false;}
}
function scalar(req,name,max=400){const x=req.body?.[name];if(typeof x!=="string"||!x.trim()||x.length>max)throw Error("Invalid "+name+".");return x.trim();}
function positive(x){if(!/^[0-9]{1,12}$/.test(x)||Number(x)<1)throw Error("Choose a valid staff record.");return Number(x);}
function clock(n){n%=1440;return String(Math.floor(n/60)).padStart(2,"0")+":"+String(n%60).padStart(2,"0");}
async function summary(){
 return connect("admin",async conn=>{
  const r=await conn.execute("BEGIN "+operator+".summary(:rows); END;",{rows:{dir:db.BIND_OUT,type:db.CURSOR}});
  const cur=r.outBinds.rows;let rows;try{rows=await cur.getRows(1);}finally{await cur.close();}
  if(rows.length!==1)throw Error("Missing schedule settings.");
  const x=rows[0];return {enabled:x.OPERATOR_ENABLED==="Y",staff:x.STAFF_COUNT,held:x.HELD_COUNT,stale:x.STALE_SOURCES,cells:x.CELL_COUNT,listed:x.LISTED_CELLS,current:x.CURRENT_CELLS,uncovered:Math.max(0,x.CURRENT_CELLS-x.LISTED_CELLS),morning:clock(x.MORNING_START_MIN),evening:clock(x.EVENING_START_MIN),end:clock(x.EVENING_END_MIN),overnight:x.EVENING_END_MIN>=1440,workerStatus};
 });
}
function friendly(e){
 const m=String(e.message||"");
 if(e.errorNum===20871)return m.replace(/^ORA-20871:\s*/,"").split("\n")[0];
 return errorText(e);
}
async function page(req,res,notice,error,status=200){
 if(!authenticated(req))return res.status(status).send(template({csrf:csrf(req),login:true,error}));
 try{
  const [stats,provinces]=await Promise.all([summary(),readPlaces("province")]);
  return res.status(status).send(template({csrf:csrf(req),loggedIn:true,stats,provinces,notice,error,section:req.session.section||"availability"}));
 }catch(e){console.error("Operator page:",e.code||e.message);return res.status(503).send(template({csrf:csrf(req),loggedIn:true,unavailable:true,error:"The database is temporarily unavailable. Refresh after the service is restored."}));}
}
app.get("/",async(req,res)=>{const notice=req.session.notice;delete req.session.notice;return page(req,res,notice,null);});
app.post("/login",(req,res)=>{
 if(!validCsrf(req))return res.status(403).send("Invalid form token.");
 if(Date.now()<blockedUntil)return res.status(429).send("Too many failed sign-ins. Try again shortly.");
 let credential;try{credential=operatorVault.current();}catch{return res.status(503).send("Sign-in is temporarily unavailable. Contact the system owner.");}
 if(!secretEqual(req.body.password,credential.password)){
  if(++authFailures>=5){blockedUntil=Date.now()+60000;authFailures=0;}
  return res.status(401).send(template({csrf:csrf(req),login:true,error:"Incorrect operator password."}));
 }
 authFailures=0;req.session={role:"admin",credentialVersion:credential.version,issued:Date.now(),csrf:crypto.randomBytes(32).toString("hex")};return res.redirect(303,"/");
});
app.post("/logout",requireAuth,(req,res)=>{req.session=null;return res.redirect(303,"/");});
app.get("/places",requireAuth,async(req,res)=>{
 if(typeof req.query.level!=="string"||!["district","sector","cell"].includes(req.query.level)||typeof req.query.parent!=="string"||!req.query.parent||req.query.parent.length>100)return res.status(400).json({error:"Choose a valid location."});
 try{return res.json(await readPlaces(req.query.level,req.query.parent));}catch(e){return res.status(503).json({error:"Locations could not load. Please retry."});}
});
app.get("/summary",requireAuth,async(req,res)=>{try{return res.json(await summary());}catch(e){return res.status(503).json({error:"Could not update the summary."});}});
app.get("/staff",requireAuth,async(req,res)=>{
 try{
  const cell=req.query.cell,q=req.query.q||"",mode=req.query.mode||"CURRENT",offset=Number(req.query.offset||0);
  if(!["CURRENT","HELD"].includes(mode)||typeof cell!=="string"||!cell||cell.length>100||typeof q!=="string"||q.length>100||!Number.isSafeInteger(offset)||offset<0||offset>100000)throw Error("Choose a valid cell and search.");
  const result=await connect("admin",conn=>searchStaff(async start=>{
   const r=await conn.execute("BEGIN "+operator+".find_staff(:cell,:q,:offset,:rows,:total,:mode); END;",{cell,q:null,mode,offset:start,rows:{dir:db.BIND_OUT,type:db.CURSOR},total:outNum()});
   const cur=r.outBinds.rows;let rows;try{rows=await cur.getRows(100);}finally{await cur.close();}
   return {rows:rows.map(staffCard),total:r.outBinds.total};
  },q,offset));
  return res.json(result);
 }catch(e){return res.status(400).json({error:friendly(e)});}
});
app.post("/availability",requireAuth,async(req,res)=>{
 try{
  const id=positive(scalar(req,"officer",12)), unavailable=scalar(req,"unavailable",1),reason=scalar(req,"reason",380);
  if(!["Y","N"].includes(unavailable)||req.body.confirmed!=="Y"||reason.length<5)throw Error("Confirm the report and provide a short reason.");
  // The availability decision commits independently of replacement recovery.
  await connect("admin",async conn=>{try{await conn.execute("BEGIN "+operator+".report_availability(:id,:unavailable,:reason); END;",{id,unavailable,reason});await conn.commit();}catch(e){await conn.rollback();throw e;}});
  void tick();
  return res.json({message:unavailable==="Y"?"Unavailable status saved. New citizen searches exclude this officer. The system will look for a replacement.":"Availability hold removed. The system will only schedule this officer if all eligibility and rest rules are satisfied."});
 }catch(e){console.error("Availability:",e.code||e.message);return res.status(400).json({error:friendly(e)});}
});
app.post("/action",requireAuth,async(req,res)=>{
 let action;
 try{
  action=scalar(req,"action",40);
  if(action==="SETUP"){
   req.session.section="schedule";
   if(req.body.confirmed!=="Y")throw Error("Confirm the practice schedule before starting it.");
   const a=timeMinutes(scalar(req,"morning",5)),b=timeMinutes(scalar(req,"evening",5)),end=timeMinutes(scalar(req,"end",5));
   const c=end+1440;
   if(a!==360||b!==1080||c!==1800)throw Error("Use 06:00–18:00 and 18:00–06:00 Kigali time.");
   const r=await connect("admin",async conn=>{try{const v=await conn.execute("BEGIN "+operator+".setup(:a,:b,:c,:posts); END;",{a,b,c,posts:outNum()});await conn.commit();return v.outBinds;}catch(e){await conn.rollback();throw e;}});
   req.session.notice="Automatic schedule enabled. "+r.posts+" new cell duty locations were created. The service will plan current and upcoming duties automatically.";
   void tick();
  }else if(action==="FEED"){
   req.session.section="staff";
   const raw=scalar(req,"envelope",7500000),parsed=JSON.parse(raw),preview=req.body.preview==="Y",renew=req.body.renew==="Y";
   let result;
   if(parsed?.format===FORMAT){
    if(req.body.allow_missing==="Y")throw Error("National practice data cannot be used to remove omitted staff.");
    if(renew&&req.body.renew_confirm!=="Y")throw Error("Confirm that this is an unchanged synthetic practice roster.");
    result=await connect("admin",(conn,actor)=>(renew?renewNationalBundle:importNationalBundle)(conn,actor,db,raw,preview));
   }else{
    if(renew)throw Error("Practice renewal is only for the original national practice file.");
    const envelope=verifyEnvelope(parsed,keys);
    if(envelope.kind==="ROSTER")result=await importRoster("admin",envelope,req.body.allow_missing==="Y",preview);
    else{
     if(preview)throw Error("Preview is for staff lists only.");
     result=await mutate("admin","BEGIN "+workflow+".submit_event(:actor,:payload,:state); END;",{payload:{val:envelope.document,type:db.CLOB},state:outStr(20)});
    }
   }
   req.session.notice=successMessage("FEED",result,preview,null);
   if(!preview){needsCoverageSync=true;void tick();}
  }else throw Error("Unknown operator action.");
  return res.redirect(303,"/");
 }catch(e){console.error("Operator action:",action,e.code||e.message);return page(req,res,null,friendly(e),400);}
});
app.use((err,req,res,next)=>{console.error("Operator request rejected:",err.type||err.code||"error");res.status(400).send("Invalid or oversized request.");});
app.listen(port,"127.0.0.1",()=>{console.log("ABANYERONDO single operator: http://127.0.0.1:"+port);void tick();});
setInterval(()=>{void tick();},5000).unref();
