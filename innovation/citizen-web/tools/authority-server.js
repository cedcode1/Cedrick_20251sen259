// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Separate LOOPBACK academic authority UI. Never run the citizen app as an authority user.
const path=require("node:path");
require("dotenv").config({path:process.env.ABANY_AUTH_ENV_FILE||path.join(__dirname,"../.env.authority")});
require("dotenv").config({path:path.join(__dirname,"../.env")});
const crypto=require("node:crypto");
const fs=require("node:fs");
const express=require("express");
const cookieSession=require("cookie-session");
const handlebars=require("handlebars");
const db=require("oracledb");
const {verifyEnvelope,keyOK,sourceOK}=require("./feed-envelope");
const {FORMAT,importNationalBundle}=require("./national-roster");
const {dashboardModel,dateLabel,localTimestamp,successMessage,errorText}=require('./authority-presenter');
const {readPlaces,describeVillages}=require('./authority-locations');
const app=express();
const port=Number(process.env.ABANY_AUTH_PORT||3001);
const env=process.env;
const adminLogin="P5_WORKFLOW_ADMIN", supervisorLogin="P5_WORKFLOW_SUPERVISOR";
const roles={
 admin:{login:adminLogin,dbUser:"ABANY_AUTH_ADMIN",dbPassword:env.ABANY_AUTH_ADMIN_DB_PASSWORD,password:env.ABANY_AUTH_ADMIN_PASSWORD},
 supervisor:{login:supervisorLogin,dbUser:"ABANY_AUTH_SUP",dbPassword:env.ABANY_AUTH_SUP_DB_PASSWORD,password:env.ABANY_AUTH_SUP_PASSWORD}
};
if(!Number.isInteger(port)||port<1024||port>65535||!keyOK(env.ABANY_AUTH_SESSION_SECRET)||!env.ABANY_AUTH_DB_CONNECT||
   Object.values(roles).some(x=>!keyOK(x.password)||!x.dbPassword)||
   roles.admin.password===roles.supervisor.password||roles.admin.dbPassword===roles.supervisor.dbPassword)
  throw Error("Configure distinct private authority passwords (UI 32+ characters), DB passwords, session secret and connection.");
if(Object.values(roles).some(x=>x.password.startsWith('REPLACE')||x.dbPassword.startsWith('REPLACE'))||env.ABANY_AUTH_SESSION_SECRET.startsWith('REPLACE'))throw Error('Replace all example authority secrets.');
const keys=JSON.parse(env.ABANY_FEED_KEYS||"{}");
if(!keys||Array.isArray(keys)||typeof keys!=="object"||!Object.keys(keys).length||
   Object.entries(keys).some(([source,key])=>!sourceOK(source)||!keyOK(key)||key.startsWith('REPLACE')))
  throw Error("Configure synthetic source HMAC keys in ABANY_FEED_KEYS.");
