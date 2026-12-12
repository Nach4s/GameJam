const fs = require('fs');
const b = JSON.parse(fs.readFileSync('brief.json', 'utf8'));
const sh = (id) => b.shapes.find((s) => s.id === id);
for (const id of ['wallL', 'wallTop', 'wallR']) sh(id).form = 'relief';
fs.writeFileSync('brief.json', JSON.stringify(b, null, 1));
