(() => {
    function check(ok, msg) { if (!ok) throw Error(msg); }
    loadProfile(null);
    check(!retreatArena(), 'No battle');
    const before = JSON.stringify(profile);
    for (let i=1;i<=25;i++) {
        check(startArena(0), 'Unlimited start');
        check(takeTurn('basic',0), 'Action before retreat');
        check(retreatArena(), 'Retreat active battle');
        check(!arenaHUD().active && arenaHUD().title.includes('Retreated'), 'Retreat HUD');
        check(!retreatArena() && takeTurn('basic',0)===null, 'Terminal state');
        check(profile.attempts===i, 'Attempt count');
        const saved=JSON.parse(JSON.stringify(profile));
        saved.attempts=0;
        check(JSON.stringify(saved)===before, 'No reward or resource change');
        loadProfile(profile);
    }
    check(startArena(0), 'Retry after reload');
    for(let i=0;i<100 && battle.phase==='active';i++) takeTurn(arenaHUD().canSpecial?'special':'basic',0);
    check(battle.phase==='won' && profile.wins===1 && profile.gear>0, 'Earned victory after retreats');
    check(!retreatArena(), 'Cannot undo victory');
    return true;
})()
