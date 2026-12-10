// Native arena adapter. combat.js owns the battle rules and save format.
var profile = initial();
var battle = null;
const nativeStages = [0, 1, 2];

function loadProfile(saved) {
    profile = migrate(saved);
    battle = null;
}
function rosterAvailable() {
    return profile.unlocked.includes('warden');
}
function canRecruitWarden() {
    return !rosterAvailable() &&
        profile.shards + profile.characterShards.warden >= unlockCosts.warden;
}
function useWarden(join) {
    if (battle && battle.phase === 'active') return false;
    if (join && !rosterAvailable()) {
        if (!canRecruitWarden()) return false;
        profile = unlock(profile, 'warden');
    }
    profile = squad(profile, join ? ['scout', 'warden'] : ['scout']);
    return true;
}
function startArena(stage) {
    if (!nativeStages.includes(stage) || stage > profile.cleared ||
        (battle && battle.phase === 'active')) return false;
    const nativeSquad = profile.squad.filter(id => id === 'scout' || id === 'warden');
    const playable = squad(profile, nativeSquad.length ? nativeSquad : ['scout']);
    const next = begin(playable, stage);
    if (!next) return false;
    // Project unsupported roster slots only for rendering. Preserve the saved roster.
    next.p.squad = profile.squad.slice();
    battle = next;
    profile = battle.p;
    return true;
}
function retreatArena() {
    const next = retreat(battle);
    if (next === battle) return false;
    battle = next;
    profile = battle.p;
    return true;
}
function takeTurn(kind, enemySlot) {
    if (!battle || battle.phase !== 'active') return null;
    const actor = battle.units.find(unit => unit.id === battle.actor);
    const isGuard = kind === 'special' && actor.skill === 'Guard';
    const target = isGuard ? actor.id : 'e' + enemySlot;
    const old = battle;
    battle = act(old, kind, target);
    if (battle === old) return null;
    profile = battle.p;
    // Run the same deterministic enemy turns as the engine. Read the actual hits
    // including their targets for the native animation.
    const counters = [];
    for (const line of battle.log.slice(old.log.length)) {
        for (const foe of old.units.filter(unit => unit.side === 'enemy')) {
            for (const ally of old.units.filter(unit => unit.side === 'ally')) {
                if (line.startsWith(foe.name + ' hits ' + ally.name + ' for ')) {
                    counters.push({from:foe.id, to:ally.id});
                }
            }
        }
    }
    return {from:actor.id, to:target, guard:isGuard, counters:counters};
}
function arenaHUD() {
    const actor = battle.units.find(u => u.id === battle.actor);
    const active = battle.phase === 'active';
    const stage = stages[battle.i];
    const result = battle.phase === 'won'
        ? 'Victory   +' + stage.gear + ' gear   +' + stage.credits + ' credits   +' +
          stage.shards + ' ' + heroes[shardTargets[battle.i]].name + ' shard' + (stage.shards === 1 ? '' : 's')
        : battle.phase === 'retreated' ? 'Retreated — retry freely' : 'Defeat';
    return {
        title: active ? stage.name + '   /   ' + actor.name + ' to act' : result,
        detail: battle.units.map(u => u.name + ' ' + u.hp + ' HP' + (u.guard ? ' [guard]' : '')).join('   ·   '),
        active: active,
        canSpecial: active && actor.cool === 0,
        special: active && actor.skill === 'Guard' ? 'Guard self' : (active ? actor.skill : 'Special'),
        enemies: battle.units.filter(u => u.side === 'enemy' && u.hp > 0),
        dead: battle.units.filter(u => u.hp === 0).map(u => u.id),
        recruit: canRecruitWarden(),
        warden: rosterAvailable(),
        joined: profile.squad.includes('warden'),
        shards: profile.characterShards.warden + profile.shards,
        cost: unlockCosts.warden,
        stageOne: profile.cleared >= 1,
        stageTwo: profile.cleared >= 2
    };
}

// Native progression uses the original engine's costs and immutable updates.
function nativeUpgrade(id) {
    if (!['scout','warden'].includes(id) || (battle && battle.phase === 'active')) return false;
    const next = upgrade(profile,id);
    if (next === profile) return false;
    profile = next;
    return true;
}
function progressionHUD() {
    return {gear:profile.gear, credits:profile.credits, components:profile.components, alloy:profile.alloy, heroes:['scout','warden'].map(id=>({
        id, name:heroes[id].name, rank:profile.ranks[id], owned:profile.unlocked.includes(id),
        cost:gearCost(profile,id), creditCost:10, component:components[id], componentCost:componentCost(profile,id), alloyCost:alloyCost(profile,id), enabled:(!battle || battle.phase !== 'active') && upgrade(profile,id)!==profile
    }))};
}