const outNum=()=>({dir:db.BIND_OUT,type:db.NUMBER});
const outStr=(maxSize=200)=>({dir:db.BIND_OUT,type:db.STRING,maxSize});
const template=handlebars.compile(fs.readFileSync(path.join(__dirname,"authority.hbs"),"utf8"));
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
app.use(cookieSession({name:"abany_authority",keys:[env.ABANY_AUTH_SESSION_SECRET],sameSite:"strict",httpOnly:true,maxAge:2*60*60*1000}));
app.use("/assets",express.static(path.join(__dirname,"authority-assets"),{index:false,maxAge:0}));
function csrf(req){if(!req.session.csrf)req.session.csrf=crypto.randomBytes(32).toString("hex");return req.session.csrf;}
function secretEqual(a,b){return typeof a==="string"&&crypto.timingSafeEqual(crypto.createHash("sha256").update(a).digest(),crypto.createHash("sha256").update(b).digest());}
function authenticated(req){return Object.hasOwn(roles,req.session?.role||"")&&Number.isFinite(req.session.issued)&&Date.now()-req.session.issued<2*60*60*1000;}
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
async function createReadyPost(role,name,village){
 return connect(role,async(conn,actor)=>{
  try{
   const post=await conn.execute("BEGIN "+workflow+".configure(:actor,'POST',:name,:village,:result); END;",{actor,name,village,result:outNum()});
   const id=String(post.outBinds.result);
   await conn.execute("BEGIN "+workflow+".configure(:actor,'COVERAGE',:id,:village,:result); END;",{actor,id,village,result:outNum()});
   await conn.execute("BEGIN "+workflow+".configure(:actor,'CONTACT',:id,:name,:result); END;",{actor,id,name,result:outNum()});
   await conn.commit();return post.outBinds;
  }catch(err){await conn.rollback();throw err;}
 });
}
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
async function tick(){
 if(workerBusy)return {pending:true};
 workerBusy=true;
 try{
  // Due authoritative events commit first; a recovery error cannot restore an invalid duty.
  const due=await mutate("admin","BEGIN "+workflow+".apply_due(:actor,:n); END;",{n:outNum()});
  const result=await mutate("admin","BEGIN "+workflow+".reconcile(:actor,:shift,:created,:uncovered); END;",{shift:null,created:outNum(),uncovered:outNum()});
  workerStatus="Last checked: "+dateLabel(new Date())+" (Kigali time). "+result.created+" new duty proposals; "+result.uncovered+" locations without available staff.";
  return result;
 }catch(err){workerStatus="Automatic matching could not finish. It will try again within 30 seconds.";console.error("Authority worker:",err.code||err.message);return {pending:true};}
 finally{workerBusy=false;}
}
function scalar(req,name,max=400){const x=req.body?.[name];if(typeof x!=="string"||!x.trim()||x.length>max)throw Error("Invalid "+name+".");return x.trim();}
function optional(req,name,max=400){return req.body?.[name]===undefined||req.body[name]===""?null:scalar(req,name,max);}
function positive(x){if(!/^[0-9]{1,12}$/.test(x)||Number(x)<1)throw Error("Positive numeric ID required.");return Number(x);}
const adminConfig=new Set(["SOURCE","SOURCE_DISABLE","SOURCE_ENABLE","REST_MINUTES","POST","POST_DISABLE","POST_ENABLE","COVERAGE","COVERAGE_REMOVE","CONTACT"]);
const commonConfig=new Set(["TARGET","TARGET_REMOVE","SHIFT_CANCEL","CONTACT_APPROVE","CONTACT_REVOKE","CONTACT_EXPIRY"]);
const dutyActions=new Set(["APPROVE","ARRIVAL","RELEASE","OVERRIDE"]);
const adminOnlyReports=["DOCUMENTS","EVENTS","AUDIT"];
const reports=["POLICY","SOURCES","POSTS","SHIFTS","TARGETS","ASSIGNMENTS","CONTACTS","OFFICERS"];
async function dashboard(req,res,notice,error,status=200){
 const role=req.session.role;
 if(!authenticated(req))return res.redirect(303,"/");
 try{
  const data=await connect(role,async(conn,actor)=>{
   const out=[];
   for(const kind of [...reports,...(role==="admin"?adminOnlyReports:[])]){
    const r=await conn.execute("BEGIN "+workflow+".list_data(:actor,:kind,:rows); END;",{actor,kind,rows:{dir:db.BIND_OUT,type:db.CURSOR}});
    const cur=r.outBinds.rows; let rows;
    try{rows=await cur.getRows(500);}finally{await cur.close();}
    out.push({kind,records:rows});
   }
   return out;
  });
  const [provinces,villages]=await Promise.all([role==='admin'?readPlaces('province'):[],
   describeVillages(data.find(report=>report.kind==='POSTS').records.map(row=>row.HOME_VILLAGE_ID))]);
  const retry=error?Object.fromEntries(['action','a','b','reason','start','end','expires','province','district','sector','cell']
   .filter(key=>typeof req.body?.[key]==='string'&&req.body[key].length<=400).map(key=>[key,req.body[key]])):null;
  res.status(status).send(template({csrf:csrf(req),loggedIn:true,isAdmin:role==="admin",role,notice,error,
   ...dashboardModel(data,role,Object.keys(keys),villages),provinces,workerStatus,retry:retry?JSON.stringify(retry):'',section:req.session.section||'overview'}));
 }catch(err){console.error("Dashboard:",err.code||err.message);res.status(503).send(template({csrf:csrf(req),loggedIn:true,isAdmin:role==="admin",role,error:"Staff information is temporarily unavailable. Please refresh the page in a moment.",workerStatus,unavailable:true}));}
}
app.get("/",async(req,res)=>{if(!authenticated(req))return res.send(template({csrf:csrf(req),login:true}));const notice=req.session.notice;delete req.session.notice;return dashboard(req,res,notice,null);});
app.get('/places',requireAuth,async(req,res)=>{
 if(req.session.role!=='admin')return res.status(403).json({error:'Staff records administrator required.'});
 if(typeof req.query.level!=='string'||!['district','sector','cell','village'].includes(req.query.level)||typeof req.query.parent!=='string'||!req.query.parent||req.query.parent.length>100)
  return res.status(400).json({error:'Choose a valid location.'});
 try{res.json(await readPlaces(req.query.level,req.query.parent));}
 catch(err){console.error('Authority locations:',err.code||err.message);res.status(503).json({error:'Locations could not load. Please try again.'});}
});
app.post("/login",(req,res)=>{
 if(!validCsrf(req))return res.status(403).send("Invalid form token.");
 if(Date.now()<blockedUntil)return res.status(429).send("Too many failed login attempts. Retry later.");
 const role=req.body.role;
 if(typeof role!=="string"||!Object.hasOwn(roles,role)||!secretEqual(req.body.password,roles[role].password)){
  if(++authFailures>=5){blockedUntil=Date.now()+60000;authFailures=0;}
  return res.status(401).send(template({csrf:csrf(req),login:true,loginRole:role,error:"That password did not work for this workspace. Use the password for the job named above."}));
 }
 authFailures=0;req.session={role,issued:Date.now(),csrf:crypto.randomBytes(32).toString("hex")};return res.redirect(303,"/");
});
app.post("/logout",requireAuth,(req,res)=>{req.session=null;res.redirect(303,"/");});
app.post("/action",requireAuth,async(req,res)=>{
 const role=req.session.role; let action,result={},preview=false,automatic=true;
 try{
  action=scalar(req,"action",40);
  const sections={FEED:'staff',SOURCE:'settings',SOURCE_DISABLE:'settings',SOURCE_ENABLE:'settings',REST_MINUTES:'settings',POST:'settings',POST_DISABLE:'settings',POST_ENABLE:'settings',COVERAGE:'settings',COVERAGE_REMOVE:'settings',CONTACT:'contacts',CONTACT_APPROVE:'contacts',CONTACT_REVOKE:'contacts',CONTACT_EXPIRY:'contacts',SHIFT:'planning',TARGET:'planning',TARGET_REMOVE:'planning',SHIFT_CANCEL:'planning',RECONCILE:'overview',APPROVE:'attendance',ARRIVAL:'attendance',RELEASE:'attendance',OVERRIDE:'attendance'};
  req.session.section=sections[action]||'overview';
  if((dutyActions.has(action)||action==='CONTACT_APPROVE')&&role!=="supervisor")return res.status(403).send("Supervisor decision required.");
  if(action==='POST'&&req.body.setup==='Y'){
   if(role!=='admin')return res.status(403).send('Administrator action required.');
   result=await createReadyPost(role,scalar(req,'a',130),scalar(req,'b',100));
  }else if(adminConfig.has(action)||commonConfig.has(action)){
   if(adminConfig.has(action)&&role!=="admin")return res.status(403).send("Administrator action required.");
   result=await mutate(role,"BEGIN "+workflow+".configure(:actor,:action,:a,:b,:result,:reason); END;",{action,a:scalar(req,"a"),b:action==='CONTACT_EXPIRY'&&req.body.expires!==undefined?localTimestamp(req.body.expires):optional(req,"b"),result:outNum(),reason:optional(req,"reason")});
  }else if(action==="SHIFT"){
   result=await mutate(role,"BEGIN "+workflow+".create_shift(:actor,:a,:b,:result); END;",{a:req.body.start!==undefined?localTimestamp(req.body.start):scalar(req,"a",40),b:req.body.end!==undefined?localTimestamp(req.body.end):scalar(req,"b",40),result:outNum()});
   automatic=false;
  }else if(dutyActions.has(action)){
   result=await mutate(role,"BEGIN "+workflow+".duty_action(:actor,:action,:assignment,:value,:reason,:result); END;",{action,assignment:positive(scalar(req,"a",12)),value:optional(req,"b"),reason:optional(req,"reason"),result:outNum()});
  }else if(action==="RECONCILE"){
   result=await mutate(role,"BEGIN "+workflow+".reconcile(:actor,:shift,:created,:uncovered); END;",{shift:optional(req,"a",12)?positive(req.body.a):null,created:outNum(),uncovered:outNum()});
   automatic=false;
  }else if(action==="FEED"){
   if(role!=="admin")return res.status(403).send("Administrator action required.");
   const raw=scalar(req,"envelope",7500000), parsed=JSON.parse(raw);
   preview=req.body.preview==="Y";
   if(parsed?.format===FORMAT){
    if(req.body.allow_missing==="Y")throw Error("National practice file cannot be used as a missing-staff replacement.");
    result=await connect(role,(conn,actor)=>importNationalBundle(conn,actor,db,raw,preview));
   }else {
   const envelope=verifyEnvelope(parsed,keys);
   if(envelope.kind==="ROSTER"){
    result=await importRoster(role,envelope,req.body.allow_missing==="Y",preview);
   }else{
    if(preview)throw Error("Preview is for snapshots; event submission has a durable inbox.");
    result=await mutate(role,"BEGIN "+workflow+".submit_event(:actor,:payload,:state); END;",{payload:{val:envelope.document,type:db.CLOB},state:outStr(20)});
   }
   }
  }else throw Error("Unknown authority action.");
  // Important: commit source/release/absence first, then attempt independent recovery.
  let recovery=automatic&&!preview?await tick():null;
  req.session.notice=action==='POST'&&req.body.setup==='Y'
   ?'Duty location ready. Its village is covered and a practice contact is waiting for supervisor approval.'
   :successMessage(action,result,preview,recovery);
  return res.redirect(303,"/");
 }catch(err){console.error("Authority action:",action,err.code||err.message);return dashboard(req,res,null,errorText(err),400);}
});
app.use((err,req,res,next)=>{console.error("Authority request rejected:",err.type||err.code||"error");res.status(400).send("Invalid or oversized authority request.");});
app.listen(port,"127.0.0.1",()=>{console.log("Local synthetic authority console: http://127.0.0.1:"+port);void tick();});
setInterval(()=>{void tick();},30000).unref();
