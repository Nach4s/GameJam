const fs = require('fs');
const b = JSON.parse(fs.readFileSync('brief.json', 'utf8'));
const sh = (id) => b.shapes.find((s) => s.id === id);
sh('board').form = { kind: 'relief' };
for (const id of ['wallL', 'wallTop', 'wallR']) sh(id).form = { kind: 'flat', ridged: { along: 'v', period: 0.045, profile: 'step' } };
for (const id of ['bldA', 'bldB', 'bldC']) sh(id).form = { kind: 'flat', ridged: { along: 'u', period: 0.03, profile: 'step' } };
// a nearer, larger chair back: two posts, a curved top rail, three slats
sh('chairPostL').box = [0, 0.46, 0.04, 0.54];
sh('chairPostR').box = [0.155, 0.48, 0.04, 0.52];
sh('chairRail').box = [0, 0.47, 0.195, 0.08];
sh('chairRail').outline = undefined;
sh('chairRail2').box = [0, 0.7, 0.195, 0.05];
for (let k = 0; k < 3; k++) b.shapes.push({ id: 'chairSlat' + k, plane: 'fore', box: [0.05 + k * 0.035, 0.55, 0.022, 0.15], tone: '#4a3426', form: { kind: 'round', of: 'cylinder' }, pattern: 'grain', group: 'slat' });
fs.writeFileSync('brief.json', JSON.stringify(b, null, 1));
