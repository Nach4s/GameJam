// Writes brief.json for the station (level 7, "Closed Orbit"): the observation deck of The Apogee, the orbital resort
// the valley's energy feeds. Through a tall window: black space, the planet's day side curving up from the lower
// left, the resort's own ring arching overhead with warm windows. Inside: gold trim, a neon name, a polished deck.
import { writeFileSync } from 'node:fs';
const GY = 308 / 360;
const r3 = (/** @type {number} */ v) => Math.round(v * 1000) / 1000;
/** a thin arc of an ellipse as an outline */
function arc(cx, cy, rx, ry, a0, a1, th, n = 30) {
  const out = [], inn = [];
  for (let i = 0; i <= n; i++) {
    const a = ((a0 + (a1 - a0) * (i / n)) * Math.PI) / 180;
    out.push([r3(cx + Math.cos(a) * rx), r3(cy - Math.sin(a) * ry)]);
    inn.unshift([r3(cx + Math.cos(a) * (rx - th)), r3(cy - Math.sin(a) * (ry - th))]);
  }
  return [...out, ...inn];
}
const shapes = [
  { id: 'space', plane: 'sky', box: [0, 0, 1, GY], tone: '#04050c', form: 'flat', pattern: 'none' },
  // VALLEY: the planet, day side, its glowing limb
  { id: 'limb', plane: 'sky', box: [-0.406, 0.438, 1.012, 1.28], kind: 'ellipse', tone: '#7ab0f0', role: 'light', emis: 95, form: 'flat', pattern: 'none' },
  // FAR: the resort's ring arching over, seen from inside it
  { id: 'ring', plane: 'far', outline: arc(0.55, -0.05, 0.62, 0.2, 185, 355, 0.04), tone: '#9a8258', role: 'light', emis: 25, form: 'flat', pattern: { kind: 'panels', cell: 0.03 } },
  // MID: the window's frame (a beam over it, two mullions, the sill), the wall below the sill, the gold trims
  { id: 'beam', plane: 'mid', box: [0, 0, 1, 0.06], tone: '#2a2632', form: 'flat', pattern: { kind: 'panels', cell: 0.05 } },
  { id: 'trim', plane: 'mid', box: [0, 0.06, 1, 0.008], tone: '#c8a050', form: 'flat', pattern: 'none' },
  { id: 'mull1', plane: 'mid', box: [0.33, 0.068, 0.01, 0.712], tone: '#2a2632', form: { kind: 'round', of: 'cylinder' }, pattern: 'none', group: 'mull' },
  { id: 'mull2', plane: 'mid', box: [0.67, 0.068, 0.01, 0.712], tone: '#2a2632', form: { kind: 'round', of: 'cylinder' }, pattern: 'none', group: 'mull' },
  { id: 'sill', plane: 'mid', box: [0, 0.78, 1, 0.012], tone: '#c8a050', form: 'flat', pattern: 'none' },
  { id: 'wainscot', plane: 'mid', box: [0, 0.792, 1, GY - 0.792], tone: '#2e2834', form: 'flat', pattern: { kind: 'boards', cell: 0.04 } },
  { id: 'neon', plane: 'mid', box: [0.41, 0.012, 0.18, 0.036], tone: '#3a2e1c', form: 'flat', pattern: 'none' },
  // MID: chandeliers hanging from the beam, planters on the sill, a holo-ad in the right pane
  ...[0.16, 0.84].map((x, i) => ({ id: `chand${i + 1}`, plane: 'mid', box: [x - 0.025, 0.11, 0.05, 0.06], kind: 'ellipse', tone: '#f4d35e', role: 'light', emis: 105, form: 'flat', pattern: 'none', group: 'chand' })),
  ...[0.07, 0.27, 0.73, 0.93].map((x, i) => ({ id: `plant${i + 1}`, plane: 'mid', box: [x - 0.04, 0.64, 0.08, 0.13], kind: 'ellipse', tone: '#2e5a3a', form: { kind: 'round', of: 'sphere' }, pattern: { kind: 'clumps', cell: 0.014 }, group: 'plant' })),
  ...[0.07, 0.27, 0.73, 0.93].map((x, i) => ({ id: `pot${i + 1}`, plane: 'mid', box: [x - 0.022, 0.745, 0.044, 0.035], tone: '#a8823c', form: { kind: 'round', of: 'cylinder' }, pattern: 'none', group: 'pot' })),
  { id: 'holo', plane: 'mid', box: [0.71, 0.2, 0.24, 0.12], tone: '#163444', role: 'light', emis: 45, form: 'flat', pattern: 'none' },
  // PLAY: the polished deck: dark, reflecting
  { id: 'ground', plane: 'play', box: [0, GY, 1, 1 - GY], tone: '#2a2630', form: 'flat', pattern: { kind: 'tiles', cell: 0.06 }, cast: 'slab' },
  { id: 'edge', plane: 'play', box: [0, GY, 1, 0.008], tone: '#c8a050', form: 'flat', pattern: 'none', reflect: 0.4, gloss: 0.7 },
];
const brief = {
  size: [640, 360], scene: [1, 1], planes: ['mid', 'far', 'valley'], backdrop: true, seed: 71, shapes,
  light: {
    key: { azimuth: 200, elevation: 20, behind: false, color: '#8ab8f0', intensity: 0.55 },
    fill: { near: 0.34, far: 0.42 },
    haze: { color: '#0a0e1e', from: 0.8, to: 0.98 },
    lamps: [
      { x: 0.5, y: 0.03, radius: 0.3, color: '#f4d35e', plane: 'mid' },
      { x: 0.16, y: 0.14, radius: 0.4, color: '#f0c070', plane: 'mid' },
      { x: 0.84, y: 0.14, radius: 0.4, color: '#f0c070', plane: 'mid' },
      { x: 0.83, y: 0.26, radius: 0.2, color: '#3ac8e0', plane: 'mid' },
      { x: 0.1, y: 0.75, radius: 0.25, color: '#4a8ad8', plane: 'valley' },
    ],
    mirrors: [],
  },
  motion: [],
  regions: [
    { name: 'planet', box: [0, 0.5, 0.5, 0.3], shape: 'planet' },
    { name: 'ring', box: [0, 0.05, 1, 0.15], shape: 'ring' },
    { name: 'frame', box: [0.3, 0.06, 0.4, 0.72], shape: 'mull1' },
    { name: 'deck', box: [0, GY, 1, 0.1], shape: 'ground' },
  ],
};
writeFileSync('brief.json', JSON.stringify(brief, null, 1));
console.log(`brief.json: ${shapes.length} shapes`);
