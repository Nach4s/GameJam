// Writes brief.json for the floodplain background (level 1, "Origin Point"): run `node brief.mjs`, then
// refkit plan --brief brief.json --out plan.json. Generated so the ring's arc and the valley windows are computed.
import { writeFileSync } from 'node:fs';

const GY = 308 / 360;                       // the game's walking line: the ground's top, exact
const r3 = (/** @type {number} */ v) => Math.round(v * 1000) / 1000;

// seeded rng: the same brief every run
let seed = 7;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);

/** a thin arc of an ellipse as an outline: centre, radii, from/to angle (deg, 0 = right, 90 = up), thickness */
function arc(cx, cy, rx, ry, a0, a1, th, n = 24) {
  const out = [], inn = [];
  for (let i = 0; i <= n; i++) {
    const a = ((a0 + (a1 - a0) * (i / n)) * Math.PI) / 180;
    out.push([r3(cx + Math.cos(a) * rx), r3(cy - Math.sin(a) * ry)]);
    inn.unshift([r3(cx + Math.cos(a) * (rx - th)), r3(cy - Math.sin(a) * (ry - th))]);
  }
  return [...out, ...inn];
}

const shapes = [
  // SKY: night overcast, slate; a band of low cloud that drifts
  { id: 'sky', plane: 'sky', box: [0, 0, 1, GY], tone: '#151a28', form: 'flat', pattern: 'none' },
  { id: 'clouds', plane: 'sky', outline: [[0, 0.16], [0.18, 0.12], [0.4, 0.17], [0.62, 0.11], [0.84, 0.15], [1, 0.12], [1, 0.3], [0.78, 0.27], [0.55, 0.31], [0.3, 0.26], [0, 0.3]],
    tone: '#1e2436', form: 'relief', pattern: { kind: 'streaks', cell: 0.03 }, edge: { kind: 'scallop', amp: 0.012, cell: 0.05 } },
  // The Apogee: a far cold ring high on the right, with the tether falling from it to the valley
  { id: 'ring', plane: 'sky', outline: arc(0.77, 0.13, 0.19, 0.045, -10, 190, 0.008), tone: '#5fc4d4', role: 'light', emis: 95, form: 'flat', pattern: 'none' },
  { id: 'ringback', plane: 'sky', outline: arc(0.77, 0.13, 0.19, 0.045, 190, 350, 0.005), tone: '#3a7c8c', role: 'light', emis: 50, form: 'flat', pattern: 'none' },
  { id: 'tether', plane: 'valley', box: [0.885, 0.17, 0.004, 0.43], tone: '#2c6474', role: 'light', emis: 60, form: 'flat', pattern: 'none' },
  // VALLEY: far ridges and the home valley's rooftops far below, a few warm windows (right of the level card)
  { id: 'ridge', plane: 'valley', outline: [[0, 0.5], [0.12, 0.44], [0.26, 0.49], [0.42, 0.41], [0.58, 0.47], [0.72, 0.42], [0.86, 0.48], [1, 0.43], [1, 0.66], [0, 0.66]],
    tone: '#232a3c', form: { kind: 'plane', pitch: 30, ridged: { along: 'u', period: 0.05, profile: 'vee' } }, pattern: { kind: 'streaks', cell: 0.02 } },
  { id: 'town', plane: 'valley', outline: [[0.44, 0.62], [0.5, 0.6], [0.56, 0.61], [0.62, 0.585], [0.7, 0.6], [0.78, 0.58], [0.86, 0.6], [0.94, 0.585], [1, 0.6], [1, 0.68], [0.44, 0.68]],
    tone: '#262c3e', form: 'flat', pattern: { kind: 'panels', cell: 0.012 } },
  // FAR: slag heaps of the floodplain
  { id: 'heaps', plane: 'far', outline: [[0, 0.71], [0.1, 0.67], [0.2, 0.72], [0.34, 0.68], [0.47, 0.73], [0.6, 0.69], [0.74, 0.735], [0.88, 0.685], [1, 0.72], [1, 0.86], [0, 0.86]],
    tone: '#2a2a32', form: 'relief', pattern: { kind: 'clumps', cell: 0.035, gap: 0.06 }, edge: { kind: 'wobble', amp: 0.008, cell: 0.03 } },
  // MID: the broken rail viaduct (a gap where the route breaks), its piers, a corporate billboard, the transport barrier
  { id: 'deckL', plane: 'mid', box: [0, 0.545, 0.43, 0.03], tone: '#4a3c38', form: { kind: 'round', of: 'cylinderX' }, pattern: { kind: 'panels', cell: 0.02 }, group: 'deck' },
  { id: 'deckR', plane: 'mid', box: [0.57, 0.545, 0.43, 0.03], tone: '#4a3c38', form: { kind: 'round', of: 'cylinderX' }, pattern: { kind: 'panels', cell: 0.02 }, group: 'deck' },
  ...[0.05, 0.19, 0.33, 0.67, 0.81, 0.95].map((x, i) => ({ id: `pier${i + 1}`, plane: 'mid', box: [x, 0.575, 0.03, GY - 0.575], tone: '#3a3236',
    form: { kind: 'round', of: 'cylinder' }, pattern: { kind: 'courses', cell: 0.02 }, group: 'pier' })),
  { id: 'billboard', plane: 'mid', box: [0.64, 0.3, 0.22, 0.11], tone: '#2e6a78', role: 'light', emis: 100, form: 'flat', pattern: { kind: 'marks', cell: 0.012 } },
  { id: 'billframe', plane: 'mid', box: [0.632, 0.29, 0.236, 0.13], tone: '#2a2c34', form: 'flat', pattern: { kind: 'panels', cell: 0.03 } },
  { id: 'barrier', plane: 'mid', box: [0.0, 0.73, 0.17, GY - 0.73], tone: '#55504c', form: { kind: 'plane', pitch: 10 }, pattern: { kind: 'courses', cell: 0.03 }, edge: { kind: 'chip', amp: 0.008, cell: 0.03 } },
  { id: 'boom', plane: 'mid', outline: [[0.13, 0.71], [0.32, 0.63], [0.325, 0.645], [0.135, 0.725]], tone: '#c07a1c', form: 'flat', pattern: { kind: 'boards', cell: 0.02 } },
  { id: 'warnlamp', plane: 'mid', box: [0.12, 0.69, 0.012, 0.016], tone: '#e63946', role: 'light', emis: 110, form: 'flat', pattern: 'none' },
  // PLAY: the ground, flat, its top on the walking line
  { id: 'ground', plane: 'play', box: [0, GY, 1, 1 - GY], tone: '#3b3f4c', form: 'flat', pattern: { kind: 'courses', cell: 0.025 }, cast: 'slab' },
  { id: 'wetline', plane: 'play', box: [0, GY, 1, 0.008], tone: '#56607a', form: 'flat', pattern: 'none', reflect: 0.5, gloss: 0.6 },
  // FORE: a rusted standpipe at the left edge, a fence post and a torn sign at the right, outside the play box
  { id: 'pipe', plane: 'fore', box: [0, 0.05, 0.03, GY - 0.05], tone: '#2a2224', form: { kind: 'round', of: 'cylinder' }, pattern: { kind: 'streaks', cell: 0.02 } },
  { id: 'post', plane: 'fore', box: [0.968, 0.34, 0.018, GY - 0.34], tone: '#262428', form: { kind: 'round', of: 'cylinder' }, pattern: 'none' },
  { id: 'sign', plane: 'fore', box: [0.905, 0.4, 0.07, 0.075], tone: '#8a6a2c', form: 'flat', pattern: { kind: 'marks', cell: 0.015 }, edge: { kind: 'chip', amp: 0.01, cell: 0.02 }, moves: { op: 'warp', amp: 0.006, period: 2 } },
];

