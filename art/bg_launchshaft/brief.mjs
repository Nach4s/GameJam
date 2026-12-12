// Writes brief.json for the launch shaft (level 5, "Escape Budget"): inside a vast silo, looking at its far wall.
// Ribbed concrete, the mouth of the shaft open to the night far above, service towers up both sides, cable bundles
// sagging across, red beacons, and an orange exhaust glow coming up through the deck grating from below.
import { writeFileSync } from 'node:fs';
const GY = 308 / 360;
const shapes = [
  { id: 'wall', plane: 'sky', box: [0, 0, 1, GY], tone: '#1c1618', form: 'flat', pattern: 'none' },
  { id: 'mouth', plane: 'sky', box: [0.28, 0, 0.44, 0.07], tone: '#0a0c1a', role: 'opening', form: 'flat', pattern: 'none' },
  // VALLEY: the far wall's ribs (upright, a dark slot between each) and two ring ledges, dim
  { id: 'ribs', plane: 'valley', box: [0, 0.07, 1, GY - 0.07], tone: '#2a2226', form: 'flat', pattern: 'none' },
  { id: 'ring1', plane: 'valley', box: [0, 0.27, 1, 0.018], tone: '#3a2e30', form: { kind: 'round', of: 'cylinderX' }, pattern: 'none', group: 'ring' },
  { id: 'ring2', plane: 'valley', box: [0, 0.56, 1, 0.018], tone: '#3a2e30', form: { kind: 'round', of: 'cylinderX' }, pattern: 'none', group: 'ring' },
  // FAR: the service towers up both sides (lattice drawn in detail), their platforms
  { id: 'towerL', plane: 'far', box: [0.05, 0.05, 0.06, GY - 0.05], tone: '#3a2c2a', form: 'flat', pattern: 'none' },
  { id: 'towerR', plane: 'far', box: [0.89, 0.05, 0.06, GY - 0.05], tone: '#3a2c2a', form: 'flat', pattern: 'none' },
  { id: 'panel', plane: 'far', box: [0.4, 0.33, 0.2, 0.07], tone: '#241a1c', form: 'flat', pattern: 'none' },
  // MID: red beacons on the towers, the countdown panel's face
  ...[[0.115, 0.22], [0.885, 0.22], [0.115, 0.5], [0.885, 0.5]].map(([x, y], i) => ({ id: `beacon${i + 1}`, plane: 'mid', box: [x - 0.008, y, 0.016, 0.02],
    tone: '#e63946', role: 'light', emis: 115, form: 'flat', pattern: 'none', group: 'beacon' })),
  { id: 'face', plane: 'mid', box: [0.41, 0.34, 0.18, 0.05], tone: '#3a1418', role: 'light', emis: 40, form: 'flat', pattern: 'none' },
  // PLAY: the launch deck: steel grating with the glow under it
  { id: 'ground', plane: 'play', box: [0, GY, 1, 1 - GY], tone: '#3a2c28', form: 'flat', pattern: { kind: 'weave', cell: 0.012 }, cast: 'slab' },
  { id: 'edge', plane: 'play', box: [0, GY, 1, 0.008], tone: '#8a5a34', form: 'flat', pattern: 'none' },
];
const brief = {
  size: [640, 360], scene: [1, 1], planes: ['mid', 'far', 'valley'], backdrop: true, seed: 51, shapes,
  light: {
    key: { azimuth: 90, elevation: 10, behind: false, color: '#ff8a3a', intensity: 0.6 },
    fill: { near: 0.34, far: 0.44 },
    haze: { color: '#3a2220', from: 0.05, to: 0.45 },
    lamps: [
      { x: 0.5, y: 0.95, radius: 0.9, color: '#ff7a2a', plane: 'mid' },
      ...[[0.115, 0.23], [0.885, 0.23], [0.115, 0.51], [0.885, 0.51]].map(([x, y]) => ({ x, y, radius: 0.16, color: '#e63946', plane: 'mid' })),
      { x: 0.5, y: 0.365, radius: 0.12, color: '#ff4a4a', plane: 'mid' },
    ],
    mirrors: [],
  },
  motion: [],
  regions: [
    { name: 'ribs', box: [0.15, 0.1, 0.7, 0.4], shape: 'ribs' },
    { name: 'towerL', box: [0.05, 0.05, 0.06, 0.8], shape: 'towerL' },
    { name: 'panel', box: [0.4, 0.33, 0.2, 0.07], shape: 'face' },
    { name: 'deck', box: [0, GY, 1, 0.1], shape: 'ground' },
  ],
};
writeFileSync('brief.json', JSON.stringify(brief, null, 1));
console.log(`brief.json: ${shapes.length} shapes`);
