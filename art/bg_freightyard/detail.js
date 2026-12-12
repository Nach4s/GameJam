// @ts-check
// The freight yard's own detail over the plan's masses. Every place is px of the 640x360 frame.
//   detailStage  the gantry's truss and its trolley rail, the masts' lattice and lamp grids, door bars and stencils
//                on the containers, the corporate slogan on the gantry, two tracks on the ground
//   the fast life (a train passing far off, the gantry trolley, the signal, moths at the lamps) is drawn by the game
//   at 60 fps: scripts/ambience.gd, "freightyard". This page bakes the 12 fps loop with ?fast=0.
import { rampFrom } from './engine/pixelcore.js';

export const STEEL = rampFrom([0x141014, 0x1e181c, 0x2c2428, 0x3e3438], 4);
export const AMBER = rampFrom([0x3a2a10, 0x6a5420, 0xa8842c, 0xffc070, 0xffe4b0], 5);
export const PAINT = rampFrom([0x8a8478, 0xb8b0a0], 2);
export const RAIL = rampFrom([0x1e1a1a, 0x4a423e, 0x7a6e64], 3);
export const RAIN = rampFrom([0x34405c, 0x4a5a7e, 0x6a7ca2], 3);
export const DETAIL_COLORS = [...STEEL, ...AMBER, ...PAINT, ...RAIL, ...RAIN];

const GLYPH = /** @type {Record<string, string[]>} */ ({
  A: ['010', '101', '111', '101', '101'], C: ['111', '100', '100', '100', '111'], E: ['111', '100', '110', '100', '111'],
  I: ['111', '010', '010', '010', '111'], L: ['100', '100', '100', '100', '111'], O: ['111', '101', '101', '101', '111'],
  Q: ['111', '101', '101', '111', '001'], S: ['111', '100', '111', '001', '111'], T: ['111', '010', '010', '010', '010'],
  U: ['101', '101', '101', '101', '111'], V: ['101', '101', '101', '101', '010'], Y: ['101', '101', '010', '010', '010'],
  R: ['110', '101', '110', '101', '101'], N: ['101', '111', '111', '111', '101'], M: ['101', '111', '111', '101', '101'],
  '0': ['111', '101', '101', '101', '111'], '1': ['010', '110', '010', '010', '111'], '2': ['111', '001', '111', '100', '111'],
  '4': ['101', '101', '111', '001', '001'], '7': ['111', '001', '010', '010', '010'], '-': ['000', '000', '111', '000', '000'],
  ' ': ['000', '000', '000', '000', '000'],
});
/** @param {any} pb */
function text(pb, x, y, str, scale, color) {
  for (const ch of str) {
    const g = GLYPH[ch] || GLYPH[' '];
    for (let r = 0; r < 5; r++) for (let c = 0; c < 3; c++) if (g[r][c] === '1') pb.rect(x + c * scale, y + r * scale, scale, scale, color);
    x += 4 * scale;
  }
  return x;
}

/** @param {any} B @param {number} W @param {number} H */
export function detailStage(B, W, H) {
  const zOf = (/** @type {string} */ plane) => { const p = B.stack.planes.find((/** @type {any} */ p) => p.name === B.layerOf[plane]); return p ? p.z : 0.3; };  // the play plane (layer 'surface') is not in planes: paint it near, in front of the ground's own px
  return {
    name: 'detail',
    paint(/** @type {any} */ ctx) {
      const L = ctx.layers;
      const far = L[B.layerOf.far], mid = L[B.layerOf.mid], play = L[B.layerOf.play];
      const zm = zOf('mid'), zf = zOf('far');

      // FAR: door bars on the containers (every 5-7 px a pair), a few stencilled numbers
      far.brush({ z: zf - 0.004, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (let x = 6; x < 640; x += 37) {
        for (const y of [226, 253]) { far.vline(x, y + 2, y + 23, STEEL[1]); far.vline(x + 3, y + 2, y + 23, STEEL[1]); }
      }
      text(far, 40, 258, '7041', 1, PAINT[0]); text(far, 212, 231, 'CNT-12', 1, PAINT[0]); text(far, 520, 258, '2210', 1, PAINT[0]);

      // MID: the masts' lattice (an X every 9 px) and their lamp grids
      mid.brush({ z: zm - 0.004, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (const [mx, top] of [[56, 48], [575, 41]]) {
        for (let y = top; y < 300; y += 9) { mid.line(mx - 2, y, mx + 2, y + 9, STEEL[1], 1); mid.line(mx + 2, y, mx - 2, y + 9, STEEL[1], 1); }
        mid.hline(mx - 20, mx + 18, top - 1, STEEL[2]);
      }
      // the gantry: its truss under the beam (a Warren truss), a rail for the trolley, its slogan, its legs' braces
      mid.brush({ z: zm - 0.003, occ: 0, emis: 0, nx: 0, ny: 0 });
      const gx0 = 211, gx1 = 441, gy = 97;
      mid.hline(gx0, gx1, gy + 6, AMBER[0]);
      for (let x = gx0; x < gx1; x += 12) { mid.line(x, gy + 6, x + 6, gy + 12, AMBER[0], 1); mid.line(x + 6, gy + 12, x + 12, gy + 6, AMBER[0], 1); }
      mid.hline(gx0, gx1, gy + 12, AMBER[0]);
      for (const lx of [221, 423]) for (let y = 110; y < 300; y += 14) { mid.line(lx, y, lx + 8, y + 14, AMBER[0], 1); mid.line(lx + 8, y, lx, y + 14, AMBER[0], 1); }
      mid.brush({ z: zm - 0.04, emis: 0, nx: 0, ny: 0 });
      mid.rect(236, 84, 180, 12, STEEL[0]);
      mid.brush({ z: zm - 0.045, emis: 110 });
      text(mid, 242, 85, 'VELOCITY EQUALS VALUE', 2, AMBER[3]);

      // PLAY: two tracks on the ballast: rails (lit top), sleepers
      play.brush({ z: zOf('play') - 0.002, occ: 0, emis: 0, nx: 0, ny: -0.4 });
      for (let x = 0; x < 640; x += 7) play.rect(x, 314, 4, 3, RAIL[0]);
      for (const y of [313, 318]) { play.hline(0, 639, y, RAIL[1]); play.hline(0, 639, y - 1, RAIL[2]); }
      for (let x = 3; x < 640; x += 7) play.rect(x, 332, 5, 2, RAIL[0]);
      for (const y of [331, 336]) { play.hline(0, 639, y, RAIL[1]); }
    },
  };
}

/** the 12 fps bake carries no fast life (the game draws it) @param {any} plan */
export function createLive(plan, W, H, T, fast = true) {
  return { draw() {} };
}
