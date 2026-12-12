const fs = require('fs');
const b = JSON.parse(fs.readFileSync('brief.json', 'utf8'));
Object.assign(b.light.lamps[0], { x: 0.35, y: 0.46, radius: 0.75 });
fs.writeFileSync('brief.json', JSON.stringify(b, null, 1));
