// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
const sections=[...document.querySelectorAll(".page-section")],links=[...document.querySelectorAll(".navigation a")];
function showSection(){
 const id=location.hash.slice(1)||document.body.dataset.section||"availability";
 const selected=sections.find(x=>x.id===id)||sections[0];
 if(!selected)return;
 sections.forEach(x=>x.hidden=x!==selected);links.forEach(x=>{if(x.hash==="#"+selected.id)x.setAttribute("aria-current","page");else x.removeAttribute("aria-current");});
}
showSection();window.addEventListener("hashchange",showSection);
function showWorkerAlert(){const alert=document.getElementById("worker-alert"),status=document.getElementById("worker-status");if(alert&&status)alert.hidden=!status.textContent.includes("could not complete");}
showWorkerAlert();
const search=document.getElementById("staff-search"),results=document.getElementById("staff-results"),status=document.getElementById("search-status");
const dialog=document.getElementById("report-dialog"),report=document.getElementById("report-form");
let generation=0,searchVersion=0,offset=0,lastQuery=null,lastCellName="";
async function request(url,options){
 const r=await fetch(url,{credentials:"same-origin",...options});
 if(r.redirected)throw Error("Session expired. Refresh and sign in again.");
 const data=await r.json();if(!r.ok)throw Error(data.error||"The request could not be completed.");return data;
}
function make(tag,value,cls){const e=document.createElement(tag);if(value!==undefined)e.textContent=value;if(cls)e.className=cls;return e;}
function openReport(row){
 report.reset();report.elements.officer.value=String(row.id);report.elements.unavailable.value=row.held?"N":"Y";
 document.getElementById("report-title").textContent=row.held?"Restore availability":"Mark unavailable";
 document.getElementById("report-person").textContent=row.name+" · "+row.village;
 document.getElementById("report-explain").textContent=row.held?"This removes the availability hold only. Official eligibility and duty rules still apply.":"New citizen searches will exclude this officer. The system will look for an eligible replacement.";
 document.getElementById("report-error").hidden=true;dialog.showModal();report.elements.reason.focus();
}
function renderStaff(data){
 results.replaceChildren();if(!data.rows.length)results.append(make("p","No matching staff records in this cell.","empty"));
 for(const row of data.rows){
  const article=make("article",undefined,"staff-row operator-staff"),body=make("div",undefined,"row-name");
  const identity=make("div"),initials=row.name.split(/\s+/).slice(0,2).map(x=>x[0]||"").join("");
  identity.append(make("strong",row.name),make("p","Duty point · "+lastCellName));
  if(row.practiceNumber)identity.append(make("p","Phone · "+row.practiceNumber,"practice-phone"));
  body.append(make("span",initials,"avatar"),identity);
  const state=make("div",undefined,"state");state.append(make("span",row.label,"status "+(row.held?"warn":row.state==="SCHEDULED"?"":"neutral")));
  if(row.held&&row.reason)state.append(make("p",row.reason,"report-reason"));
  const button=make("button",row.held?"Restore availability":"Mark unavailable",row.held?"secondary small":"danger small");button.type="button";button.addEventListener("click",()=>openReport(row));
  article.append(body,state,button);results.append(article);
 }
 const pages=document.getElementById("staff-pages");pages.hidden=data.total<=100;
 document.getElementById("staff-prev").disabled=data.offset===0;document.getElementById("staff-next").disabled=data.offset+data.rows.length>=data.total;
 document.getElementById("staff-range").textContent=(data.total?data.offset+1:0)+"–"+(data.offset+data.rows.length)+" of "+data.total;
 status.textContent=data.total+" matching staff records.";
}
async function loadStaff(){
 if(!lastQuery)return;const version=++searchVersion;
 status.textContent="Finding staff…";
 try{const data=await request("/staff?"+new URLSearchParams({...lastQuery,offset:String(offset)}));if(version===searchVersion)renderStaff(data);}
 catch(e){if(version===searchVersion){status.textContent=e.message;results.replaceChildren();document.getElementById("staff-pages").hidden=true;}}
}
if(search){
 const fields=[...search.querySelectorAll("select")];
 fields.forEach((field,index)=>field.addEventListener("change",async()=>{
  const version=++generation;++searchVersion;lastQuery=null;results.replaceChildren(make("p","Choose a cell and select Find officers.","empty"));document.getElementById("staff-pages").hidden=true;
  for(let i=index+1;i<fields.length;i++){fields[i].replaceChildren(new Option("Choose "+fields[i-1].dataset.level+" first",""));fields[i].disabled=true;}
  if(index===fields.length-1||!field.value){status.textContent="";return;}
  const next=fields[index+1];status.textContent="Loading "+next.dataset.level+" options…";
  try{const rows=await request("/places?"+new URLSearchParams({level:next.dataset.level,parent:field.value}));if(version!==generation)return;next.replaceChildren(new Option("Choose "+next.dataset.level,""),...rows.map(x=>new Option(x.DISPLAY_NAME,x.ID)));next.disabled=false;status.textContent="";}
  catch(e){if(version===generation)status.textContent=e.message+" Select the location again to retry.";}
 }));
 search.addEventListener("submit",e=>{e.preventDefault();if(!search.elements.cell.value){status.textContent="Choose a cell first.";return;}offset=0;lastCellName=search.elements.cell.selectedOptions[0].textContent;lastQuery={cell:search.elements.cell.value,q:search.elements.q.value.trim(),mode:search.elements.mode.value};void loadStaff();});
 document.getElementById("staff-prev").addEventListener("click",()=>{offset=Math.max(0,offset-100);void loadStaff();});
 document.getElementById("staff-next").addEventListener("click",()=>{offset+=100;void loadStaff();});
 document.getElementById("report-cancel").addEventListener("click",()=>dialog.close());
 report.addEventListener("submit",async e=>{
  e.preventDefault();const submit=report.querySelector("button[type=submit]"),error=document.getElementById("report-error");submit.disabled=true;error.hidden=true;
  try{
   const data=await request("/availability",{method:"POST",headers:{"Content-Type":"application/x-www-form-urlencoded"},body:new URLSearchParams(new FormData(report))});
   dialog.close();await loadStaff();status.textContent=data.message;void refreshSummary();
  }catch(e){error.textContent=e.message;error.hidden=false;}finally{submit.disabled=false;}
 });
}
async function refreshSummary(){
 if(!search||document.hidden)return;
 try{const x=await request("/summary");for(const k of ["staff","cells","listed","held"]){const el=document.querySelector('[data-stat="'+k+'"]');if(el)el.textContent=String(x[k]);}
 document.getElementById("stale-alert").hidden=!x.stale;document.getElementById("worker-status").textContent=x.workerStatus;showWorkerAlert();}
 catch(e){document.getElementById("worker-status").textContent=e.message;}
}
if(search)setInterval(()=>{void refreshSummary();},30000);
const file=document.getElementById("envelope-file"),hidden=document.getElementById("envelope"),feed=document.getElementById("feed-form");
if(file&&feed){
 const fileStatus=document.getElementById("file-status"),renew=document.getElementById("renew"),renewConfirm=document.getElementById("renew-confirm"),renewOptions=document.getElementById("renew-options"),missing=document.getElementById("missing-option"),preview=feed.querySelector('[name="preview"][value="Y"]');
 let version=0;
 renew.addEventListener("change",()=>{renewConfirm.required=renew.checked;});
 file.addEventListener("change",async()=>{
  const v=++version,f=file.files[0];hidden.value="";renew.checked=false;renewConfirm.checked=false;renewConfirm.required=false;renewOptions.hidden=true;missing.hidden=false;preview.disabled=false;
  if(!f){fileStatus.textContent="No file selected.";return;}if(f.size>7500000){file.value="";fileStatus.textContent="Choose a JSON file smaller than 7.5 MB.";return;}
  fileStatus.textContent="Reading file…";
  try{const raw=await f.text();if(v!==version)return;const doc=JSON.parse(raw),national=doc.format==="ABANYERONDO_SYNTHETIC_ROSTER_BUNDLE_V1";
   if(!national&&!["ROSTER","EVENT"].includes(doc.kind))throw Error("Wrong file type.");
   hidden.value=raw;renewOptions.hidden=!national;missing.hidden=national;if(national)feed.elements.allow_missing.checked=false;preview.disabled=doc.kind==="EVENT";
   fileStatus.textContent=f.name+(national?" · National practice staff file":" · Staff file ready");
  }catch(e){if(v===version){hidden.value="";file.value="";fileStatus.textContent="Choose the original practice JSON or a signed staff file.";}}
 });
 feed.addEventListener("submit",e=>{if(!hidden.value){e.preventDefault();fileStatus.textContent="Choose a readable staff file first.";return;}if(feed.dataset.submitting){e.preventDefault();return;}feed.dataset.submitting="yes";fileStatus.textContent="Processing staff records. Do not close this page.";feed.setAttribute("aria-busy","true");});
}
