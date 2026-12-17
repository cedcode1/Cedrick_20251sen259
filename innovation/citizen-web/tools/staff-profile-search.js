// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
const {matchesStaff}=require("./fictional-profiles");
// The Oracle API retains its existing location and authorization checks. Search the
// returned cell records by presentation name before applying the requested page.
async function searchStaff(fetchPage,query,offset){
 const q=query.trim();
 if(!q){const page=await fetchPage(offset);return {...page,offset};}
 const matches=[];let start=0,total;
 do{
  const page=await fetchPage(start);
  if(total===undefined)total=page.total;
  if(!Number.isSafeInteger(total)||total<0||total>100000||(!page.rows.length&&start<total))
   throw Error("Staff search changed. Please retry.");
  matches.push(...page.rows.filter(row=>matchesStaff(row,q)));
  start+=100;
 }while(start<total);
 return {rows:matches.slice(offset,offset+100),total:matches.length,offset};
}
module.exports={searchStaff};