// @ts-check
// The floodplain's own detail over the plan's masses, and its life. Every place is px of the 640×360 frame.
//   detailStage(B, W, H)  a bake stage: the billboard's face (the corporation's vector and FOLLOW THE VECTOR), its
//                         legs, two power pylons with their sagging lines (they run on toward the tether), a valve
//                         on the standpipe, a broken chain-link fence at the right edge
//   LIVE                  the life drawn per frame, every term a pure function of t mod T: the red lamp's blink, the
//                         valley's windows going out one by one, pulses climbing the tether, the billboard's glitch
import { rampFrom } from './engine/pixelcore.js';

export const CYAN = rampFrom([0x0c2630, 0x123a48, 0x1c5c6c, 0x3aa8c0, 0x8ae8f8, 0xd0faff], 6);
export const STEEL = rampFrom([0x14141a, 0x1e1e26, 0x2a2a34, 0x3a3a46], 4);
export const RAIN = rampFrom([0x34405c, 0x4a5a7e, 0x6a7ca2], 3);
export const OFF = rampFrom([0x1c2030, 0x262c3e], 2);
export const RED = rampFrom([0x3a1016, 0xe63946, 0xff8a92], 3);
export const DETAIL_COLORS = [...CYAN, ...STEEL, ...RAIN, ...OFF, ...RED];

// 3×5 glyphs for the billboard
const GLYPH = /** @type {Record<string, string[]>} */ ({
  F: ['111', '100', '110', '100', '100'], O: ['111', '101', '101', '101', '111'], L: ['100', '100', '100', '100', '111'],
  W: ['101', '101', '101', '111', '101'], T: ['111', '010', '010', '010', '010'], H: ['101', '101', '111', '101', '101'],
  E: ['111', '100', '110', '100', '111'], V: ['101', '101', '101', '101', '010'], C: ['111', '100', '100', '100', '111'],
  R: ['110', '101', '110', '101', '101'], ' ': ['000', '000', '000', '000', '000'],
});

/** text at a whole-px scale; returns the end x @param {any} pb */
function text(pb, x, y, str, scale, color) {
  for (const ch of str) {
    const g = GLYPH[ch] || GLYPH[' '];
    for (let r = 0; r < 5; r++) for (let c = 0; c < 3; c++) if (g[r][c] === '1') pb.rect(x + c * scale, y + r * scale, scale, scale, color);
    x += 4 * scale;
  }
  return x;
}

/** a sagging line from a to b, sag px at the middle @param {any} pb */
function sagLine(pb, x0, y0, x1, y1, sag, color) {
  const n = Math.max(2, Math.ceil(Math.abs(x1 - x0) / 6));
  let px = x0, py = y0;
  for (let i = 1; i <= n; i++) {
    const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t + sag * 4 * t * (1 - t);
    pb.line(Math.round(px), Math.round(py), Math.round(x), Math.round(y), color, 1);
    px = x; py = y;
  }
}

/** a lattice pylon standing on (x, foot), its top at top @param {any} pb */
function pylon(pb, x, foot, top, color) {
  const hw0 = 11, hw1 = 2, h = foot - top;
  const at = (/** @type {number} */ y) => hw1 + (hw0 - hw1) * ((y - top) / h);
  pb.line(x - hw0, foot, x - hw1, top, color, 1); pb.line(x + hw0, foot, x + hw1, top, color, 1);
  let y = foot;                                    // X braces, each bay a little shorter going up
  while (y > top + 10) {
    const y2 = y - Math.max(8, Math.round((y - top) * 0.22));
    pb.line(Math.round(x - at(y)), y, Math.round(x + at(y2)), y2, color, 1);
    pb.line(Math.round(x + at(y)), y, Math.round(x - at(y2)), y2, color, 1);
    pb.hline(Math.round(x - at(y2)), Math.round(x + at(y2)), y2, color);
    y = y2;
  }
  // the arms: a wide one and a short one, insulators hanging from the tips
  for (const [ay, aw] of [[top + 8, 17], [top + 18, 12]]) {
    pb.hline(x - aw, x + aw, ay, color); pb.line(x - aw, ay, x - 2, ay - 4, color, 1); pb.line(x + aw, ay, x + 2, ay - 4, color, 1);
    pb.vline(x - aw, ay, ay + 3, color); pb.vline(x + aw, ay, ay + 3, color);
  }
  pb.vline(x, top - 4, top, color);
  return { arms: [[x - 17, top + 11], [x + 17, top + 11], [x - 12, top + 21], [x + 12, top + 21]] };
}

