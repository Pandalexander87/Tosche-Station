(() => {
 const check=(x,m)=>{if(!x)throw Error(m)};
 const p=initial(); p.unlocked.push('warden'); p.gear=100; p.credits=100; p.ranks.scout=5; p.ranks.warden=15;
 loadProfile(p);
 let h=progressionHUD(); let [s,w]=h.heroes;
 check(s.cost===4 && s.creditCost===10 && s.component==='circuit' && s.componentCost===1 && !s.enabled,'scout requirements');
 check(w.component==='plate' && w.componentCost===1 && w.alloyCost===2 && !w.enabled,'warden requirements');
 profile.components.circuit=1; profile.components.plate=1; profile.alloy=2;
 h=progressionHUD(); check(h.heroes.every(x=>x.enabled),'funded requirements');
 check(nativeUpgrade('warden'),'purchase'); h=progressionHUD();
 check(h.components.plate===0 && h.alloy===0 && h.credits===90 && !h.heroes[1].enabled,'balances and rejection');
 profile.ranks.scout=20; check(!progressionHUD().heroes[0].enabled,'max rank');
 return true;
})()
