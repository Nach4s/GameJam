// Writes brief.json for the scrapyard (level 3, "Breaking Point"): a cold, dusty dawn under overcast, a low warm
// glow at the right; heaps of scrap far off, stacks of crushed cars, two lattice cranes (their hooks and cables are
// drawn by the game at 60 fps so they can swing), the corporation's sign. The play band stays calm.
// `node brief.mjs`, then refkit plan --brief brief.json --out plan.json.
import { writeFileSync } from 'node:fs';

const GY = 308 / 360;
const r3 = (/** @type {number} */ v) => Math.round(v * 1000) / 1000;
let seed = 31;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);

const shapes = [
  // SKY: overcast dawn: grey-violet above, a low warm band at the right where the sun is coming up
  { id: 'sky', plane: 'sky', box: [0, 0, 1, GY], tone: '#3a3a48', form: 'flat', pattern: 'none' },
  { id: 'deck', plane: 'sky', outline: [[0, 0], [1, 0], [1, 0.2], [0.7, 0.24], [0.4, 0.2], [0.15, 0.25], [0, 0.22]],
    tone: '#2e2e3a', form: 'flat', pattern: 'none', edge: { kind: 'scallop', amp: 0.014, cell: 0.08 } },
  { id: 'dawn', plane: 'sky', outline: [[0.3, 0.52], [0.5, 0.46], [0.7, 0.42], [0.9, 0.4], [1, 0.4], [1, 0.62], [0.3, 0.62]],
    tone: '#8a6656', form: 'flat', pattern: 'none', edge: { kind: 'scallop', amp: 0.012, cell: 0.07 } },
  { id: 'sun', plane: 'sky', box: [0.84, 0.47, 0.06, 0.05], kind: 'ellipse', tone: '#e8b080', role: 'light', emis: 90, form: 'flat', pattern: 'none' },
  // VALLEY: far heaps of scrap, a broken skyline of junk
  { id: 'heapsfar', plane: 'valley', outline: [[0, 0.56], [0.08, 0.5], [0.16, 0.55], [0.27, 0.47], [0.37, 0.54], [0.5, 0.5], [0.6, 0.55], [0.72, 0.49], [0.84, 0.54],
    [0.93, 0.5], [1, 0.53], [1, 0.72], [0, 0.72]], tone: '#36303a', form: 'relief', pattern: { kind: 'clumps', cell: 0.025, gap: 0.04 }, edge: { kind: 'chip', amp: 0.012, cell: 0.02 } },
  // FAR: stacks of crushed cars, flattened slabs one on another, each its own colour and width
  { id: 'yard', plane: 'far', box: [0, 0.74, 1, 0.12], tone: '#3a3230', form: { kind: 'plane', pitch: 60 }, pattern: { kind: 'grain', cell: 0.02 } },
];
const CARS = ['#6a3a2e', '#3e5a5e', '#6a6050', '#4a4a56', '#7a5a34', '#5a3a44'];
let x = 0.2, k = 0;
for (const sx of [0.19, 0.33, 0.47, 0.85]) {
  const n = 3 + Math.floor(rnd() * 2), w = r3(0.09 + rnd() * 0.04);
  for (let t = 0; t < n; t++) {
    const h = 0.034, off = r3((rnd() - 0.5) * 0.014);
    shapes.push({ id: `car${k}`, plane: 'far', box: [r3(sx + off), r3(0.775 - h * (t + 1)), w, h], tone: CARS[(k * 7 + t) % CARS.length],
      form: { kind: 'plane', pitch: 0 }, pattern: { kind: 'panels', cell: 0.03 }, group: 'car' });
    k++;
  }
}
shapes.push(
  // MID: the big crane at the left (mast, jib reaching right over the yard, counter-jib and weight, cab), a smaller far one at the right
  { id: 'mastA', plane: 'mid', box: [0.135, 0.15, 0.02, GY - 0.15], tone: '#7a5a1c', form: { kind: 'round', of: 'cylinder' }, pattern: 'none' },
  { id: 'jibA', plane: 'mid', box: [0.03, 0.125, 0.54, 0.025], tone: '#7a5a1c', form: { kind: 'round', of: 'cylinderX' }, pattern: 'none' },
  { id: 'cabA', plane: 'mid', box: [0.155, 0.15, 0.03, 0.035], tone: '#4a4038', form: 'flat', pattern: 'none' },
  { id: 'cabwin', plane: 'mid', box: [0.16, 0.156, 0.02, 0.012], tone: '#c89a60', role: 'light', emis: 90, form: 'flat', pattern: 'none' },
  { id: 'weightA', plane: 'mid', box: [0.035, 0.15, 0.05, 0.04], tone: '#3e3a38', form: 'flat', pattern: { kind: 'panels', cell: 0.02 } },
  { id: 'mastB', plane: 'far', box: [0.79, 0.25, 0.012, 0.52], tone: '#5a4a2a', form: { kind: 'round', of: 'cylinder' }, pattern: 'none' },
  { id: 'jibB', plane: 'far', box: [0.62, 0.235, 0.37, 0.016], tone: '#5a4a2a', form: 'flat', pattern: 'none' },
  // the corporation's sign on two posts, centre right, above the play band
  { id: 'signframe', plane: 'mid', box: [0.585, 0.3, 0.19, 0.105], tone: '#2a2a32', form: 'flat', pattern: { kind: 'panels', cell: 0.03 } },
  { id: 'signface', plane: 'mid', box: [0.592, 0.31, 0.176, 0.085], tone: '#1c4a56', role: 'light', emis: 60, form: 'flat', pattern: 'none' },
  // PLAY: packed dirt with grit
  { id: 'ground', plane: 'play', box: [0, GY, 1, 1 - GY], tone: '#5a4a3c', form: 'flat', pattern: { kind: 'clumps', cell: 0.014, gap: 0.03 }, cast: 'slab' },
  { id: 'edge', plane: 'play', box: [0, GY, 1, 0.008], tone: '#6a5848', form: 'flat', pattern: 'none' },
);

const brief = {
  size: [640, 360], scene: [1, 1], planes: ['mid', 'far', 'valley'], backdrop: true, seed: 33,
  shapes,
  light: {
    key: { azimuth: 20, elevation: 12, behind: true, color: '#e8b088', intensity: 0.6 },
    fill: { near: 0.42, far: 0.55 },
    haze: { color: '#6a5c58', from: 0.1, to: 0.7 },
    lamps: [
      { x: 0.68, y: 0.355, radius: 0.18, color: '#3aa8c0', plane: 'mid' },
      { x: 0.17, y: 0.162, radius: 0.08, color: '#ffb060', plane: 'mid' },
    ],
    mirrors: [],
  },
  motion: [{ shape: 'deck', op: 'flow', field: 'wind', amp: 0.012, period: 4 }],
  regions: [
    { name: 'cars', box: [0.2, 0.65, 0.4, 0.12], shape: 'car0' },
    { name: 'crane', box: [0.03, 0.12, 0.54, 0.05], shape: 'jibA' },
    { name: 'heaps', box: [0.1, 0.5, 0.8, 0.12], shape: 'heapsfar' },
    { name: 'dawn', box: [0.4, 0.42, 0.6, 0.15], shape: 'dawn' },
    { name: 'sign', box: [0.585, 0.3, 0.19, 0.105], shape: 'signface' },
  ],
};
writeFileSync('brief.json', JSON.stringify(brief, null, 1));
console.log(`brief.json: ${shapes.length} shapes`);