/** @param {any} B @param {number} W @param {number} H */
export function detailStage(B, W, H) {
  const zOf = (/** @type {string} */ plane) => B.stack.planes.find((/** @type {any} */ p) => p.name === B.layerOf[plane])?.z ?? 0.5;
  return {
    name: 'detail',
    paint(/** @type {any} */ ctx) {
      const L = ctx.layers;
      const far = L[B.layerOf.far], mid = L[B.layerOf.mid], fore = L[B.layerOf.fore];

      // FAR: two pylons; their lines sag across and run on, rising toward the tether on the right
      far.brush({ z: zOf('far') - 0.01, occ: 0, emis: 0, nx: 0, ny: 0 });
      const A = pylon(far, 112, 250, 150, STEEL[2]), Bp = pylon(far, 332, 254, 156, STEEL[2]);
      for (let i = 0; i < 4; i++) {
        const a = A.arms[i], b = Bp.arms[i];
        sagLine(far, a[0], a[1] + 3, b[0], b[1] + 3, 9 + i, STEEL[1]);
        sagLine(far, b[0], b[1] + 3, 566, 214 + i * 2, 6 + i, STEEL[1]);      // on to the tether's foot
        sagLine(far, 0, 176 + i * 4, a[0], a[1] + 3, 7, STEEL[1]);
      }

      // MID: the billboard's face, then its legs
      const bx = 410, by = 108, bw = 141, bh = 40, z = zOf('mid');
      mid.brush({ z: z - 0.004, occ: 0, emis: 18, nx: 0, ny: 0 });
      mid.rect(bx, by, bw, bh, CYAN[1]);
      for (let y = by + 1; y < by + bh; y += 3) mid.hline(bx, bx + bw - 1, y, CYAN[0]);   // scan lines
      mid.brush({ z: z - 0.006, emis: 150 });
      // the vector: an arrow rising to the right, the corporation's mark
      mid.line(418, 141, 433, 116, CYAN[4], 2);
      mid.line(425, 116, 434, 116, CYAN[4], 2); mid.line(434, 116, 434, 125, CYAN[4], 2);
      mid.brush({ emis: 120 });
      text(mid, 446, 116, 'FOLLOW THE', 2, CYAN[4]);
      text(mid, 446, 131, 'VECTOR', 2, CYAN[4]);
      mid.brush({ emis: 90 });
      mid.rect(498, 133, 46, 2, CYAN[3]); mid.rect(498, 138, 30, 2, CYAN[3]);           // a line of small print
      mid.brush({ z: z + 0.004, emis: 0, nx: -0.3, ny: 0 });
      for (const lx of [444, 516]) { mid.rect(lx, 151, 3, 45, STEEL[2]); mid.rect(lx + 1, 151, 1, 45, STEEL[3]); }
      mid.line(447, 156, 516, 190, STEEL[1], 1); mid.line(516, 156, 447, 190, STEEL[1], 1);
      mid.hline(447, 516, 156, STEEL[2]);

      // FORE: a valve wheel on the standpipe and a pipe stub; a torn chain-link fence at the right edge
      const zf = zOf('fore');
      fore.brush({ z: zf, occ: 0, emis: 0, nx: 0, ny: 0 });
      for (let a = 0; a < 24; a++) {                   // the wheel: a ring with four spokes
        const t = (a / 24) * Math.PI * 2;
        fore.rect(Math.round(22 + Math.cos(t) * 7), Math.round(206 + Math.sin(t) * 7), 2, 2, STEEL[1]);
      }
      fore.line(15, 206, 29, 206, STEEL[1], 1); fore.line(22, 199, 22, 213, STEEL[1], 1);
      fore.rect(14, 118, 22, 7, STEEL[1]); fore.rect(34, 116, 4, 11, STEEL[1]);
      for (let x = 586; x < 620; x += 5) {             // fence mesh: diagonals both ways, its top edge torn
        const top = 238 + ((x * 7) % 11);
        fore.line(x, top, x + 14, 308, STEEL[0], 1);
        fore.line(x + 14, top + 3, x, 308, STEEL[0], 1);
      }
      fore.hline(584, 620, 236, STEEL[1]); fore.rect(584, 236, 2, 72, STEEL[1]);
    },
  };
}

