(() => {
    function check(test, message) {
        if (!test) throw Error(message);
    }
    function win() {
        for (let i = 0; i < 100 && battle.phase === 'active'; i++) {
            const hud = arenaHUD();
            const skill = hud.canSpecial && hud.special === 'Expose' ? 'special' : 'basic';
            const slot = Number(hud.enemies[0].id.slice(1));
            check(takeTurn(skill, slot), 'Legal action must advance the battle');
        }
        check(battle.phase === 'won', 'Encounter must finish with earned rewards');
    }
    loadProfile(null);
    check(!startArena(1) && !useWarden(true), 'New profile gates');
    for (let n = 1; n <= 5; n++) {
        check(startArena(0), 'Start training');
        check(!useWarden(true) && !startArena(0), 'No mid-fight roster switch or reset');
        win();
        check(profile.characterShards.warden === n && profile.wins === n, 'Earn rewards once');
        check(takeTurn('basic', 0) === null, 'No rewards after result');
        if (n < 5) check(!canRecruitWarden() && !useWarden(true), 'Wait for fifth shard');
    }
    check(canRecruitWarden() && useWarden(true), 'Recruit with five earned shards');
    check(profile.characterShards.warden === 0 && profile.squad.join() === 'scout,warden', 'Recruit cost and squad');
    check(useWarden(true) && profile.characterShards.warden === 0, 'No double charge');
    const checkpoint = JSON.parse(JSON.stringify(profile));
    loadProfile(checkpoint);
    check(arenaHUDOnStart(), 'Reload must retain squad and unlock stage');
    function arenaHUDOnStart() {
        return rosterAvailable() && startArena(1) && arenaHUD().enemies.length === 2;
    }
    check(battle.units.length === 4 && arenaHUD().joined, 'Two allies and two enemies');
    check(battle.actor === 'scout' && takeTurn('special', 1).to === 'e1', 'Choose second enemy');
    check(battle.actor === 'warden', 'Warden gets a turn');
    const guard = takeTurn('special', 0);
    check(guard.guard && guard.to === 'warden', 'Guard protects Warden');
    check(battle.log.some(line => line.includes('hits Iron Warden for')), 'Guard draws enemy fire');
    win();
    check(profile.wins === 6 && profile.credits === 70 && profile.characterShards.medic === 2, 'Blockade rewards');
    check(useWarden(false), 'Bench Warden');
    check(startArena(0) && battle.units.length === 2, 'Solo replay');
    let old = initial();
    old.unlocked.push('warden', 'medic');
    old.squad = ['medic', 'scout', 'warden'];
    loadProfile(old);
    check(startArena(0) && battle.units.length === 3, 'Project supported units');
    win();
    check(profile.squad.join() === old.squad.join(), 'Preserve additional saved roster slots');
    loadProfile(checkpoint);
    check(startArena(1), 'Prepare full formation for native scene check');
    return true;
})()
