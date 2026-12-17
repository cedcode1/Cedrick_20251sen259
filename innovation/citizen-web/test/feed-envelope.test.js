// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
const test=require("node:test"),assert=require("node:assert/strict");
const {signEnvelope,verifyEnvelope}=require("../tools/feed-envelope");
const key="test-signing-key-".repeat(3),keys={P5_ROSTER_TEST:key};
const payload=Buffer.from(JSON.stringify({source_code:"P5_ROSTER_TEST",document_id:"v1",officers:[]}));
test("signed envelope preserves original exact document",()=>{
 const e=signEnvelope("ROSTER",payload,key);
 assert.equal(verifyEnvelope(e,keys).document,payload.toString());
});
test("tampered payload, swapped kind, source mismatch and unknown source fail closed",()=>{
 const e=signEnvelope("ROSTER",payload,key);
 assert.throws(()=>verifyEnvelope({...e,payload_b64:Buffer.from('{"source_code":"P5_ROSTER_TEST"}').toString("base64")},keys));
 assert.throws(()=>verifyEnvelope({...e,kind:"EVENT"},keys));
 assert.throws(()=>verifyEnvelope({...e,source_code:"P5_ROSTER_OTHER"},{P5_ROSTER_OTHER:key}));
 assert.throws(()=>verifyEnvelope(e,{}));
 assert.throws(()=>verifyEnvelope({...e,signature:"0".repeat(64)},keys));
});
test("reject unsafe source, short signing key, noncanonical envelope and oversized payload",()=>{
 assert.throws(()=>signEnvelope("ROSTER",Buffer.from('{"source_code":"REAL"}'),key));
 assert.throws(()=>signEnvelope("ROSTER",payload,"short"));
 const e=signEnvelope("ROSTER",payload,key);
 assert.throws(()=>verifyEnvelope({...e,extra:"bad"},keys));
 assert.throws(()=>signEnvelope("ROSTER",Buffer.alloc(1000001),key));
});
