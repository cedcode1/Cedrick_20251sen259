"use strict";
const test=require("node:test"),assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path"),hbs=require("handlebars");
const {timeMinutes,staffCard}=require("../tools/operator-presenter");
test("valid Kigali duty times and meaningful availability labels",()=>{
 assert.equal(timeMinutes("06:00"),360);assert.equal(timeMinutes("14:00"),840);assert.throws(()=>timeMinutes("24:30"));
 const row={OFFICER_ID:1,PUBLIC_ALIAS:"SYNTHETIC A",EXTERNAL_OFFICER_REF:"A",VILLAGE_NAME:"Demo",DUTY_STATE:"SCHEDULED"};
 assert.equal(staffCard(row).label,"Scheduled on duty");assert.equal(staffCard({...row,DUTY_STATE:"REPORTED_UNAVAILABLE",REPORTED_UNAVAILABLE_AT:new Date()}).held,true);
});
test("one login, ordinary tasks, no routine attendance controls",()=>{
 hbs.registerPartial("token",'<input type="hidden" name="csrf" value="{{@root.csrf}}">');
 const tpl=hbs.compile(fs.readFileSync(path.join(__dirname,"../tools/operator.hbs"),"utf8"));
 const login=tpl({login:true,csrf:"x"});assert.equal((login.match(/type="password"/g)||[]).length,1);assert.doesNotMatch(login,/supervisor password|Choose your job/);
 const page=tpl({loggedIn:true,stats:{enabled:false,morning:"06:00",evening:"14:00",end:"22:00"},provinces:[{ID:"p",NAME:"Province"}]});
 assert.match(page,/Find officers/);assert.match(page,/Start automatic scheduling/);assert.match(page,/Save file/);assert.doesNotMatch(page,/Mark present|Approve duty|Confirm attendance|name="role"/);
});
