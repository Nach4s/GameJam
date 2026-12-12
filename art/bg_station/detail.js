// @ts-check
// The station's detail (px of the 640x360 frame): stars, the ring's warm windows, the neon name, downlights in the
// beam, gold inlay on the wall below the sill. Fast life (the debris belt glinting as it turns, shuttles' lights
// docking, the planet's terminator shimmer, the neon's hum) is drawn by the game: scripts/ambience.gd, "station".
import { rampFrom } from './engine/pixelcore.js';

export const GOLD = rampFrom([0x3a2e1c, 0x8a6a30, 0xc8a050, 0xf4d35e, 0xfff0b0], 5);
export const STAR = rampFrom([0x2a3050, 0x6a74a0, 0xd0d8f0], 3);
export const WARM = rampFrom([0x6a4a20, 0xf0c070], 2);
export const OCEAN = rampFrom([0x1a3a66, 0x2a5a94, 0x3c7cbc, 0x6aa4dc], 4);
export const CYAN = rampFrom([0x0c2630, 0x3aa8c0, 0x8ae8f8], 3);
export const LIMB = rampFrom([0x3a6ab0, 0x7ab0f0, 0xc8e4ff], 3);
export const RAIN = rampFrom([0x34405c, 0x4a5a7e, 0x6a7ca2], 3);
export const DETAIL_COLORS = [...GOLD, ...STAR, ...WARM, ...LIMB, ...OCEAN, ...CYAN, ...RAIN];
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
      const L = ctx.layers, sky = L[B.layerOf.sky], far = L[B.layerOf.far], mid = L[B.layerOf.mid];
      const r = rng(29);
      // stars: outside the planet's disc (centre -0.4+0.5=0.1 → 64 px, 0.45+0.63=1.08 → 389 px; radii 320, 454)
      sky.brush({ z: 0.97, occ: 0, emis: 70, nx: 0, ny: 0 });
      for (let i = 0; i < 120; i++) {
        const x = Math.floor(r() * 640), y = 24 + Math.floor(r() * 256);
        if (((x - 64) / 320) ** 2 + ((y - 389) / 227) ** 2 > 1.05) sky.rect(x, y, 1, 1, r() < 0.15 ? STAR[2] : r() < 0.5 ? STAR[1] : STAR[0]);
      }
      // cloud bands across the planet's face (inside its disc), and the night side's edge at the right
      const val = L[B.layerOf.sky];   // the planet is painted at sky depth: unlit, it keeps its own bright colours
      val.brush({ z: zOf('valley') - 0.02, occ: 0, emis: 20, nx: 0, ny: 0 });
      const inDisc = (/** @type {number} */ x, /** @type {number} */ y) => ((x - 64) / 318) ** 2 + ((y - 389) / 225) ** 2 < 0.97;
      // the ocean: lit toward the upper right (the sun), darker to the lower left, in ordered-dither steps
      val.brush({ z: 0.975, occ: 0, emis: 0, nx: 0, ny: 0 });
      const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
      for (let y = 160; y < 282; y++) for (let x = 0; x < 390; x++) {
        if (!inDisc(x, y)) continue;
        const u = Math.max(0, Math.min(1, 0.25 + (x / 390) * 0.55 - (y - 160) / 122 * 0.45));
        const v = u * 3 + BAYER[(y & 3) * 4 + (x & 3)] / 16 - 0.5;
        val.rect(x, y, 1, 1, OCEAN[Math.max(0, Math.min(3, Math.round(v)))]);
      }
      val.brush({ z: 0.974, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (let i = 0; i < 60; i++) {
        const y = 170 + Math.floor(r() * 110), x0 = Math.floor(r() * 340), len = 10 + Math.floor(r() * 46);
        for (let x = x0; x < x0 + len; x++) { const yy = y + Math.round(Math.sin(x / 9 + i) * 1.5); if (inDisc(x, yy)) val.rect(x, yy, 1, 1, r() < 0.5 ? LIMB[2] : STAR[2]); }
      }
      // the limb: a bright line round the disc, brightest toward the sun (upper right), a softer one outside it
      val.brush({ z: 0.973, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (let a = 0; a < 360; a += 0.25) {
        const t = (a * Math.PI) / 180, x = 64 + Math.cos(t) * 318, y = 389 - Math.sin(t) * 225;
        if (y < 280 && x >= 0 && x < 640) {
          const k = Math.max(0, Math.cos(t - 0.9));
          val.rect(Math.round(x), Math.round(y), 1, 1, k > 0.6 ? LIMB[2] : LIMB[1]);
          if (k > 0.3) val.rect(Math.round(64 + Math.cos(t) * 321), Math.round(389 - Math.sin(t) * 228), 1, 1, LIMB[0]);
        }
      }
      // the ring's windows: rows of warm points along its arc
      far.brush({ z: zOf('far') - 0.03, occ: 0, emis: 100, nx: 0, ny: 0 });
      for (let a = 186; a < 354; a += 0.9) {
        const t = (a * Math.PI) / 180, x = 0.55 * 640 + Math.cos(t) * 0.6 * 640, y = -0.05 * 360 - Math.sin(t) * 0.185 * 360;
        if (r() < 0.85 && y > 22) far.rect(Math.round(x), Math.round(y), 1, 1, r() < 0.3 ? WARM[0] : WARM[1]);
      }
      // the neon name, the downlights, the inlay
      const zm = zOf('mid');
      mid.brush({ z: zm - 0.05, occ: 0, emis: 125, nx: 0, ny: 0 });
      text(mid, 280, 6, 'THE APOGEE', 2, GOLD[4]);
      for (const x of [96, 196, 444, 538]) mid.rect(x, 20, 8, 2, GOLD[3]);
      // the chandeliers' chains and drops; the holo-ad's words
      mid.brush({ z: zm - 0.04, emis: 0 });
      for (const cx of [102, 538]) { mid.vline(cx, 24, 39, GOLD[1]); for (let k = -2; k <= 2; k++) mid.rect(cx + k * 4, 60 + Math.abs(k) * -2 + 2, 1, 3, GOLD[3]); }
      mid.brush({ z: zm - 0.05, emis: 120 });
      text(mid, 466, 80, 'WELCOME', 2, CYAN[2]);
      text(mid, 466, 93, 'TO THE TOP', 2, CYAN[2]);
      mid.hline(456, 607, 75, CYAN[1]); mid.hline(456, 607, 112, CYAN[1]);
      mid.brush({ z: zm - 0.04, emis: 0 });
      mid.hline(0, 639, 294, GOLD[1]); mid.hline(0, 639, 300, GOLD[0]);
      for (let x = 40; x < 640; x += 80) mid.rect(x, 289, 2, 15, GOLD[1]);
    },
  };
}

/** the 12 fps bake carries no fast life (the game draws it) */
export function createLive() { return { draw() {} }; }
