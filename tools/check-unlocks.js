// Checks the Roster Planner's unlock data for the mistakes that have slipped through before:
// units without an id, units listed twice, and unlocks that can't be marked as owned.
// Run from the repository root: node tools/check-unlocks.js
const fs=require('fs'),path=require('path'),vm=require('vm');
const html=fs.readFileSync(path.join(__dirname,'..','index.html'),'utf8');
const js=[...html.matchAll(/<script(?![^>]*src=)[^>]*>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n;\n');
// A stand-in for the page, so the site's own code can run without a browser
const el=()=>new Proxy(function(){},{get:(t,k)=>k===Symbol.toPrimitive?()=>'':k==='value'?'':el(),set:()=>true,apply:()=>el()});
const page={console:{log(){},warn(){},error(){}},localStorage:{getItem:()=>null,setItem(){},removeItem(){}},setTimeout(){},addEventListener(){},
  document:{getElementById:el,querySelector:el,querySelectorAll:()=>[],addEventListener(){},createElement:el,body:el()}};
page.window=page;
vm.createContext(page);
const targets=vm.runInContext(js+'\n;buildUnlockTargets().map(t=>({...t,unlockId:DEFID[t.unlockName]}))',page);
const problems=[];
const names=new Set();
for(const t of targets){
  if(names.has(t.unlockName))problems.push(`${t.name}: ${t.unlockName} is unlocked by more than one entry`);
  names.add(t.unlockName);
  if(!t.unlockId)problems.push(`${t.name}: no id for ${t.unlockName}, so owning it won't count`);
  const seen=new Set();
  for(const r of t.reqs){
    if(!r.defId)problems.push(`${t.name}: no id for ${r.name}`);
    else if(seen.has(r.defId))problems.push(`${t.name}: ${r.name} is listed twice`);
    seen.add(r.defId);
  }
}
console.log(problems.length?problems.join('\n'):`${targets.length} unlocks checked, no problems found`);
process.exit(problems.length?1:0);
