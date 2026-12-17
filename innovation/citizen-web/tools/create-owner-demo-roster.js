// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Create a fresh, signed synthetic roster for the owner's local Phase V screenshots.
// The HMAC key is read only from the ignored .env.authority and is never printed or written.
require("dotenv").config({path:require("node:path").join(__dirname,"../.env.authority")});
const crypto=require("node:crypto");
const fs=require("node:fs");
const path=require("node:path");
const {signEnvelope}=require("./feed-envelope");
const source="P5_ROSTER_LOCAL";
const state=process.argv[2]||"active";
if(!["active","all-suspended","one-active"].includes(state))throw Error("Choose state: active, all-suspended, or one-active.");
const keys=JSON.parse(process.env.ABANY_FEED_KEYS||"{}");
const key=keys[source];
if(typeof key!=="string"||Buffer.byteLength(key,"utf8")<32)throw Error("Configure the private P5_ROSTER_LOCAL key in .env.authority.");
const now=new Date();
const effective=now.toISOString().replace(/\.\d{3}Z$/,"+00:00");
const id="OWNER_"+now.toISOString().replace(/\D/g,"")+"_"+crypto.randomBytes(3).toString("hex").toUpperCase();
const officers=[{external_ref:"OWNER-A",public_alias:"SYNTHETIC OFFICER ALPHA",village_id:"village-11010102",status:state==="all-suspended"?"SUSPENDED":"ACTIVE"}];
if(state!=="one-active")officers.push({external_ref:"OWNER-B",public_alias:"SYNTHETIC OFFICER BETA",village_id:"village-11010102",status:state==="all-suspended"?"SUSPENDED":"ACTIVE"});
const document={source_code:source,document_id:id,effective_at:effective,officers};
const envelope=signEnvelope("ROSTER",Buffer.from(JSON.stringify(document),"utf8"),key);
const output=path.resolve(__dirname,"../../../screenshots/phase5_owner_roster_"+state+".signed.json");
fs.writeFileSync(output,JSON.stringify(envelope,null,2)+"\n",{encoding:"utf8",mode:0o600});
console.log("Created a fresh signed synthetic roster for P5_ROSTER_LOCAL: "+output);