// the valley's windows: small warm points, right of the level card (x > 0.46), on the rooftops
for (let i = 0; i < 26; i++) {
  const x = 0.47 + rnd() * 0.5, y = 0.6 + rnd() * 0.07;
  shapes.push({ id: `win${i + 1}`, plane: 'valley', box: [r3(x), r3(y), 0.006, 0.004], tone: '#8a7440', role: 'light', emis: 100, form: 'flat', pattern: 'none', group: 'window' });
}

const brief = {
  size: [640, 360], scene: [1, 1], planes: ['mid', 'far', 'valley'], backdrop: true, seed: 11,
  shapes,
  light: {
    key: { azimuth: 60, elevation: 30, behind: false, color: '#7a8cb8', intensity: 0.55 },
    fill: { near: 0.32, far: 0.42 },
    haze: { color: '#2a3350', from: 0.15, to: 0.65 },
    lamps: [
      { x: 0.75, y: 0.36, radius: 0.42, color: '#2ad0e8', plane: 'mid' },
      { x: 0.126, y: 0.698, radius: 0.2, color: '#e63946', plane: 'mid' },
    ],
    mirrors: [],
  },
  motion: [
    { shape: 'clouds', op: 'flow', field: 'wind', amp: 0.012, period: 4 },
  ],
  regions: [
    { name: 'billboard', box: [0.64, 0.3, 0.22, 0.11], shape: 'billboard' },
    { name: 'ridge', box: [0.2, 0.45, 0.5, 0.15], shape: 'ridge' },
    { name: 'heaps', box: [0.2, 0.64, 0.6, 0.1], shape: 'heaps' },
    { name: 'barrier', box: [0.0, 0.73, 0.17, 0.12], shape: 'barrier' },
    { name: 'clouds', box: [0.2, 0.16, 0.6, 0.12], shape: 'clouds' },
  ],
};
writeFileSync('brief.json', JSON.stringify(brief, null, 1));
console.log(`brief.json: ${shapes.length} shapes`);
