// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Separate synthetic external-source simulator. No database connection.
const fs=require("node:fs");
const {signEnvelope}=require("./feed-envelope");
const [kind,input,output]=process.argv.slice(2);
try {
 if(!kind||!input||!output||process.argv.length!==5)throw Error("Usage: node tools/sign-feed.js ROSTER|EVENT input.json signed-envelope.json");
 const st=fs.statSync(input);
 if(!st.isFile()||st.size>5000000)throw Error("Invalid or oversized source document. Maximum is 5 MB.");
 const envelope=signEnvelope(kind,fs.readFileSync(input),process.env.ABANY_FEED_SIGNING_KEY);
 fs.writeFileSync(output,JSON.stringify(envelope,null,2)+"\n",{flag:"wx",mode:0o600});
 console.log("Synthetic signed envelope created; no secret stored in file.");
}catch(err){console.error(err.message);process.exitCode=1;}
