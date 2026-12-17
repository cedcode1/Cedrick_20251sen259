// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
const fs=require("node:fs"),path=require("node:path"),os=require("node:os"),crypto=require("node:crypto");
const {execFileSync}=require("node:child_process");
const WEEK=7*24*60*60*1000;
function location(){return path.resolve(process.env.ABANY_OPERATOR_VAULT_DIR||path.join(os.homedir(),".abanyerondo-operator"));}
function protect(dir){
 if(process.platform==="win32"){
  const user=execFileSync("whoami.exe",{encoding:"utf8"}).trim();
  execFileSync("icacls.exe",[dir,"/inheritance:r","/grant:r",user+":(OI)(CI)F","*S-1-5-18:(OI)(CI)F"],{stdio:"pipe"});
 }else fs.chmodSync(dir,0o700);
}
function key(dir){
 const raw=process.env.ABANY_OPERATOR_VAULT_KEY?Buffer.from(process.env.ABANY_OPERATOR_VAULT_KEY,"base64"):fs.readFileSync(path.join(dir,"key"));
 if(raw.length!==32)throw Error("Invalid operator vault key.");
 return raw;
}
function read(dir){
 const data=JSON.parse(fs.readFileSync(path.join(dir,"credential.json"),"utf8"));
 const d=crypto.createDecipheriv("aes-256-gcm",key(dir),Buffer.from(data.iv,"base64"));
 d.setAuthTag(Buffer.from(data.tag,"base64"));
 const value=JSON.parse(Buffer.concat([d.update(Buffer.from(data.data,"base64")),d.final()]).toString("utf8"));
 if(typeof value.password!=="string"||value.password.length<32||!Number.isSafeInteger(value.created)||!value.version)throw Error("Invalid operator vault.");
 return value;
}
function write(dir,value){
 const iv=crypto.randomBytes(12),c=crypto.createCipheriv("aes-256-gcm",key(dir),iv);
 const data=Buffer.concat([c.update(JSON.stringify(value),"utf8"),c.final()]);
 const tmp=path.join(dir,"credential-"+crypto.randomUUID()+".tmp");
 try{
  fs.writeFileSync(tmp,JSON.stringify({iv:iv.toString("base64"),tag:c.getAuthTag().toString("base64"),data:data.toString("base64")}),{mode:0o600,flag:"wx"});
  fs.renameSync(tmp,path.join(dir,"credential.json"));
 }finally{if(fs.existsSync(tmp))fs.unlinkSync(tmp);}
}
function fresh(now){return {password:crypto.randomBytes(24).toString("base64url"),created:now,version:crypto.randomUUID()};}
function locked(dir,fn){
 const lock=path.join(dir,"rotation.lock");
 try{fs.mkdirSync(lock,{mode:0o700});}catch(e){if(e.code==="EEXIST")throw Error("Operator vault is busy. Retry shortly.");throw e;}
 try{return fn();}finally{fs.rmdirSync(lock);}
}
function initialize(){
 const dir=location();fs.mkdirSync(dir,{recursive:true,mode:0o700});protect(dir);
 return locked(dir,()=>{
  if(fs.existsSync(path.join(dir,"credential.json")))throw Error("Operator vault already exists.");
  if(!process.env.ABANY_OPERATOR_VAULT_KEY&&!fs.existsSync(path.join(dir,"key")))fs.writeFileSync(path.join(dir,"key"),crypto.randomBytes(32),{mode:0o600,flag:"wx"});
  const value=fresh(Date.now());write(dir,value);
  return {nextRotation:new Date(value.created+WEEK).toISOString()};
 });
}
function current(force=false,now=Date.now()){
 const dir=location();let value=read(dir);
 if(force||now-value.created>=WEEK){
  value=locked(dir,()=>{
   const previous=read(dir);
   if(!force&&now-previous.created<WEEK)return previous;
   const next=fresh(now);write(dir,next);return next;
  });
 }
 return value;
}
module.exports={WEEK,location,initialize,current};
