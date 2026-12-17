// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Progressive navigation: without JavaScript every section remains reachable.
const sections=[...document.querySelectorAll('.page-section')];
const navigation=[...document.querySelectorAll('.navigation a')];
function showSection(id,focus=false){
 const selected=sections.find(section=>section.id===id)||sections[0];
 if(!selected)return;
 for(const section of sections)section.hidden=section!==selected;
 for(const link of navigation){
  if(link.hash==='#'+selected.id)link.setAttribute('aria-current','page');
  else link.removeAttribute('aria-current');
 }
 if(focus){const heading=selected.querySelector('h1');heading.tabIndex=-1;heading.focus();}
}
showSection(location.hash.slice(1)||document.body.dataset.section);
window.addEventListener('hashchange',()=>showSection(location.hash.slice(1),true));
const file=document.getElementById('envelope-file'),field=document.getElementById('envelope');
const locationLoaders=new Map();
const loginChoice=document.querySelector('.login-choice');
if(loginChoice){
 const tabs=[...loginChoice.querySelectorAll('[data-login-tab]')];
 const panels=tabs.map(tab=>document.getElementById(tab.getAttribute('aria-controls')));
 function selectLogin(index,focus=false){
  loginChoice.dataset.activeLogin=String(index);
  tabs.forEach((tab,i)=>{tab.setAttribute('aria-selected',String(i===index));tab.tabIndex=i===index?0:-1;panels[i].inert=i!==index;panels[i].setAttribute('aria-hidden',String(i!==index));});
  if(focus)tabs[index].focus();
 }
 tabs.forEach((tab,index)=>{
  tab.addEventListener('click',()=>selectLogin(index));
  tab.addEventListener('keydown',event=>{
   const next=event.key==='ArrowRight'?(index+1)%tabs.length:event.key==='ArrowLeft'?(index+tabs.length-1)%tabs.length:event.key==='Home'?0:event.key==='End'?tabs.length-1:null;
   if(next===null)return;event.preventDefault();selectLogin(next,true);
  });
 });
 loginChoice.classList.add('is-enhanced');
 selectLogin(document.body.dataset.loginRole==='admin'?1:0);
}
if(file&&field){
 const status=document.getElementById('file-status');
 const preview=document.querySelector('#feed-form [value="Y"][name="preview"]');
 let readVersion=0;
 file.addEventListener('change',async()=>{
  const version=++readVersion,f=file.files[0];field.value='';preview.disabled=false;
  if(!f){status.textContent='No file selected.';return;}
  if(f.size>7500000){status.textContent='This file is too large. Choose a file smaller than 7.5 MB.';file.value='';return;}
  status.textContent='Reading file…';
  try{
   const contents=await f.text();if(version!==readVersion)return;
   const envelope=JSON.parse(contents);
   const national=envelope.format==='ABANYERONDO_SYNTHETIC_ROSTER_BUNDLE_V1';
   if(!national&&!['ROSTER','EVENT'].includes(envelope.kind))throw Error('File type');
   if(national){const missing=document.querySelector('#feed-form [name="allow_missing"]');if(missing)missing.checked=false;}
   field.value=contents;
   preview.disabled=envelope.kind==='EVENT';
   status.textContent=f.name+(national?' · National practice roster: 25,958 synthetic staff. Preview or Save file.':envelope.kind==='EVENT'?' · Staff change ready. Choose Save file.':' · Staff list ready. Preview its impact before saving.');
  }catch{if(version!==readVersion)return;field.value='';file.value='';status.textContent='This file could not be read. Choose the original signed staff file.';}
 });
}
for(const picker of document.querySelectorAll('.village-picker')){
 const fields=[...picker.querySelectorAll('select')],status=picker.querySelector('.field-status'),retry=picker.querySelector('.location-retry');
 let version=0,lastParent;
 async function load(index){
  const requestVersion=++version;
  lastParent=index;retry.hidden=true;
  for(let i=index+1;i<fields.length;i++){
   fields[i].replaceChildren(new Option('Choose '+fields[i-1].dataset.level+' first',''));fields[i].disabled=true;
  }
  if(!fields[index].value||index===fields.length-1){status.textContent=fields.at(-1).value?'Village selected. You can save now.':'Choose each location in order.';return;}
  const next=fields[index+1];status.textContent='Loading '+next.dataset.level+' options…';
  try{
   const response=await fetch('/places?level='+next.dataset.level+'&parent='+encodeURIComponent(fields[index].value),{credentials:'same-origin'});
   if(!response.ok)throw Error('Location service');
   const rows=await response.json();if(requestVersion!==version)return;
   next.replaceChildren(new Option('Choose '+next.dataset.level,''),...rows.map(row=>new Option(row.DISPLAY_NAME,row.ID)));
   next.disabled=false;status.textContent=rows.length?'Choose '+next.dataset.level+' to continue.':'No locations found. Check the previous selection.';
  }catch{if(requestVersion!==version)return;status.textContent='Locations could not load. Check your connection and try again.';retry.hidden=false;}
 }
 fields.forEach((select,index)=>select.addEventListener('change',()=>void load(index)));
 retry.addEventListener('click',()=>void load(lastParent));
 locationLoaders.set(picker,load);
}
// Keep ordinary form entries after a rejected action, without retaining passwords or file contents.
async function restoreRejectedForm(){
 const retry=JSON.parse(document.body.dataset.retry||'null');if(!retry)return;
 const form=[...document.forms].find(form=>{
  const actions=[...form.querySelectorAll('[name="action"]')].map(field=>field.value);
  const reference=form.querySelector('input[type="hidden"][name="a"]');
  return actions.includes(retry.action)&&(!reference||reference.value===retry.a);
 });
 if(!form)return;
 for(const [name,value] of Object.entries(retry)){
  const field=form.elements.namedItem(name);
  if(field&&field.tagName&&!field.closest('.village-picker')&&field.type!=='hidden'&&field.type!=='submit')field.value=value;
 }
 const picker=form.querySelector('.village-picker');
 if(picker){const fields=[...picker.querySelectorAll('select')];
  for(let index=0;index<fields.length;index++){
   const value=retry[fields[index].name];if(!value)break;
   fields[index].value=value;if(!fields[index].value)break;
   await locationLoaders.get(picker)(index);
  }
 }
 for(let parent=form.parentElement;parent;parent=parent.parentElement)if(parent.tagName==='DETAILS')parent.open=true;
}
void restoreRejectedForm();
for(const form of document.querySelectorAll('form'))form.addEventListener('submit',event=>{
 const village=form.querySelector('[data-level="village"]');
 if(village&&!village.value){event.preventDefault();form.querySelector('.field-status').textContent='Choose the full location down to a village before saving.';form.querySelector('.village-picker select:not(:disabled):invalid')?.focus();return;}
 if(form.id==='feed-form'&&!field.value){event.preventDefault();document.getElementById('file-status').textContent='Choose a readable signed staff file first.';file.focus();return;}
 const confirmation=event.submitter?.dataset.confirm;
 if(confirmation&&!window.confirm(confirmation)){event.preventDefault();return;}
 if(form.dataset.submitting){event.preventDefault();return;}
 form.dataset.submitting='yes';form.setAttribute('aria-busy','true');
});
window.addEventListener('pageshow',()=>{for(const form of document.forms){delete form.dataset.submitting;form.removeAttribute('aria-busy');}});
