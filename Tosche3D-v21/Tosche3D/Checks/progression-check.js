(() => {
 const check=(x,m)=>{if(!x)throw Error(m)};
 loadProfile(null);
 check(!nativeUpgrade('scout')&&!nativeUpgrade('warden'),'no free upgrades');
 for(let i=0;i<5;i++){
  check(startArena(0),'repeat'); check(!nativeUpgrade('scout'),'no midbattle upgrade');
  while(battle.phase==='active') takeTurn('basic',0);
  check(battle.phase==='won','training victory');
 }
 check(useWarden(true),'recruit');
 check(nativeUpgrade('scout'),'earned upgrade');
 check(profile.gear===2&&profile.credits===40&&profile.ranks.scout===1,'exact cost');
 check(!nativeUpgrade('warden'),'insufficient gear');
 loadProfile(JSON.parse(JSON.stringify(profile)));
 check(profile.ranks.scout===1&&profile.gear===2,'reload');
 check(startArena(1),'blockade');
 check(battle.units.find(u=>u.id==='scout').attack===28,'upgrade affects combat');
 return true;
})()
