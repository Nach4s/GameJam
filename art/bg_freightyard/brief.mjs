// Writes brief.json for the freight yard (level 2, "Freight Velocity"): night under sodium floodlights, a warm smog
// glow over the city behind, stacks of containers, a gantry over them, a signal by the tracks. The play band
// (where the level's own things stand, y 0.55-0.86) stays calm and darker than the gameplay.
// `node brief.mjs`, then refkit plan --brief brief.json --out plan.json.
import { writeFileSync } from 'node:fs';

const GY = 308 / 360;                       // the game's walking line: the ground's top, exact
const r3 = (/** @type {number} */ v) => Math.round(v * 1000) / 1000;
let seed = 21;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);

const shapes = [
  // SKY: night, warm-dark; a low band of sodium smog over the city
  { id: 'sky', plane: 'sky', box: [0, 0, 1, GY], tone: '#181318', form: 'flat', pattern: 'none' },
  { id: 'smog', plane: 'sky', outline: [[0, 0.3], [0.25, 0.28], [0.5, 0.31], [0.75, 0.27], [1, 0.3], [1, 0.62], [0, 0.62]],
    tone: '#2e2024', form: 'flat', pattern: 'none', edge: { kind: 'scallop', amp: 0.012, cell: 0.08 } },
  { id: 'glow', plane: 'sky', outline: [[0, 0.44], [0.3, 0.42], [0.6, 0.45], [1, 0.42], [1, 0.62], [0, 0.62]],
    tone: '#5a3628', form: 'flat', pattern: 'none', edge: { kind: 'scallop', amp: 0.01, cell: 0.07 } },
  // VALLEY: the city far off: a jagged block skyline, a few lit windows, a smokestack with an aviation lamp
  { id: 'city', plane: 'valley', outline: [[0, 0.56], [0.06, 0.56], [0.06, 0.5], [0.12, 0.5], [0.12, 0.54], [0.24, 0.54], [0.24, 0.47], [0.29, 0.47], [0.29, 0.53],
    [0.41, 0.53], [0.41, 0.49], [0.5, 0.49], [0.5, 0.55], [0.62, 0.55], [0.62, 0.46], [0.66, 0.46], [0.66, 0.52], [0.78, 0.52], [0.78, 0.48], [0.88, 0.48],
    [0.88, 0.55], [1, 0.55], [1, 0.7], [0, 0.7]], tone: '#1c1518', form: 'flat', pattern: { kind: 'panels', cell: 0.014 } },
  { id: 'stack', plane: 'valley', box: [0.205, 0.2, 0.022, 0.3], tone: '#2a2026', form: { kind: 'round', of: 'cylinder' }, pattern: { kind: 'courses', cell: 0.02 } },
  { id: 'stacklamp', plane: 'valley', box: [0.211, 0.19, 0.01, 0.012], tone: '#e63946', role: 'light', emis: 110, form: 'flat', pattern: 'none' },
  { id: 'smoke', plane: 'valley', outline: [[0.2, 0.2], [0.24, 0.17], [0.32, 0.13], [0.42, 0.12], [0.44, 0.15], [0.34, 0.17], [0.26, 0.2], [0.23, 0.215]],
    tone: '#3a2e2c', form: 'relief', pattern: { kind: 'streaks', cell: 0.02 }, edge: { kind: 'scallop', amp: 0.01, cell: 0.03 }, moves: { op: 'flow', amp: 0.01, period: 4 } },
  // FAR: rows of containers, two tiers, corrugated (ridged along u), muted colours, every one its own width
  { id: 'yardfloor', plane: 'far', box: [0, 0.7, 1, 0.16], tone: '#241e1e', form: { kind: 'plane', pitch: 60 }, pattern: { kind: 'grain', cell: 0.02 } },
];
const COLS = ['#7a3a2e', '#34506a', '#7a6434', '#3e5a44', '#5e3a4a', '#50505a'];
let x = 0.0, k = 0;
while (x < 1) {
  const w = r3(0.07 + rnd() * 0.07), tiers = rnd() < 0.45 ? 2 : 1;
  for (let t = 0; t < tiers; t++) {
    const h = 0.075, y = r3(0.775 - h * (t + 1));
    shapes.push({ id: `box${k}`, plane: 'far', box: [r3(x), y, r3(w - 0.004), h], tone: COLS[(k * 5 + t * 2) % COLS.length],
      form: { kind: 'plane', pitch: 0, ridged: { along: 'u', period: 0.012, profile: 'vee' } }, pattern: { kind: 'panels', cell: 0.04 }, group: 'box' });
    k++;
  }
  x += w + (rnd() < 0.3 ? 0.03 : 0.0);
}
shapes.push(
  // MID: two floodlight masts at the sides, their lamp heads; the gantry crane over the containers; a signal by the tracks
  { id: 'mastL', plane: 'mid', box: [0.085, 0.13, 0.008, GY - 0.13], tone: '#2a2428', form: { kind: 'round', of: 'cylinder' }, pattern: 'none', group: 'mast' },
  { id: 'mastR', plane: 'mid', box: [0.895, 0.11, 0.008, GY - 0.11], tone: '#2a2428', form: { kind: 'round', of: 'cylinder' }, pattern: 'none', group: 'mast' },
  { id: 'headL', plane: 'mid', box: [0.06, 0.11, 0.058, 0.028], tone: '#ffc070', role: 'light', emis: 120, form: 'flat', pattern: { kind: 'tiles', cell: 0.008 } },
  { id: 'headR', plane: 'mid', box: [0.87, 0.09, 0.058, 0.028], tone: '#ffc070', role: 'light', emis: 120, form: 'flat', pattern: { kind: 'tiles', cell: 0.008 } },
  { id: 'gantry', plane: 'mid', box: [0.33, 0.23, 0.36, 0.04], tone: '#6a5420', form: { kind: 'round', of: 'cylinderX' }, pattern: { kind: 'panels', cell: 0.02 } },
  { id: 'legL', plane: 'mid', box: [0.345, 0.268, 0.014, GY - 0.268], tone: '#4a3c1c', form: { kind: 'round', of: 'cylinder' }, pattern: 'none', group: 'leg' },
  { id: 'legR', plane: 'mid', box: [0.661, 0.268, 0.014, GY - 0.268], tone: '#4a3c1c', form: { kind: 'round', of: 'cylinder' }, pattern: 'none', group: 'leg' },
  { id: 'signal', plane: 'mid', box: [0.775, 0.6, 0.006, GY - 0.6], tone: '#2a2428', form: 'flat', pattern: 'none' },
  { id: 'sighead', plane: 'mid', box: [0.77, 0.575, 0.016, 0.03], tone: '#1a1618', form: 'flat', pattern: 'none' },
  { id: 'siglamp', plane: 'mid', box: [0.774, 0.58, 0.008, 0.01], tone: '#4ade80', role: 'light', emis: 110, form: 'flat', pattern: 'none' },
  // PLAY: the ground: ballast, its top on the walking line; a wet-free dull sheen line
  { id: 'ground', plane: 'play', box: [0, GY, 1, 1 - GY], tone: '#3a322c', form: 'flat', pattern: { kind: 'clumps', cell: 0.012, gap: 0.02 }, cast: 'slab' },
  { id: 'edge', plane: 'play', box: [0, GY, 1, 0.008], tone: '#54483c', form: 'flat', pattern: 'none' },
);
for (let i = 0; i < 22; i++) {
  const wx = 0.02 + rnd() * 0.96, wy = 0.5 + rnd() * 0.06;
  shapes.push({ id: `win${i + 1}`, plane: 'valley', box: [r3(wx), r3(wy), 0.005, 0.004], tone: '#a07840', role: 'light', emis: 95, form: 'flat', pattern: 'none', group: 'window' });
}

