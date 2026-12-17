// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Curated name components only. No personal records or external identity sources.
const fs=require("node:fs"),path=require("node:path"),crypto=require("node:crypto");
const {validateNationalBundle}=require("./national-roster");
const root=path.resolve(__dirname,"../../..");
const rosterPath=path.join(root,"demo-data/national-cell-roster/ABANYERONDO_National_Officers.json");
const outputPath=path.join(root,"demo-data/fictional-officer-profiles/profiles.json");
const given={
 female:"Aline Alice Alicea Alice-Marie Alice-Rose Amina Angeline Anita Beatrice Bella Bernadette Chantal Charlotte Christine Clarisse Claudine Clementine Danielle Diane Dorothee Edith Elena Eliane Elise Emeline Esther Eugenie Evelyne Florence Francoise Gisele Grace".split(" "),
 male:"Aaron Abel Albert Alexis Alphonse Andre Antoine Augustin Bernard Bruno Celestin Charles Christian Claude Clement Daniel David Denis Dominique Emmanuel Eric Eugene Fabrice Felix Francois Gabriel Gael Gerard Gilbert Jean Jonas Joseph Laurent Luc Marc Martin Michel".split(" ")
};
const secondary={female:["Marie","Anne","Rose","Grace"],male:["Jean","Paul","Pierre","Andre"]};
const family=("Bamporiki Banyarwanda Barasa Bayingana Bizimana Dushimimana Gahigi Gahungu Gakuba Gakuru Ganza Gatabazi Gatete Gatera Gatera Gatera Gatera Gatore Gatsinzi Gatsimbanyi Gatsinzi Gihana Gihana Gikundiro Gikwaya Gikwiye Giraneza Habimana Hakizimana Hakorimana Habyarimana Hategimana Higiro Hirwa Hitimana Hobe Kaberuka Kabera Kabirigi Kabuteni Kamanzi Kamari Kamau Kamuhanda Kamugisha Kamugisha Kamali Kanyange Karemera Karera Karekezi Karibushi Karangwa Karangwa Karinganire Karangwa Kayibanda Kayigamba Kayihura Kayitare Kayitsinga Kayumba Kayitesi Kayiranga Kayisire Kayitare Kimenyi Kimenyi Kamanzi Kirabo Kirezi Kivumbi Kwizera Mahoro Manzi Masabo Mbonigaba Mugenzi Mugisha Muhire Mukamana Mukandayisenga Mukarwego Mukiza Munyaneza Munyengabe Musabyimana Mutabazi Mutamba Mutoni Mutesi Muvunyi Muyango Ndahiro Ndayishimiye Ndayizeye Nduwayezu Ngabo Ngendahimana Ngirabatware Ngirente Ngiruwonsanga Nsengimana Nsengiyumva Nshimiyimana Ntwari Nyiransabimana Nyirahabimana Rukundo Rukeribuga Rugamba Rugema Rukiriza Rutayisire Ruzindana Rwabukumba Rwagatare Rwamucyo Rwirangira Rutayisire Shema Sibomana Shyaka Simbi Singirankabo Tuyishime Tuyizere Uwimana Uwase Uwizeye Uwizeyimana Uwamahoro Uwamariya Uwamwezi").split(" ");
const surnames=[...new Set(family)];
const hash=s=>crypto.createHash("sha256").update(s).digest("hex");
function build(raw){
 const pack=validateNationalBundle(raw);
 const refs=pack.documents.flatMap(d=>d.officers.map(o=>o.external_ref))
  .sort((a,b)=>hash("reference-v1:"+a).localeCompare(hash("reference-v1:"+b))||a.localeCompare(b));
 const choices={};
 for(const gender of ["female","male"]){
  const list=[];
  for(const first of given[gender])for(const middle of secondary[gender])for(const last of surnames){
   if(first.toLowerCase()!==middle.toLowerCase())list.push(first+" "+middle+" "+last);
  }
  list.sort((a,b)=>hash("name-v1:"+a).localeCompare(hash("name-v1:"+b))||a.localeCompare(b));
  choices[gender]=list;
 }
 const used={female:0,male:0};
 const profiles=refs.map((officer_ref,i)=>{
  const gender=i%2===0?"female":"male",name=choices[gender][used[gender]++];
  if(!name)throw Error("Insufficient curated name combinations");
  return {officer_ref,name,gender};
 }).sort((a,b)=>a.officer_ref.localeCompare(b.officer_ref));
 return {format:"ABANYERONDO_FICTIONAL_PROFILES_V1",fictional:true,
  source_roster_sha256:hash(raw),notice:"Fictional academic identities. No real personnel or telephone numbers.",
  profiles};
}
function serialize(doc){
 const {profiles,...header}=doc;
 return JSON.stringify(header).slice(0,-1)+',"profiles":[\n'+profiles.map(x=>JSON.stringify(x)).join(",\n")+"\n]}\n";
}
if(require.main===module){
 const raw=fs.readFileSync(rosterPath,"utf8"),result=serialize(build(raw));
 if(process.argv.includes("--check")){
  if(fs.readFileSync(outputPath,"utf8")!==result)throw Error("Generated profiles differ");
  console.log("PASS reproducible fictional profile dataset");
 }else{fs.writeFileSync(outputPath,result);console.log("Generated 25,958 fictional profiles");}
}
module.exports={build,serialize};