// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Use the existing geography-only citizen grants; never broaden authority grants.
const db = require('oracledb');
const levels = {
 province:['province','province_id','province_name'],
 district:['district','district_id','district_name','province_id'],
 sector:['sector','sector_id','sector_name','district_id'],
 cell:['cell','cell_id','cell_name','sector_id'],
 village:['village','village_id','village_name','cell_id']
};
async function readPlaces(level, parent) {
 if (!Object.hasOwn(levels, level) || (level!=='province' && (typeof parent!=='string'||!parent||parent.length>100))) {
  throw Error('Choose a valid location.');
 }
 if(process.env.ABANY_DB_USER?.toUpperCase()!=='ABANY_WEB')throw Error('Geography reader must be ABANY_WEB.');
 const conn=await db.getConnection({user:'ABANY_WEB',password:process.env.ABANY_DB_PASSWORD,connectString:process.env.ABANY_DB_CONNECT});
 try {
  const [table,id,name,parentKey]=levels[level];
  const {rows}=await conn.execute(`SELECT ${id} AS ID, ${name} AS NAME FROM cedrick_admin.${table}`+
   (parentKey?` WHERE ${parentKey}=:parent`:'')+` ORDER BY ${name}, ${id}`,parentKey?{parent}:{},{outFormat:db.OUT_FORMAT_OBJECT});
  const counts=new Map();
  for(const row of rows)counts.set(row.NAME,(counts.get(row.NAME)||0)+1);
  return rows.map(row=>({...row,DISPLAY_NAME:counts.get(row.NAME)>1?`${row.NAME} (${row.ID})`:row.NAME}));
 }finally{await conn.close();}
}
async function describeVillages(ids) {
 if(!ids.length)return {};
 if(process.env.ABANY_DB_USER?.toUpperCase()!=='ABANY_WEB')throw Error('Geography reader must be ABANY_WEB.');
 const conn=await db.getConnection({user:'ABANY_WEB',password:process.env.ABANY_DB_PASSWORD,connectString:process.env.ABANY_DB_CONNECT});
 try {
  const binds=Object.fromEntries([...new Set(ids)].map((id,index)=>['v'+index,id]));
  const {rows}=await conn.execute(`SELECT v.village_id AS ID,v.village_name||' · '||c.cell_name||' · '||s.sector_name AS NAME
   FROM cedrick_admin.village v JOIN cedrick_admin.cell c ON c.cell_id=v.cell_id
   JOIN cedrick_admin.sector s ON s.sector_id=c.sector_id WHERE v.village_id IN (${Object.keys(binds).map(key=>':'+key).join(',')})`,binds,{outFormat:db.OUT_FORMAT_OBJECT});
  return Object.fromEntries(rows.map(row=>[row.ID,row.NAME]));
 }finally{await conn.close();}
}
module.exports={readPlaces,describeVillages};
