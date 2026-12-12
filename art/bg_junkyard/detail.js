// @ts-check
// The scrapyard's own detail over the plan's masses. Every place is px of the 640x360 frame.
//   detailStage  the cranes' lattice (mast, jib, counter-jib) and their tie-back cables, the sign's text and legs,
//                scrap on the ground. The hooks and their cables, the welder's flashes, dust and birds are drawn by
//                the game at 60 fps (scripts/ambience.gd, "junkyard"); this page bakes the 12 fps loop with ?fast=0.
import { rampFrom } from './engine/pixelcore.js';

export const RUST = rampFrom([0x2a2014, 0x4a3818, 0x7a5a1c, 0xa8802c], 4);
export const STEEL = rampFrom([0x1c1a1e, 0x2a282c, 0x3e3a3c, 0x5a5452], 4);
export const CYAN = rampFrom([0x0c2630, 0x1c5c6c, 0x3aa8c0, 0x8ae8f8], 4);
export const RAIN = rampFrom([0x34405c, 0x4a5a7e, 0x6a7ca2], 3);
export const DETAIL_COLORS = [...RUST, ...STEEL, ...CYAN, ...RAIN];

const GLYPH = /** @type {Record<string, string[]>} */ ({
  A: ['010', '101', '111', '101', '101'], B: ['110', '101', '110', '101', '110'], C: ['111', '100', '100', '100', '111'],
  D: ['110', '101', '101', '101', '110'], E: ['111', '100', '110', '100', '111'], H: ['101', '101', '111', '101', '101'],
  O: ['111', '101', '101', '101', '111'], R: ['110', '101', '110', '101', '101'], S: ['111', '100', '111', '001', '111'],
  T: ['111', '010', '010', '010', '010'], V: ['101', '101', '101', '101', '010'], Y: ['101', '101', '010', '010', '010'],
  ' ': ['000', '000', '000', '000', '000'],
});
/** @param {any} pb */
function text(pb, x, y, str, scale, color) {
  for (const ch of str) {
    const g = GLYPH[ch] || GLYPH[' '];
    for (let r = 0; r < 5; r++) for (let c = 0; c < 3; c++) if (g[r][c] === '1') pb.rect(x + c * scale, y + r * scale, scale, scale, color);
    x += 4 * scale;
  }
}

/** a horizontal lattice: top and bottom chords and a zigzag between @param {any} pb */
function trussX(pb, x0, x1, y0, y1, color, step = 8) {
  pb.hline(x0, x1, y0, color); pb.hline(x0, x1, y1, color);
  for (let x = x0, up = true; x < x1; x += step / 2, up = !up) pb.line(x, up ? y1 : y0, Math.min(x1, x + step / 2), up ? y0 : y1, color, 1);
}
/** a vertical lattice @param {any} pb */
function trussY(pb, x0, x1, y0, y1, color, step = 10) {
  pb.vline(x0, y0, y1, color); pb.vline(x1, y0, y1, color);
  for (let y = y0, l = true; y < y1; y += step / 2, l = !l) pb.line(l ? x0 : x1, y, l ? x1 : x0, Math.min(y1, y + step / 2), color, 1);
}

/** @param {any} B @param {number} W @param {number} H */
export function detailStage(B, W, H) {
  const zOf = (/** @type {string} */ plane) => { const p = B.stack.planes.find((/** @type {any} */ p) => p.name === B.layerOf[plane]); return p ? p.z : 0.3; };
  return {
    name: 'detail',
    paint(/** @type {any} */ ctx) {
      const L = ctx.layers;
      const far = L[B.layerOf.far], mid = L[B.layerOf.mid], play = L[B.layerOf.play];
      const zm = zOf('mid'), zf = zOf('far');

      // the big crane: lattice over its mast and jib, the tie-backs from the mast's peak
      mid.brush({ z: zm - 0.03, occ: 0, emis: 0, nx: 0, ny: 0 });
      trussY(mid, 87, 98, 56, 306, RUST[1]);
      trussX(mid, 20, 364, 46, 53, RUST[1]);
      mid.line(92, 30, 92, 45, RUST[2], 1); mid.line(91, 30, 93, 30, RUST[2], 1);           // the peak
      mid.line(92, 30, 360, 46, STEEL[1], 1); mid.line(92, 30, 230, 46, STEEL[1], 1);       // tie-backs
      mid.line(92, 30, 24, 46, STEEL[1], 1);
      mid.rect(300, 54, 10, 3, STEEL[2]);                                                    // the trolley (the hook hangs from it)
      // the far crane: lighter lattice
      far.brush({ z: zf - 0.02, occ: 0, emis: 0, nx: 0, ny: 0 });
      trussY(far, 506, 513, 91, 276, RUST[0], 8);
      trussX(far, 398, 633, 85, 90, RUST[0], 6);
      far.line(510, 70, 400, 85, STEEL[1], 1); far.line(510, 70, 630, 85, STEEL[1], 1); far.vline(510, 70, 85, RUST[1]);

      // the sign: its words, its legs
      mid.brush({ z: zm - 0.05, occ: 0, emis: 120, nx: 0, ny: 0 });
      text(mid, 396, 116, 'EVERY DEBT', 2, CYAN[3]);
      text(mid, 388, 129, 'HAS A VECTOR', 2, CYAN[3]);
      mid.brush({ z: zm - 0.02, emis: 0 });
      for (const lx of [392, 476]) { mid.rect(lx, 146, 3, 162, STEEL[1]); mid.vline(lx + 1, 146, 307, STEEL[2]); }

      // scrap on the ground: low bits, a pipe, a wheel rim, plates
      play.brush({ z: zOf('play') - 0.002, occ: 0, emis: 0, nx: 0, ny: -0.3 });
      let s = 5;
      const r = () => ((s = (s * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
      for (let i = 0; i < 40; i++) {
        const x = Math.floor(r() * 636), y = 312 + Math.floor(r() * 44), w = 2 + Math.floor(r() * 5);
        play.rect(x, y, w, 1 + Math.floor(r() * 2), r() < 0.5 ? STEEL[2] : RUST[1]);
      }
      play.hline(150, 190, 316, STEEL[3]); play.hline(150, 190, 317, STEEL[1]);
    },
  };
}

/** the 12 fps bake carries no fast life (the game draws it) */
export function createLive() { return { draw() {} }; }