/** per-frame life; all from t (s) and the loop T @param {any} plan */
export function createLive(plan, W, H, T, fast = true) {
  const wins = plan.shapes.filter((/** @type {any} */ s) => /^win\d/.test(s.id)).map((/** @type {any} */ s) => {
    const b = s.shape.box; return [Math.round(b[0] * W), Math.round(b[1] * H), Math.max(2, Math.round(b[2] * W)), Math.max(1, Math.round(b[3] * H))];
  });
  const frac = (/** @type {number} */ v) => v - Math.floor(v);
  return {
    /** the red lamp: on 3/4 of each half loop @param {number} t */
    redOn: (t) => frac((2 * t) / T) < 0.6,
    /** the billboard glitch: 2 frames at 12 fps once per loop @param {number} t */
    glitch: (t) => { const k = frac(t / T); return k >= 0.5 && k < 0.5 + 2 / 12 / T; },
    /** the drone's place: an ellipse once per loop @param {number} t */
    drone: (t) => { const a = (t / T) * Math.PI * 2; return [Math.round(350 + Math.cos(a) * 46), Math.round(58 + Math.sin(a) * 9)]; },
    /** @param {any} fx @param {number} t */
    draw(fx, t) {
      // the red lamp's body dark while off
      if (!this.redOn(t)) fx.rect(77, 248, 8, 6, RED[0], 1);
      // windows: every third one goes out for a quarter of the loop, each at its own moment
      wins.forEach((w, i) => { if (i % 3 === 0 && frac(t / T + i * 0.137) < 0.25) fx.rect(w[0], w[1], w[2], w[3], OFF[1], 1); });
      // the fast movers (pulses, scan bar, drone) are drawn by the game at 60 fps when fast is off
      if (fast) for (let k = 0; k < 2; k++) {
        const p = frac(t / T * 2 + k * 0.5), y = Math.round(216 - p * 154);
        fx.rect(566, y, 2, 3, CYAN[4], 1); fx.rect(566, y + 3, 2, 2, CYAN[3], 1);
      }
      // a scan bar sweeping down the billboard's face, once per loop
      if (fast) fx.rect(411, 108 + Math.floor(frac(t / T) * 40), 139, 1, CYAN[2], 1);
      // the corporate drone: a slow loop over the floodplain, its belly lamp blinking, a cold light under it
      const d = this.drone(t);
      if (fast) fx.rect(d[0] - 5, d[1], 11, 3, RAIN[0], 1); fx.rect(d[0] - 4, d[1], 9, 1, RAIN[2], 1); fx.rect(d[0] - 8, d[1] - 1, 4, 1, RAIN[1], 1); fx.rect(d[0] + 5, d[1] - 1, 4, 1, RAIN[1], 1);
      if (fast) fx.rect(d[0] - 1, d[1] + 3, 3, 1, frac(t / T * 4) < 0.5 ? CYAN[4] : CYAN[1], 1);
      // the billboard glitch: two dark bands across its face
      if (this.glitch(t)) { fx.rect(410, 116, 141, 4, CYAN[0], 1); fx.rect(410, 132, 141, 3, CYAN[0], 1); }
    },
  };
}
export const LIVE = null;
