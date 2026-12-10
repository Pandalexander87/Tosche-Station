(() => {
    const check = (ok, msg) => { if (!ok) throw Error(msg); };
    const p = initial();
    p.unlocked.push('warden'); p.squad = ['scout','warden'];
    p.ranks.scout = 20; p.ranks.warden = 20; p.cleared = 1;
    loadProfile(p);
    check(!startArena(2), 'Relay locked before blockade victory');
    function win() {
        for (let i=0; i<100 && battle.phase==='active'; i++) {
            const h=arenaHUD();
            check(takeTurn('basic', Number(h.enemies.at(-1).id.slice(1))), 'Valid targeted turn');
        }
        check(battle.phase==='won','Earned victory');
    }
    check(startArena(1),'Blockade'); win();
    check(arenaHUD().stageTwo,'Relay unlocked');
    loadProfile(JSON.parse(JSON.stringify(profile)));
    for(let i=0;i<2;i++) {
        const before=JSON.parse(JSON.stringify(profile));
        check(startArena(2),'Relay starts or repeats');
        check(battle.units.length===5 && arenaHUD().enemies.length===3,'Five units');
        check(takeTurn('basic',2).to==='e2','Third enemy target');
        win();
        check(profile.gear===before.gear+3 && profile.credits===before.credits+35 && profile.characterShards.saboteur===before.characterShards.saboteur+3,'Exact relay rewards');
        loadProfile(JSON.parse(JSON.stringify(profile)));
    }
    return true;
})()
