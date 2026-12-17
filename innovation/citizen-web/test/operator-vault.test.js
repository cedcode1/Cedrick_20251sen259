// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
const test=require("node:test"),assert=require("node:assert/strict"),fs=require("node:fs"),os=require("node:os"),path=require("node:path");
test("operator vault rotates after seven days and rejects tampering",()=>{
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),"abany-vault-test-"));
 const savedDir=process.env.ABANY_OPERATOR_VAULT_DIR,savedKey=process.env.ABANY_OPERATOR_VAULT_KEY;
 process.env.ABANY_OPERATOR_VAULT_DIR=dir;delete process.env.ABANY_OPERATOR_VAULT_KEY;
 try{
  const v=require("../tools/operator-vault");v.initialize();
  const first=v.current();assert.equal(v.current(false,first.created+v.WEEK-1).version,first.version);
  const second=v.current(false,first.created+v.WEEK);assert.notEqual(second.version,first.version);assert.notEqual(second.password,first.password);
  assert.throws(()=>v.initialize());
  const file=path.join(dir,"credential.json"),data=JSON.parse(fs.readFileSync(file,"utf8"));data.tag=Buffer.alloc(16).toString("base64");fs.writeFileSync(file,JSON.stringify(data));
  assert.throws(()=>v.current());
 }finally{
  if(savedDir===undefined)delete process.env.ABANY_OPERATOR_VAULT_DIR;else process.env.ABANY_OPERATOR_VAULT_DIR=savedDir;
  if(savedKey===undefined)delete process.env.ABANY_OPERATOR_VAULT_KEY;else process.env.ABANY_OPERATOR_VAULT_KEY=savedKey;
  fs.rmSync(dir,{recursive:true,force:true});
 }
});
