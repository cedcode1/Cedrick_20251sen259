"use strict";
const fs=require("node:fs"),path=require("node:path"),crypto=require("node:crypto");
const {validateNationalBundle,TOTAL}=require("./national-roster");
const root=path.resolve(__dirname,"../../..");
const PROFILE_SHA256="109075f3a1c15bacb8ca84d49fa22cf4342aa2ef95cf3f42385f6e6b6c65f8b6";
const MASKED_TEST_CHANNEL="+250 7XX XXX XXX";
function validateProfiles(doc,refs,rosterHash){
 if(!doc||doc.format!=="ABANYERONDO_FICTIONAL_PROFILES_V1"||doc.fictional!==true||
    doc.source_roster_sha256!==rosterHash||!Array.isArray(doc.profiles)||doc.profiles.length!==refs.size)
  throw Error("Invalid fictional profile dataset");
 const map=new Map(),names=new Set();
 for(const p of doc.profiles){
  if(!p||Object.keys(p).sort().join(",")!=="gender,name,officer_ref"||
     !refs.has(p.officer_ref)||map.has(p.officer_ref)||!["female","male"].includes(p.gender)||
     typeof p.name!=="string"||!/^[A-Za-z][A-Za-z-]+(?: [A-Za-z][A-Za-z-]+){2}$/.test(p.name)||names.has(p.name))
   throw Error("Invalid, duplicate or unknown fictional profile");
  map.set(p.officer_ref,Object.freeze({...p}));names.add(p.name);
 }
 for(const ref of refs)if(!map.has(ref))throw Error("Missing fictional profile");
 return map;
}
function load(){
 const raw=fs.readFileSync(path.join(root,"demo-data/national-cell-roster/ABANYERONDO_National_Officers.json"),"utf8");
 const roster=validateNationalBundle(raw),refs=new Set(roster.documents.flatMap(d=>d.officers.map(o=>o.external_ref)));
 const bytes=fs.readFileSync(path.join(root,"demo-data/fictional-officer-profiles/profiles.json"));
 if(refs.size!==TOTAL||crypto.createHash("sha256").update(bytes).digest("hex")!==PROFILE_SHA256)
  throw Error("Fictional profile integrity check failed");
 return validateProfiles(JSON.parse(bytes.toString("utf8")),refs,crypto.createHash("sha256").update(raw).digest("hex"));
}
const profiles=load();
function profileFor(ref){return profiles.get(ref)||null;}
function displayAliases(aliases){
 if(typeof aliases!=="string"||!aliases)return aliases;
 return aliases.split(", ").map(alias=>{
  const match=/^SYNTHETIC (NAT26-\d{8}-\d{2})$/.exec(alias);
  return match&&profileFor(match[1])?profileFor(match[1]).name:alias;
 }).join(", ");
}
function displayChannel(value,aliases){
 // Only replace the known non-callable practice marker on a mapped synthetic result.
 return value==="NOT-A-REAL-NUMBER"&&typeof aliases==="string"&&
  aliases.split(", ").some(a=>{const m=/^SYNTHETIC (NAT26-\d{8}-\d{2})$/.exec(a);return m&&profileFor(m[1]);})
  ?MASKED_TEST_CHANNEL:value;
}
function matchesStaff(card,query){
 const q=String(query||"").trim().toLocaleLowerCase("en");
 return !q||[card.name,card.reference].some(x=>String(x||"").toLocaleLowerCase("en").includes(q));
}
module.exports={profileFor,displayAliases,displayChannel,matchesStaff,validateProfiles,MASKED_TEST_CHANNEL,PROFILE_SHA256};