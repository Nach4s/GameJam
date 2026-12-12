// @ts-check
// The sorting plant's detail over the plan's masses (px of the 640x360 frame): the conduits' cyan cores and
// brackets, the belt's rollers and legs, the catwalk's railing and hangers, the tubes' wires, the hopper's hazard
// band and chute, the slogan, the clerestory's mullions. Its fast life (boxes riding the belt, energy pulses
// climbing the conduits, a tube flickering, steam) is drawn by the game: scripts/ambience.gd, "sortingplant".
import { rampFrom } from './engine/pixelcore.js';

export const STEEL = rampFrom([0x141a18, 0x202824, 0x323a34, 0x4a524a], 4);
export const CYAN = rampFrom([0x0c2630, 0x1c5c6c, 0x3aa8c0, 0x8ae8f8], 4);
export const HAZ = rampFrom([0x1a1810, 0xa8902c], 2);
export const RAIN = rampFrom([0x34405c, 0x4a5a7e, 0x6a7ca2], 3);
export const DETAIL_COLORS = [...STEEL, ...CYAN, ...HAZ, ...RAIN];
// 3x5 capitals and digits, shared by the backdrop pages (copied into each detail.js: a page serves only its own folder)
const GLYPH = /** @type {Record<string, string[]>} */ ({
  A: ['010', '101', '111', '101', '101'], B: ['110', '101', '110', '101', '110'], C: ['111', '100', '100', '100', '111'],
  D: ['110', '101', '101', '101', '110'], E: ['111', '100', '110', '100', '111'], F: ['111', '100', '110', '100', '100'],
  G: ['111', '100', '101', '101', '111'], H: ['101', '101', '111', '101', '101'], I: ['111', '010', '010', '010', '111'],
  J: ['001', '001', '001', '101', '111'], K: ['101', '101', '110', '101', '101'], L: ['100', '100', '100', '100', '111'],
  M: ['101', '111', '111', '101', '101'], N: ['101', '111', '111', '111', '101'], O: ['111', '101', '101', '101', '111'],
  P: ['111', '101', '111', '100', '100'], Q: ['111', '101', '101', '111', '001'], R: ['110', '101', '110', '101', '101'],
  S: ['111', '100', '111', '001', '111'], T: ['111', '010', '010', '010', '010'], U: ['101', '101', '101', '101', '111'],
  V: ['101', '101', '101', '101', '010'], W: ['101', '101', '111', '111', '101'], X: ['101', '101', '010', '101', '101'],
  Y: ['101', '101', '010', '010', '010'], Z: ['111', '001', '010', '100', '111'],
  '0': ['111', '101', '101', '101', '111'], '1': ['010', '110', '010', '010', '111'], '2': ['111', '001', '111', '100', '111'],
  '3': ['111', '001', '111', '001', '111'], '4': ['101', '101', '111', '001', '001'], '5': ['111', '100', '111', '001', '111'],
  '6': ['111', '100', '111', '101', '111'], '7': ['111', '001', '010', '010', '010'], '8': ['111', '101', '111', '101', '111'],
  '9': ['111', '101', '111', '001', '111'], '-': ['000', '000', '111', '000', '000'], ':': ['000', '010', '000', '010', '000'],
  '.': ['000', '000', '000', '000', '010'], ' ': ['000', '000', '000', '000', '000'],
});
/** text at a whole-px scale @param {any} pb */
function text(pb, x, y, str, scale, color) {
  for (const ch of str) {
    const g = GLYPH[ch] || GLYPH[' '];
    for (let r = 0; r < 5; r++) for (let c = 0; c < 3; c++) if (g[r][c] === '1') pb.rect(x + c * scale, y + r * scale, scale, scale, color);
    x += 4 * scale;
  }
  return x;
}
/** a horizontal lattice @param {any} pb */
function trussX(pb, x0, x1, y0, y1, color, step = 8) {
  pb.hline(x0, x1, y0, color); pb.hline(x0, x1, y1, color);
  for (let x = x0, up = true; x < x1; x += step / 2, up = !up) pb.line(Math.round(x), up ? y1 : y0, Math.round(Math.min(x1, x + step / 2)), up ? y0 : y1, color, 1);
}
/** a vertical lattice @param {any} pb */
function trussY(pb, x0, x1, y0, y1, color, step = 10) {
  pb.vline(x0, y0, y1, color); pb.vline(x1, y0, y1, color);
  for (let y = y0, l = true; y < y1; y += step / 2, l = !l) pb.line(l ? x0 : x1, Math.round(y), l ? x1 : x0, Math.round(Math.min(y1, y + step / 2)), color, 1);
}
/** a sagging line @param {any} pb */
function sag(pb, x0, y0, x1, y1, s, color) {
  const n = Math.max(2, Math.ceil(Math.abs(x1 - x0) / 5));
  let px = x0, py = y0;
  for (let i = 1; i <= n; i++) {
    const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t + s * 4 * t * (1 - t);
    pb.line(Math.round(px), Math.round(py), Math.round(x), Math.round(y), color, 1); px = x; py = y;
  }
}
/** seeded 0..1 */
function rng(seed) { let s = seed; return () => ((s = (s * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff); }

/** @param {any} B @param {number} W @param {number} H */
export function detailStage(B, W, H) {
  const zOf = (/** @type {string} */ plane) => { const p = B.stack.planes.find((/** @type {any} */ p) => p.name === B.layerOf[plane]); return p ? p.z : 0.3; };
  return {
    name: 'detail',
    paint(/** @type {any} */ ctx) {
      const L = ctx.layers, sky = L[B.layerOf.sky], val = L[B.layerOf.valley], far = L[B.layerOf.far], mid = L[B.layerOf.mid];
      // the clerestory's mullions
      sky.brush({ z: 0.96, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (let x = 26; x <= 615; x += 42) sky.vline(x, 18, 49, STEEL[1]);
      sky.hline(26, 615, 33, STEEL[1]);
      // the slogan board
      val.brush({ z: zOf('valley') - 0.02, occ: 0, emis: 120, nx: 0, ny: 0 });
      text(val, 281, 74, 'EFFICIENCY', 2, CYAN[3]);
      text(val, 281, 85, 'IS LOYALTY', 2, CYAN[3]);
      // the conduits: a cyan core down each, brackets every 28 px
      const zf = zOf('far');
      for (const cx of [181, 210, 389]) {
        far.brush({ z: zf - 0.03, occ: 0, emis: 90, nx: 0, ny: 0 });
        far.vline(cx, 0, 250, CYAN[1]); far.vline(cx + 1, 0, 250, CYAN[2]);
        far.brush({ z: zf - 0.035, emis: 0 });
        for (let y = 20; y < 250; y += 28) far.rect(cx - 9, y, 19, 2, STEEL[2]);
      }
      // the belt: rollers, legs down to the floor
      far.brush({ z: zf - 0.02, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (let x = 2; x < 640; x += 6) far.rect(x, 194, 2, 2, STEEL[0]);
      for (let x = 20; x < 640; x += 64) { far.rect(x, 197, 3, 110, STEEL[1]); far.line(x + 3, 210, x + 20, 197, STEEL[1], 1); }
      // MID: the catwalk's railing and hangers; the tubes' wires; the hopper's band and chute
      const zm = zOf('mid');
      mid.brush({ z: zm - 0.03, occ: 0, emis: 0, nx: 0, ny: 0 });
      mid.hline(0, 153, 104, STEEL[3]); mid.hline(0, 153, 111, STEEL[2]);
      for (let x = 4; x < 154; x += 12) mid.vline(x, 104, 118, STEEL[2]);
      for (const hx of [40, 130]) mid.vline(hx, 0, 104, STEEL[1]);
      for (const tx of [77, 282, 448, 608]) { mid.vline(tx - 18, 0, 71, STEEL[1]); mid.vline(tx + 18, 0, 71, STEEL[1]); }
      for (let x = 478; x < 586; x += 6) { mid.line(x, 101, x + 3, 96, HAZ[1], 2); }
      mid.hline(478, 586, 95, HAZ[0]); mid.hline(478, 586, 102, HAZ[0]);
      mid.rect(522, 180, 14, 24, STEEL[2]); mid.rect(524, 204, 10, 4, STEEL[1]);
    },
  };
}

/** the 12 fps bake carries no fast life (the game draws it) */
export function createLive() { return { draw() {} }; }
