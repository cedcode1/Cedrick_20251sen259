// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
const {profileFor,formatPracticeNumber}=require("./fictional-profiles");
function timeMinutes(value){
 if(typeof value!=="string"||!/^(?:[01]\d|2[0-3]):[0-5]\d$/.test(value))throw Error("Choose a valid Kigali duty time.");
 const [h,m]=value.split(":").map(Number);return h*60+m;
}
function staffCard(x){
 const names={REPORTED_UNAVAILABLE:"Reported unavailable",NOT_ELIGIBLE:"Not eligible for duty",SCHEDULED:"Scheduled on duty",NOT_SCHEDULED_NOW:"Not scheduled now"};
 return {id:x.OFFICER_ID,name:profileFor(x.EXTERNAL_OFFICER_REF)?.name||x.PUBLIC_ALIAS,reference:x.EXTERNAL_OFFICER_REF,practiceNumber:formatPracticeNumber(x.EXTERNAL_OFFICER_REF),village:x.VILLAGE_NAME,state:x.DUTY_STATE,label:names[x.DUTY_STATE]||"Unknown status",held:!!x.REPORTED_UNAVAILABLE_AT,reason:x.REPORTED_UNAVAILABLE_REASON||"",official:x.ELIGIBILITY_STATUS};
}
module.exports={timeMinutes,staffCard};
