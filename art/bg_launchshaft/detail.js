// @ts-check
// The launch shaft's detail (px of the 640x360 frame): the towers' lattice and platforms, the cable bundles sagging
// between them, stars in the shaft's mouth, hazard bands on the ring ledges, the slogan on the panel, the glow
// showing through the deck's grating. Fast life (beacons sweeping, sparks and drips falling, a lift cage riding
// the left tower, vents puffing, the countdown) is drawn by the game: scripts/ambience.gd, "launchshaft".
import { rampFrom } from './engine/pixelcore.js';

export const STEEL = rampFrom([0x161012, 0x241c1e, 0x3a2e2e, 0x5a4644], 4);
export const HOT = rampFrom([0x4a1a10, 0xa8401a, 0xff8a3a, 0xffd090], 4);
export const RED = rampFrom([0x3a1016, 0xe63946, 0xff8a92], 3);
export const STAR = rampFrom([0x3a4060, 0xa0a8d0], 2);
export const RAIN = rampFrom([0x34405c, 0x4a5a7e, 0x6a7ca2], 3);
export const DETAIL_COLORS = [...STEEL, ...HOT, ...RED, ...STAR, ...RAIN];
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
      const L = ctx.layers, sky = L[B.layerOf.sky], val = L[B.layerOf.valley], far = L[B.layerOf.far], mid = L[B.layerOf.mid], play = L[B.layerOf.play];
      const r = rng(7);
      // stars in the mouth
      sky.brush({ z: 0.97, occ: 0, emis: 60, nx: 0, ny: 0 });
      for (let i = 0; i < 26; i++) sky.rect(180 + Math.floor(r() * 280), 1 + Math.floor(r() * 22), 1, 1, r() < 0.3 ? STAR[1] : STAR[0]);
      // the far wall's ribs: an upright pilaster every 48 px, lit on its left (the glow comes from below-left of
      // centre), a dark slot on its right, form joints every 40 px
      val.brush({ z: zOf('valley') - 0.01, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (let x = 8; x < 640; x += 48) {
        val.rect(x, 25, 14, 282, STEEL[2]); val.vline(x, 25, 306, STEEL[3]); val.vline(x + 1, 25, 306, STEEL[3]); val.rect(x + 14, 25, 4, 282, STEEL[0]);
        for (let y = 60; y < 300; y += 40) val.hline(x, x + 13, y, STEEL[1]);
      }
      // hazard bands on the ring ledges
      val.brush({ z: zOf('valley') - 0.02, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (const y of [98, 203]) for (let x = 0; x < 640; x += 10) val.rect(x, y, 5, 3, HOT[0]);
      // the towers: lattice, a platform every 56 px with a short rail, the lift's rails
      const zf = zOf('far');
      far.brush({ z: zf - 0.03, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (const [x0, x1] of [[38, 67], [573, 602]]) {
        trussY(far, x0, x1, 18, 307, STEEL[0], 12);
        for (let y = 46; y < 300; y += 56) { far.rect(x0 - 6, y, x1 - x0 + 13, 3, STEEL[2]); far.hline(x0 - 6, x1 + 6, y - 6, STEEL[1]); }
      }
      far.vline(72, 18, 307, STEEL[2]); far.vline(76, 18, 307, STEEL[2]);
      // cable bundles sagging across the shaft between the towers
      val.brush({ z: zOf('valley') - 0.03, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (let i = 0; i < 3; i++) { sag(val, 70, 40 + i * 3, 571, 44 + i * 3, 30 + i * 6, STEEL[0]); }
      // the rocket: hazard band, portholes, its name down the body, the umbilical hoses
      const zr = zf - 0.045;
      far.brush({ z: zr, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (let x = 285; x < 355; x += 8) far.rect(x, 150, 4, 6, HOT[1]);
      far.hline(285, 354, 149, STEEL[1]); far.hline(285, 354, 156, STEEL[1]);
      for (const y of [92, 116]) { far.rect(296, y, 5, 5, STEEL[0]); far.rect(297, y + 1, 3, 3, RED[0]); }
      far.brush({ z: zr, emis: 60 });
      let ty = 170;
      for (const ch of 'APOGEE') { text(far, 322, ty, ch, 2, RED[1]); ty += 13; }
      far.brush({ z: zr, emis: 0 });
      far.hline(285, 354, 255, STEEL[2]); far.rect(285, 256, 70, 3, STEEL[1]);
      const zm2 = zOf('mid') - 0.03;
      mid.brush({ z: zm2, occ: 0, emis: 0, nx: 0, ny: 0 });
      sag(mid, 70, 113, 284, 120, 14, STEEL[0]); sag(mid, 70, 115, 284, 123, 18, STEEL[1]);
      sag(mid, 70, 214, 284, 220, 12, STEEL[0]);
      sag(mid, 356, 156, 572, 157, 16, STEEL[0]); sag(mid, 356, 158, 572, 160, 20, STEEL[1]);
      // the panel's slogan
      const zm = zOf('mid');
      mid.brush({ z: zm - 0.04, occ: 0, emis: 120, nx: 0, ny: 0 });
      text(mid, 118, 69, 'FUEL IS DEBT', 2, RED[2]);
      // the glow through the deck's grating: rows of hot slits, brighter at the middle
      play.brush({ z: zOf('play') - 0.002, occ: 0, emis: 45, nx: 0, ny: -0.5 });
      for (let row = 0; row < 5; row++) for (let x = (row % 2) * 4; x < 640; x += 8) {
        const k = 1 - Math.abs(x - 320) / 360;
        if (r() < 0.08 + 0.45 * k * k) play.rect(x, 314 + row * 9, 3, 1, k > 0.75 ? HOT[2] : HOT[1]);
      }
    },
  };
}

/** the 12 fps bake carries no fast life (the game draws it) */
export function createLive() { return { draw() {} }; }
