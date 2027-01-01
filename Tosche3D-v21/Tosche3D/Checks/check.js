'use strict';
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const root = path.join(__dirname, '..');
const context = vm.createContext({});
for (const file of ['Resources/combat.js', 'Resources/arena.js', 'Checks/arena-check.js', 'Checks/progression-check.js', 'Checks/requirements-check.js', 'Checks/retreat-check.js', 'Checks/relay-check.js']) {
    const result = vm.runInContext(fs.readFileSync(path.join(root, file), 'utf8'), context, {filename: file});
    if (file.startsWith('Checks')) assert.equal(result, true);
}
const mesh = JSON.parse(fs.readFileSync(path.join(root, 'Resources/iron-warden.json'), 'utf8'));
let triangles = 0;
let minY = Infinity, maxY = -Infinity;
assert.ok(mesh.length >= 5 && mesh.some(group => group.glow));
for (const group of mesh) {
    const p = group.positions, ix = group.indices;
    assert.ok(p.length && p.length % 3 === 0 && p.every(Number.isFinite));
    assert.ok(ix.length && ix.length % 3 === 0 && ix.every(i => Number.isInteger(i) && i >= 0 && i * 3 < p.length));
    for (let i = 1; i < p.length; i += 3) {minY = Math.min(minY, p[i]); maxY = Math.max(maxY, p[i]);}
    triangles += ix.length / 3;
}
assert.ok(minY >= -0.01 && minY < .01 && maxY > 2.5 && maxY < 3);
console.log('PASS five-win Warden unlock, costs, save/reload, Guard, chosen targets, two-on-two victory, rewards and solo replay.');
console.log('PASS mesh groups, finite coordinates, indices and grounded model height. Triangles:', triangles);
