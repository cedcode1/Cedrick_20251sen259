// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Create signed synthetic event envelopes for the owner's local Phase V screenshots.
// The HMAC key is read only from ignored .env.authority and is never printed or written.
require("dotenv").config({path:require("node:path").join(__dirname,"../.env.authority")});
const fs=require("node:fs");
const path=require("node:path");
const {signEnvelope}=require("./feed-envelope");
const source="P5_ROSTER_LOCAL";
const keys=JSON.parse(process.env.ABANY_FEED_KEYS||"{}");
const key=keys[source];
if(typeof key!=="string"||Buffer.byteLength(key,"utf8")<32)throw Error("Configure the private P5_ROSTER_LOCAL key in .env.authority.");
const now=new Date();
const stamp=d=>d.toISOString().replace(/\.\d{3}Z$/,"+00:00");
const eventId="OWNER_EVENT_"+now.toISOString().replace(/\D/g,"");
const events=[
 ["future",{source_code:source,event_id:eventId,external_ref:"OWNER-A",event_kind:"SUSPENDED",effective_at:stamp(new Date(now.getTime()+60*60*1000)),occurred_at:stamp(now)}],
 ["conflict",{source_code:source,event_id:eventId,external_ref:"OWNER-A",event_kind:"DISMISSED",effective_at:stamp(new Date(now.getTime()+60*60*1000)),occurred_at:stamp(now)}],
 ["stale",{source_code:source,event_id:eventId+"_STALE",external_ref:"OWNER-A",event_kind:"SUSPENDED",effective_at:stamp(new Date(now.getTime()-10*60*1000)),occurred_at:stamp(now)}]
];
const directory=path.resolve(__dirname,"../../../screenshots");
for(const [name,document] of events){
 const envelope=signEnvelope("EVENT",Buffer.from(JSON.stringify(document),"utf8"),key);
 fs.writeFileSync(path.join(directory,"phase5_owner_event_"+name+".signed.json"),JSON.stringify(envelope,null,2)+"\n",{encoding:"utf8",mode:0o600});
}
console.log("Created three signed synthetic event envelopes (future, conflict, stale); no signing key was printed or written.");
