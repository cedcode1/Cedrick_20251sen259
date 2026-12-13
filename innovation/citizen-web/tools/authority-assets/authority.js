"use strict";
const file=document.getElementById("envelope-file"), field=document.getElementById("envelope");
if(file&&field)file.addEventListener("change",async()=>{
 const f=file.files[0];if(!f)return;
 if(f.size>1500000){field.value="";file.value="";alert("Signed envelope is too large.");return;}
 try{field.value=await f.text();}catch{field.value="";alert("Could not read envelope.");}
});