const brief = {
  size: [640, 360], scene: [1, 1], planes: ['mid', 'far', 'valley'], backdrop: true, seed: 23,
  shapes,
  light: {
    key: { azimuth: 140, elevation: 35, behind: false, color: '#8a6a6a', intensity: 0.45 },
    fill: { near: 0.36, far: 0.48 },
    haze: { color: '#3a2a26', from: 0.15, to: 0.7 },
    lamps: [
      { x: 0.089, y: 0.125, radius: 0.95, color: '#ffa64a', plane: 'mid' },
      { x: 0.899, y: 0.105, radius: 0.95, color: '#ffa64a', plane: 'mid' },
      { x: 0.778, y: 0.585, radius: 0.08, color: '#4ade80', plane: 'mid' },
      { x: 0.216, y: 0.195, radius: 0.05, color: '#e63946', plane: 'valley' },
    ],
    mirrors: [],
  },
  motion: [{ shape: 'smoke', op: 'flow', field: 'wind', amp: 0.01, period: 4 }],
  regions: [
    { name: 'containers', box: [0.1, 0.62, 0.8, 0.16], shape: 'box0' },
    { name: 'gantry', box: [0.33, 0.24, 0.36, 0.03], shape: 'gantry' },
    { name: 'city', box: [0.1, 0.47, 0.8, 0.1], shape: 'city' },
    { name: 'smog', box: [0.1, 0.4, 0.8, 0.1], shape: 'smog' },
    { name: 'ground', box: [0, GY, 1, 0.1], shape: 'ground' },
  ],
};
writeFileSync('brief.json', JSON.stringify(brief, null, 1));
console.log(`brief.json: ${shapes.length} shapes`);
