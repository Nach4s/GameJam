// Writes brief.json for the sorting plant (level 4, "Resistance Coefficient"): inside a hall at night. Green-white
// fluorescent tubes, a conveyor line on the back wall, three conduits carrying the valley's energy UP through the
// roof (Act II: Leo starts to see where it goes), a hopper at the right, a catwalk high at the left.
import { writeFileSync } from 'node:fs';
const GY = 308 / 360;
const shapes = [
  // the hall's back wall (the "sky" of an interior) and high clerestory windows onto the night
  { id: 'wall', plane: 'sky', box: [0, 0, 1, GY], tone: '#161c1a', form: 'flat', pattern: 'none' },
  { id: 'clere', plane: 'sky', box: [0.04, 0.05, 0.92, 0.09], tone: '#1e2c38', role: 'opening', form: 'flat', pattern: { kind: 'panels', cell: 0.045 } },
  // VALLEY: the wall's own big panels, the corporate slogan board
  { id: 'panels', plane: 'valley', box: [0, 0.16, 1, 0.6], tone: '#212a26', form: { kind: 'plane', pitch: 0, ridged: { along: 'u', period: 0.09, profile: 'step' } }, pattern: { kind: 'panels', cell: 0.08 } },
  { id: 'board', plane: 'valley', box: [0.38, 0.2, 0.24, 0.06], tone: '#18383c', role: 'light', emis: 50, form: 'flat', pattern: 'none' },
  // FAR: the conveyor on its legs across the wall; the three conduits rising into the roof
  { id: 'belt', plane: 'far', box: [0, 0.52, 1, 0.025], tone: '#2e2a26', form: { kind: 'round', of: 'cylinderX' }, pattern: { kind: 'courses', cell: 0.012 } },
  { id: 'beltframe', plane: 'far', box: [0, 0.545, 1, 0.015], tone: '#3a3a2c', form: 'flat', pattern: 'none' },
  ...[0.27, 0.315, 0.595].map((x, i) => ({ id: `conduit${i + 1}`, plane: 'far', box: [x, 0, 0.026, 0.7], tone: '#26383a', form: { kind: 'round', of: 'cylinder' }, pattern: { kind: 'courses', cell: 0.05 }, group: 'conduit' })),
  // MID: the catwalk high at the left with its posts, the hopper at the right, the tubes hanging
  { id: 'catwalk', plane: 'mid', box: [0, 0.33, 0.24, 0.02], tone: '#3a3c34', form: { kind: 'round', of: 'cylinderX' }, pattern: 'none' },
  { id: 'hopper', plane: 'mid', outline: [[0.74, 0.26], [0.92, 0.26], [0.88, 0.44], [0.85, 0.5], [0.81, 0.5], [0.78, 0.44]], tone: '#4a4634', form: { kind: 'round', of: 'cylinder' }, pattern: { kind: 'panels', cell: 0.03 } },
  { id: 'hopleg1', plane: 'mid', box: [0.76, 0.44, 0.01, GY - 0.44], tone: '#2c2c26', form: 'flat', pattern: 'none', group: 'leg' },
  { id: 'hopleg2', plane: 'mid', box: [0.895, 0.44, 0.01, GY - 0.44], tone: '#2c2c26', form: 'flat', pattern: 'none', group: 'leg' },
  ...[0.12, 0.44, 0.7, 0.95].map((x, i) => ({ id: `tube${i + 1}`, plane: 'mid', box: [x - 0.04, 0.2, 0.08, 0.012], tone: '#d8f4dc', role: 'light', emis: 115, form: 'flat', pattern: 'none', group: 'tube' })),
  // PLAY: the concrete floor, a worn yellow edge line
  { id: 'ground', plane: 'play', box: [0, GY, 1, 1 - GY], tone: '#3a403c', form: 'flat', pattern: { kind: 'tiles', cell: 0.05 }, cast: 'slab' },
  { id: 'edge', plane: 'play', box: [0, GY, 1, 0.008], tone: '#6a6440', form: 'flat', pattern: 'none' },
];
const brief = {
  size: [640, 360], scene: [1, 1], planes: ['mid', 'far', 'valley'], backdrop: true, seed: 41, shapes,
  light: {
    key: { azimuth: 90, elevation: 70, behind: false, color: '#b8e0c0', intensity: 0.45 },
    fill: { near: 0.36, far: 0.46 },
    haze: { color: '#2a3a34', from: 0.1, to: 0.6 },
    lamps: [0.12, 0.44, 0.7, 0.95].map((x) => ({ x, y: 0.215, radius: 0.42, color: '#c8f0d0', plane: 'mid' })).concat([
      { x: 0.5, y: 0.23, radius: 0.12, color: '#3aa8c0', plane: 'valley' }]),
    mirrors: [],
  },
  motion: [],
  regions: [
    { name: 'conduits', box: [0.27, 0.1, 0.35, 0.5], shape: 'conduit1' },
    { name: 'belt', box: [0, 0.52, 1, 0.04], shape: 'belt' },
    { name: 'hopper', box: [0.74, 0.26, 0.18, 0.24], shape: 'hopper' },
    { name: 'wall', box: [0, 0.2, 1, 0.3], shape: 'panels' },
  ],
};
writeFileSync('brief.json', JSON.stringify(brief, null, 1));
console.log(`brief.json: ${shapes.length} shapes`);
