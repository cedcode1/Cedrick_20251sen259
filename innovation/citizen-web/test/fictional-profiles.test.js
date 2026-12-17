// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
const test=require("node:test"),assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path"),crypto=require("node:crypto");
const {profileFor,displayAliases,isPracticeContact,matchesStaff,validateProfiles,PROFILE_SHA256}=require("../tools/fictional-profiles");
const {staffCard}=require("../tools/operator-presenter");
const {searchStaff}=require("../tools/staff-profile-search");
const root=path.resolve(__dirname,"../../..");
test("all pinned profiles cover exactly the original unique references",()=>{
 const raw=fs.readFileSync(path.join(root,"demo-data/national-cell-roster/ABANYERONDO_National_Officers.json"));
 const roster=JSON.parse(raw),refs=new Set(roster.documents.flatMap(d=>d.officers.map(o=>o.external_ref)));
 const data=fs.readFileSync(path.join(root,"demo-data/fictional-officer-profiles/profiles.json"));
 assert.equal(crypto.createHash("sha256").update(data).digest("hex"),PROFILE_SHA256);
 const doc=JSON.parse(data),map=validateProfiles(doc,refs,crypto.createHash("sha256").update(raw).digest("hex"));
 assert.equal(map.size,25958);
 assert.equal(doc.profiles.filter(p=>p.gender==="female").length,12979);
 assert.equal(doc.profiles.filter(p=>p.gender==="male").length,12979);
 for(const ref of refs)assert.equal(profileFor(ref).name,map.get(ref).name);
 const bad=structuredClone(doc);bad.profiles[0].officer_ref=bad.profiles[1].officer_ref;
 assert.throws(()=>validateProfiles(bad,refs,doc.source_roster_sha256));
 bad.profiles[0].officer_ref="UNKNOWN";assert.throws(()=>validateProfiles(bad,refs,doc.source_roster_sha256));
 bad.profiles.pop();assert.throws(()=>validateProfiles(bad,refs,doc.source_roster_sha256));
});
test("citizen and operator use the same stable reference and non-callable channel",()=>{
 const sample=JSON.parse(fs.readFileSync(path.join(root,"demo-data/fictional-officer-profiles/profiles.json"))).profiles;
 const ref=sample[0].officer_ref,other=sample[1].officer_ref;
 const a=profileFor(ref),b=profileFor(other);assert(a&&b);assert.notEqual(a.name,b.name);
 const aliases="SYNTHETIC "+ref+", SYNTHETIC "+other;
 assert.equal(displayAliases(aliases),a.name+", "+b.name);
 assert.equal(isPracticeContact("NOT-A-REAL-NUMBER",aliases),true);
 assert.equal(isPracticeContact("OTHER","SYNTHETIC A"),false);
 assert.equal(displayAliases("SYNTHETIC A"),"SYNTHETIC A");
 const card=staffCard({OFFICER_ID:42,EXTERNAL_OFFICER_REF:ref,PUBLIC_ALIAS:"SYNTHETIC "+ref,DUTY_STATE:"SCHEDULED"});
 assert.equal(card.id,42);assert.equal(card.name,a.name);assert(matchesStaff(card,a.name.toLowerCase()));
});
test("name search filters the authorized cell before pagination",async()=>{
 const source=Array.from({length:205},(_,i)=>({id:i,name:i%2?"Alice Test Name":"Other Test Name",reference:String(i)}));
 const fetchPage=async offset=>({rows:source.slice(offset,offset+100),total:source.length});
 const result=await searchStaff(fetchPage,"alice",100);
 assert.equal(result.total,102);assert.deepEqual(result.rows.map(x=>x.id),[201,203]);
 await assert.rejects(searchStaff(async()=>({rows:[],total:1}),"alice",0));
});
test("practice results show readable public guidance without masked numbers",()=>{
 const hbs=require("handlebars"),tpl=hbs.compile(fs.readFileSync(path.join(__dirname,"../views/home.hbs"),"utf8"));
 const html=tpl({searchDone:true,hasPracticeContacts:true,contacts:[{practiceProfile:true,post:"Practice duty point",practicePeople:[{name:"Aline Marie Kirabo",number:"0704 178 093"}]}]});
 assert.match(html,/Aline Marie Kirabo/);assert.match(html,/Practice duty point/);
 assert.match(html,/National police enquiries/);assert.match(html,/Headquarters contact, separate from individual officers/);assert.match(html,/tel:\+250788311155/);
 assert.doesNotMatch(html,/7XX XXX XXX|NOT-A-REAL-NUMBER/);
});
test("citizen layout keeps emergency access visible",()=>{const tpl=require("handlebars").compile(fs.readFileSync(path.join(__dirname,"../views/layout.hbs"),"utf8"));assert.match(tpl({}),/tel:112/);});

test("academic phone mapping is unique, stable and non-callable",()=>{
 const {practiceNumber,formatPracticeNumber,practicePeople}=require("../tools/fictional-profiles");
 const doc=JSON.parse(fs.readFileSync(path.resolve(__dirname,"../../../demo-data/fictional-officer-profiles/profiles.json"),"utf8"));
 const numbers=doc.profiles.map(p=>practiceNumber(p.officer_ref));
 assert.equal(new Set(numbers).size,25958);
 assert(numbers.every(n=>/^070\d{7}$/.test(n)));
 assert.equal(practiceNumber("unknown"),null);
 const ref=doc.profiles[0].officer_ref;
 assert.deepEqual(practicePeople("SYNTHETIC "+ref),[{name:doc.profiles[0].name,number:formatPracticeNumber(ref)}]);
 const tpl=require("handlebars").compile(fs.readFileSync(path.join(__dirname,"../views/home.hbs"),"utf8"));
 const html=tpl({searchDone:true,contacts:[{practiceProfile:true,post:"Duty point",practicePeople:practicePeople("SYNTHETIC "+ref)}]});
 assert(html.includes(formatPracticeNumber(ref)));assert.match(html,/<span>Phone<\/span>/);assert(!html.includes('tel:'+practiceNumber(ref)));
});
