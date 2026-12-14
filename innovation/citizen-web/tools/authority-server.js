"use strict";
// Separate LOOPBACK academic authority UI. Never run the citizen app as an authority user.
const path=require("node:path");
require("dotenv").config({path:process.env.ABANY_AUTH_ENV_FILE||path.join(__dirname,"../.env.authority")});
const crypto=require("node:crypto");
const fs=require("node:fs");
const express=require("express");
const cookieSession=require("cookie-session");
const handlebars=require("handlebars");
const db=require("oracledb");
const {verifyEnvelope,keyOK,sourceOK}=require("./feed-envelope");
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
db.outFormat=db.OUT_FORMAT_OBJECT;
app.disable("x-powered-by");
app.use((req,res,next)=>{
  if(!["127.0.0.1:"+port,"localhost:"+port].includes(req.headers.host))return res.status(403).send("Local authority host required.");
  res.set({"Cache-Control":"no-store","X-Content-Type-Options":"nosniff","Referrer-Policy":"no-referrer","Content-Security-Policy":"default-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'; script-src 'self'; style-src 'self'"});
  next();
});
app.use(express.urlencoded({extended:false,limit:"2mb",parameterLimit:20}));
app.use(cookieSession({name:"abany_authority",keys:[env.ABANY_AUTH_SESSION_SECRET],sameSite:"strict",httpOnly:true,maxAge:2*60*60*1000}));
app.use("/assets",express.static(path.join(__dirname,"authority-assets"),{index:false,maxAge:0}));
function csrf(req){if(!req.session.csrf)req.session.csrf=crypto.randomBytes(32).toString("hex");return req.session.csrf;}
function secretEqual(a,b){return typeof a==="string"&&crypto.timingSafeEqual(crypto.createHash("sha256").update(a).digest(),crypto.createHash("sha256").update(b).digest());}
function authenticated(req){return Object.hasOwn(roles,req.session?.role||"")&&Number.isFinite(req.session.issued)&&Date.now()-req.session.issued<2*60*60*1000;}
function validCsrf(req){return typeof req.body?.csrf==="string"&&req.session?.csrf&&secretEqual(req.body.csrf,req.session.csrf);}
function requireAuth(req,res,next){if(!authenticated(req))return res.redirect(303,"/");if(req.method==="POST"&&!validCsrf(req))return res.status(403).send("Invalid form token.");next();}
let authFailures=0, blockedUntil=0, workerBusy=false, workerStatus="Not yet run";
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
async function tick(){
 if(workerBusy)return {pending:true};
 workerBusy=true;
 try{
  // Due authoritative events commit first; a recovery error cannot restore an invalid duty.
  const due=await mutate("admin","BEGIN "+workflow+".apply_due(:actor,:n); END;",{n:outNum()});
  const result=await mutate("admin","BEGIN "+workflow+".reconcile(:actor,:shift,:created,:uncovered); END;",{shift:null,created:outNum(),uncovered:outNum()});
  workerStatus="Last completed "+new Date().toISOString()+"; due="+due.n+"; proposed="+result.created+"; uncovered="+result.uncovered;
  return result;
 }catch(err){workerStatus="Recovery pending: "+new Date().toISOString();console.error("Authority worker:",err.code||err.message);return {pending:true};}
 finally{workerBusy=false;}
}
function scalar(req,name,max=400){const x=req.body?.[name];if(typeof x!=="string"||!x.trim()||x.length>max)throw Error("Invalid "+name+".");return x.trim();}
function optional(req,name,max=400){return req.body?.[name]===undefined||req.body[name]===""?null:scalar(req,name,max);}
function positive(x){if(!/^[0-9]{1,12}$/.test(x)||Number(x)<1)throw Error("Positive numeric ID required.");return Number(x);}
function errorText(err){return err.errorNum>=20000&&err.errorNum<=20999?"Oracle rejected the operation ("+err.errorNum+"). Review input and the owner log.":"Operation rejected or unavailable. Review input and the owner log.";}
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
    const headers=rows.length?Object.keys(rows[0]):[];
    out.push({kind,headers,rows:rows.map(row=>headers.map(k=>row[k] instanceof Date?row[k].toISOString():row[k]))});
   }
   return out;
  });
  res.status(status).send(template({csrf:csrf(req),loggedIn:true,isAdmin:role==="admin",role,notice,error,reports:data,workerStatus}));
 }catch(err){console.error("Dashboard:",err.code||err.message);res.status(503).send(template({csrf:csrf(req),loggedIn:true,isAdmin:role==="admin",role,error:"Authority database unavailable. Citizen availability must remain fail-closed.",workerStatus}));}
}
app.get("/",async(req,res)=>{if(!authenticated(req))return res.send(template({csrf:csrf(req),login:true}));const notice=req.session.notice;delete req.session.notice;return dashboard(req,res,notice,null);});
app.post("/login",(req,res)=>{
 if(!validCsrf(req))return res.status(403).send("Invalid form token.");
 if(Date.now()<blockedUntil)return res.status(429).send("Too many failed login attempts. Retry later.");
 const role=req.body.role;
 if(typeof role!=="string"||!Object.hasOwn(roles,role)||!secretEqual(req.body.password,roles[role].password)){
  if(++authFailures>=5){blockedUntil=Date.now()+60000;authFailures=0;}
  return res.status(401).send(template({csrf:csrf(req),login:true,error:"Invalid local authority credentials."}));
 }
 authFailures=0;req.session={role,issued:Date.now(),csrf:crypto.randomBytes(32).toString("hex")};return res.redirect(303,"/");
});
app.post("/logout",requireAuth,(req,res)=>{req.session=null;res.redirect(303,"/");});
app.post("/action",requireAuth,async(req,res)=>{
 const role=req.session.role; let action,result={},preview=false,automatic=true;
 try{
  action=scalar(req,"action",40);
  if((dutyActions.has(action)||action==='CONTACT_APPROVE')&&role!=="supervisor")return res.status(403).send("Supervisor decision required.");
  if(adminConfig.has(action)||commonConfig.has(action)){
   if(adminConfig.has(action)&&role!=="admin")return res.status(403).send("Administrator action required.");
   result=await mutate(role,"BEGIN "+workflow+".configure(:actor,:action,:a,:b,:result,:reason); END;",{action,a:scalar(req,"a"),b:optional(req,"b"),result:outNum(),reason:optional(req,"reason")});
  }else if(action==="SHIFT"){
   result=await mutate(role,"BEGIN "+workflow+".create_shift(:actor,:a,:b,:result); END;",{a:scalar(req,"a",40),b:scalar(req,"b",40),result:outNum()});
   automatic=false;
  }else if(dutyActions.has(action)){
   result=await mutate(role,"BEGIN "+workflow+".duty_action(:actor,:action,:assignment,:value,:reason,:result); END;",{action,assignment:positive(scalar(req,"a",12)),value:optional(req,"b"),reason:optional(req,"reason"),result:outNum()});
  }else if(action==="RECONCILE"){
   result=await mutate(role,"BEGIN "+workflow+".reconcile(:actor,:shift,:created,:uncovered); END;",{shift:optional(req,"a",12)?positive(req.body.a):null,created:outNum(),uncovered:outNum()});
   automatic=false;
  }else if(action==="FEED"){
   if(role!=="admin")return res.status(403).send("Administrator action required.");
   const envelope=verifyEnvelope(JSON.parse(scalar(req,"envelope",1500000)),keys);
   preview=req.body.preview==="Y";
   if(envelope.kind==="ROSTER"){
    result=await mutate(role,"BEGIN "+workflow+".import_roster(:actor,:payload,:allow_missing,:preview,:created,:updated,:absent,:replay); END;",{
     payload:{val:envelope.document,type:db.CLOB},allow_missing:req.body.allow_missing==="Y"?"Y":"N",preview:preview?"Y":"N",created:outNum(),updated:outNum(),absent:outNum(),replay:outStr(1)},preview);
   }else{
    if(preview)throw Error("Preview is for snapshots; event submission has a durable inbox.");
    result=await mutate(role,"BEGIN "+workflow+".submit_event(:actor,:payload,:state); END;",{payload:{val:envelope.document,type:db.CLOB},state:outStr(20)});
   }
  }else throw Error("Unknown authority action.");
  // Important: commit source/release/absence first, then attempt independent recovery.
  let recovery=automatic&&!preview?await tick():null;
  const summary=Object.entries(result).map(([k,v])=>k+"="+(v??"none")).join("; ");
  req.session.notice=(preview?"Preview rolled back, nothing committed. ":"Operation recorded. ")+summary+
   (recovery?.pending?" Recovery pending; worker will retry.":recovery?" Recovery: "+recovery.created+" proposed, "+recovery.uncovered+" uncovered.":"");
  return res.redirect(303,"/");
 }catch(err){console.error("Authority action:",action,err.code||err.message);return dashboard(req,res,null,errorText(err),400);}
});
app.use((err,req,res,next)=>{console.error("Authority request rejected:",err.type||err.code||"error");res.status(400).send("Invalid or oversized authority request.");});
app.listen(port,"127.0.0.1",()=>{console.log("Local synthetic authority console: http://127.0.0.1:"+port);void tick();});
setInterval(()=>{void tick();},30000).unref();
