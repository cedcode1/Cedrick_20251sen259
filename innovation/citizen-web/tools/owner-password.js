// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
require("dotenv").config({path:require("node:path").join(__dirname,"../.env.authority"),quiet:true});
const vault=require("./operator-vault");
const action=process.argv[2];
try{
 if(action==="init"){const r=vault.initialize();console.log("Operator vault created. Next rotation:",r.nextRotation);}
 else if(action==="show"||action==="rotate"){
  if(!process.stdout.isTTY)throw Error("Use a private interactive terminal to display a password.");
  const v=vault.current(action==="rotate");
  console.log("Operator: P5_WORKFLOW_ADMIN\nCurrent password:",v.password,"\nNext rotation:",new Date(v.created+vault.WEEK).toISOString());
 }else throw Error("Choose init, show or rotate.");
}catch(e){console.error(e.message);process.exitCode=1;}
