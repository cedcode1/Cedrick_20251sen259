// IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO
"use strict";
// Real citizen HTTP security evidence; use running local site, not mocks.
const assert=require('node:assert/strict');
const root='http://127.0.0.1:'+(process.env.PORT||3000);
async function main(){
 const cookies=new Map();
 async function req(route,fields){
  const r=await fetch(root+route,{method:fields?'POST':'GET',redirect:'manual',
   headers:{Cookie:[...cookies].map(([k,v])=>k+'='+v).join('; '),...(fields?{'Content-Type':'application/x-www-form-urlencoded'}:{})},
   body:fields?new URLSearchParams(fields):undefined,signal:AbortSignal.timeout(30000)});
  for(const cookie of r.headers.getSetCookie()){const pair=cookie.split(';')[0],at=pair.indexOf('=');cookies.set(pair.slice(0,at),pair.slice(at+1));}
  return {status:r.status,body:await r.text()};
 }
 const home=await req('/');assert.equal(home.status,200);
 const csrf=home.body.match(/name="csrf" value="([^"]+)"/)?.[1];assert.ok(csrf,'Missing actual form token');
 const badLevel=await req('/location-options?level='+encodeURIComponent("district' OR '1'='1")+'&parent=province-umujyi-wa-kigali');
 assert.equal(badLevel.status,400);assert.ok(!/ORA-\d{5}|SELECT\s.+FROM/i.test(badLevel.body));
 const badKey=await req('/search',{csrf,search_level:'VILLAGE',search_key:"village-11010102' OR '1'='1",action:'search'});
 assert.equal(badKey.status,400);assert.ok(!/ORA-\d{5}/i.test(badKey.body));
 const valid=await req('/location-options?level=district&parent=province-umujyi-wa-kigali');
 assert.equal(valid.status,200);const rows=JSON.parse(valid.body);assert.equal(rows.length,3);
 console.log('Actual HTTP injection probes rejected; normal parameterized geography query still returns three Kigali districts.');
}
main().catch(err=>{console.error(err);process.exitCode=1;});
