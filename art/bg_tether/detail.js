// @ts-check
// The tether's detail (px of the 640x360 frame): stars above the limb, the station beam's lattice and its words,
// the tether's cyan core and joint marks, a faint ring of The Apogee high at the top right. Fast life (climber pods
// riding the tether, the gravity emitters' shimmer, twinkles, a satellite crossing, the valley's lights going out
// one by one) is drawn by the game: scripts/ambience.gd, "tether".
import { rampFrom } from './engine/pixelcore.js';

export const STEEL = rampFrom([0x161a26, 0x262c3c, 0x3e4658, 0x6a7488], 4);
export const CYAN = rampFrom([0x0c2630, 0x1c5c6c, 0x3aa8c0, 0x8ae8f8], 4);
export const STAR = rampFrom([0x2a3050, 0x6a74a0, 0xd0d8f0], 3);
export const GOLD = rampFrom([0x5a4a20, 0xd4b060], 2);
export const RAIN = rampFrom([0x34405c, 0x4a5a7e, 0x6a7ca2], 3);
export const DETAIL_COLORS = [...STEEL, ...CYAN, ...STAR, ...GOLD, ...RAIN];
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
  const limbY = (/** @type {number} */ x) => 360 * (0.5 + 0.09 * 4 * (x / 640 - 0.5) ** 2);
  return {
    name: 'detail',
    paint(/** @type {any} */ ctx) {
      const L = ctx.layers, sky = L[B.layerOf.sky], far = L[B.layerOf.far], mid = L[B.layerOf.mid];
      const r = rng(17);
      // stars, never below the limb
      sky.brush({ z: 0.97, occ: 0, emis: 70, nx: 0, ny: 0 });
      for (let i = 0; i < 110; i++) {
        const x = Math.floor(r() * 640), y = 34 + Math.floor(r() * 150);
        if (y < limbY(x) - 4) sky.rect(x, y, 1, 1, r() < 0.15 ? STAR[2] : r() < 0.5 ? STAR[1] : STAR[0]);
      }
      // The Apogee's ring, faint and far, top right
      sky.brush({ z: 0.965, emis: 80 });
      for (let a = 0; a < 360; a += 0.7) {
        const t = (a * Math.PI) / 180, x = 500 + Math.cos(t) * 96, y = 92 + Math.sin(t) * 16;
        sky.rect(Math.round(x), Math.round(y), 1, 2, Math.sin(t) > 0 ? GOLD[1] : GOLD[0]);
      }
      for (let k = 0; k < 4; k++) { const t = k * Math.PI / 4; sky.line(Math.round(500 - Math.cos(t) * 94), Math.round(92 - Math.sin(t) * 15), Math.round(500 + Math.cos(t) * 94), Math.round(92 + Math.sin(t) * 15), GOLD[0], 1); }
      sky.rect(494, 86, 13, 12, GOLD[1]); sky.rect(496, 88, 9, 8, GOLD[0]);
      // cloud bands over the planet's day side (left), under the sun
      const val = L[B.layerOf.valley];
      val.brush({ z: zOf('valley') - 0.02, occ: 0, emis: 30, nx: 0, ny: 0 });
      for (let i = 0; i < 40; i++) {
        const y = 222 + Math.floor(r() * 80), x0 = Math.floor(r() * 300), len = 14 + Math.floor(r() * 60);
        for (let x = x0; x < x0 + len; x++) if (y > limbY(x) + 30) val.rect(x, y + Math.round(Math.sin(x / 11 + i) * 1.5), 1, 1, x < 200 ? STAR[2] : STAR[1]);
      }
      // the tether: a cyan core, joint marks every 20 px
      const zf = zOf('far');
      far.brush({ z: zf - 0.03, occ: 0, emis: 90, nx: 0, ny: 0 });
      far.vline(401, 0, 307, CYAN[2]);
      far.brush({ emis: 0 });
      for (let y = 6; y < 300; y += 20) far.rect(398, y, 7, 1, STEEL[3]);
      // the beam: a lattice, its words, the emitters' housings
      const zm = zOf('mid');
      mid.brush({ z: zm - 0.03, occ: 0, emis: 0, nx: 0, ny: 0 });
      trussX(mid, 0, 639, 31, 36, STEEL[1], 8);
      mid.brush({ z: zm - 0.04, emis: 110 });
      text(mid, 236, 22, 'CLIMBER STATION 6 - G ZONES', 1, CYAN[3]);
      mid.brush({ z: zm - 0.035, emis: 0 });
      // the solar wing's struts and cell lines, the dish's mast and feed
      mid.brush({ z: zm - 0.03, emis: 0 });
      mid.line(70, 36, 70, 43, STEEL[3], 1); mid.line(110, 36, 110, 43, STEEL[3], 1);
      for (let y = 46; y < 110; y += 8) mid.hline(Math.round(19 + (y - 43) * 0.12), Math.round(128 + (y - 43) * 0.12), y, STEEL[1]);
      mid.vline(582, 36, 47, STEEL[3]); mid.line(582, 66, 570, 54, STEEL[3], 1); mid.rect(568, 52, 3, 3, STEEL[3]);
      for (const ex of [154, 499]) { mid.rect(ex - 2, 29, 30, 2, STEEL[3]); mid.rect(ex - 2, 42, 30, 2, STEEL[2]); }
    },
  };
}

/** the 12 fps bake carries no fast life (the game draws it) */
export function createLive() { return { draw() {} }; }
