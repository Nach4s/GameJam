// Writes brief.json for the orbital tether (level 6, "Weight of the Climb"): a climber station high above the
// planet. Black-blue space with stars, the thin blue band of the atmosphere along the planet's curve, the night side
// below with the valley's lights (the home Leo is draining), the tether ribbon running down through it all, a sun
// low at the left. The deck and two gravity emitters (violet) belong to the station.
import { writeFileSync } from 'node:fs';
const GY = 308 / 360;
const r3 = (/** @type {number} */ v) => Math.round(v * 1000) / 1000;
let seed = 61;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
/** the planet's limb: a wide arc */
const limb = (y0, sag, th) => {
  const top = [], bot = [];
  for (let i = 0; i <= 20; i++) { const x = i / 20, y = y0 + sag * 4 * (x - 0.5) * (x - 0.5); top.push([r3(x), r3(y)]); bot.unshift([r3(x), r3(y + th)]); }
  return [...top, ...bot];
};
const shapes = [
  { id: 'space', plane: 'sky', box: [0, 0, 1, GY], tone: '#05081a', form: 'flat', pattern: 'none' },
  { id: 'sun', plane: 'sky', box: [0.05, 0.36, 0.05, 0.08], kind: 'ellipse', tone: '#fff4dc', role: 'light', emis: 130, form: 'flat', pattern: 'none' },
  // the atmosphere: a glowing band hugging the curve, the bright limb at its top
  { id: 'air', plane: 'valley', outline: limb(0.5, 0.09, 0.09), tone: '#1c3a6a', role: 'light', emis: 40, form: 'flat', pattern: 'none' },
  { id: 'limb', plane: 'valley', outline: limb(0.505, 0.09, 0.012), tone: '#6a9ad8', role: 'light', emis: 80, form: 'flat', pattern: 'none' },
  // the night side of the planet: dark, cloud streaks, the valley's lights
  { id: 'planet', plane: 'valley', outline: [...limb(0.59, 0.09, 0).slice(0, 21), [1, GY], [0, GY]], tone: '#1a3456', form: 'relief', pattern: { kind: 'streaks', cell: 0.03 } },
  // FAR: the tether ribbon from the top to the bottom, its station collar
  { id: 'tether', plane: 'far', box: [0.62, 0, 0.012, GY], tone: '#2a3a5a', form: { kind: 'round', of: 'cylinder' }, pattern: 'none' },
  { id: 'tether2', plane: 'far', box: [0.21, 0, 0.004, 0.62], tone: '#3a4a6a', form: 'flat', pattern: 'none' },
  { id: 'collar', plane: 'far', box: [0.585, 0.28, 0.082, 0.08], tone: '#3a4458', form: { kind: 'round', of: 'cylinderX' }, pattern: { kind: 'panels', cell: 0.02 } },
  // MID: the overhead truss of the climber station, two gravity emitters
  { id: 'beam', plane: 'mid', box: [0, 0.05, 1, 0.035], tone: '#3a4050', form: { kind: 'round', of: 'cylinderX' }, pattern: { kind: 'panels', cell: 0.04 } },
  { id: 'emitL', plane: 'mid', box: [0.24, 0.085, 0.04, 0.03], tone: '#7a4ad0', role: 'light', emis: 110, form: 'flat', pattern: 'none', group: 'emit' },
  { id: 'emitR', plane: 'mid', box: [0.78, 0.085, 0.04, 0.03], tone: '#7a4ad0', role: 'light', emis: 110, form: 'flat', pattern: 'none', group: 'emit' },
  // MID: the station's hardware: a solar wing hanging from the beam at the left, a dish at the right
  { id: 'solar', plane: 'mid', outline: [[0.03, 0.12], [0.2, 0.12], [0.22, 0.31], [0.05, 0.31]], tone: '#2c4278', form: 'flat', pattern: { kind: 'panels', cell: 0.022 } },
  { id: 'dish', plane: 'mid', box: [0.86, 0.13, 0.09, 0.11], kind: 'ellipse', tone: '#9aa0b0', form: { kind: 'round', of: 'sphere' }, pattern: 'none' },
  // PLAY: the deck
  { id: 'ground', plane: 'play', box: [0, GY, 1, 1 - GY], tone: '#3a4050', form: 'flat', pattern: { kind: 'panels', cell: 0.04 }, cast: 'slab' },
  { id: 'edge', plane: 'play', box: [0, GY, 1, 0.008], tone: '#7a88a8', form: 'flat', pattern: 'none', reflect: 0.3, gloss: 0.6 },
];
// the valley's lights on the night side: clusters, warm
for (let i = 0; i < 30; i++) {
  const cx = 0.55 + rnd() * 0.3, x = cx + (rnd() - 0.5) * 0.06, y = 0.66 + rnd() * 0.12;
  shapes.push({ id: `city${i + 1}`, plane: 'valley', box: [r3(x), r3(y), 0.004, 0.003], tone: '#d4a050', role: 'light', emis: 100, form: 'flat', pattern: 'none', group: 'city' });
}
const brief = {
  size: [640, 360], scene: [1, 1], planes: ['mid', 'far', 'valley'], backdrop: true, seed: 63, shapes,
  light: {
    key: { azimuth: 170, elevation: 20, behind: false, color: '#fff0d8', intensity: 0.8 },
    fill: { near: 0.3, far: 0.4 },
    haze: { color: '#0c1830', from: 0.5, to: 0.9 },
    lamps: [
      { x: 0.075, y: 0.4, radius: 0.7, color: '#fff0d8', plane: 'mid' },
      { x: 0.08, y: 0.7, radius: 0.55, color: '#bcdcff', plane: 'valley' },
      { x: 0.26, y: 0.1, radius: 0.2, color: '#9a6af0', plane: 'mid' },
      { x: 0.8, y: 0.1, radius: 0.2, color: '#9a6af0', plane: 'mid' },
    ],
    mirrors: [],
  },
  motion: [],
  regions: [
    { name: 'limb', box: [0, 0.45, 1, 0.15], shape: 'air' },
    { name: 'planet', box: [0, 0.6, 1, 0.2], shape: 'planet' },
    { name: 'tether', box: [0.6, 0.1, 0.05, 0.6], shape: 'tether' },
    { name: 'beam', box: [0, 0.05, 1, 0.04], shape: 'beam' },
  ],
};
writeFileSync('brief.json', JSON.stringify(brief, null, 1));
console.log(`brief.json: ${shapes.length} shapes`);
