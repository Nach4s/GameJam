// THE CONSTANT, intro frame "Directive": a close-up. Leo's forearm crosses the frame from the lower left, a rugged
// terminal strapped to it; the screen has just lit: SIGNAL ACQUIRED / SUBJECT: LEO-18 / DIRECTIVE: FOLLOW THE VECTOR,
// with the vector arrow. Rain beads on the glass; behind, the valley's lights out of focus. The screen is the only
// key: it lights the sleeve and the strap from inside. 640x360, one still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene intro: Directive",
  desc: "Close-up of a wrist terminal lighting up in the rain: FOLLOW THE VECTOR, with blurred valley lights behind.",
  tags: ["cutscene", "background", "rain", "night", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 9 },
};

const R = (...a) => a.map(hex);
const BACK = R("#04050a", "#070912", "#0b0e1a", "#101524", "#161d30");
const HOOD = R("#06070c", "#0c0f18", "#141a28", "#1e2638", "#2a3650", "#3a4a68");
const CASE = R("#07080b", "#101217", "#1a1d24", "#262a33", "#353a45", "#4a505c", "#646b78");
const CY = R("#04161c", "#0a2a34", "#145060", "#22808e", "#3aa8c0", "#8ae8f8", "#e8ffff");
const AMB = R("#2a1606", "#5a3010", "#9a5a1a", "#e0a040");
const VEST = R("#2a1a04", "#6a4408", "#b07a10", "#e8a818");
const SKIN = R("#1e120a", "#3a2418", "#5e3c28", "#86583c", "#a87452");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

// the forearm's axis, from off-frame lower left up to the right edge
const AX0 = -60, AY0 = 400, AX1 = 700, AY1 = 120;
const axis = (x) => AY0 + (AY1 - AY0) * (x - AX0) / (AX1 - AX0);
const half = (x) => 92 - (x + 60) * 0.045;                    // the sleeve narrows toward the wrist
const BX0 = 176, BY0 = 118, BX1 = 468, BY1 = 262;              // the terminal's case
const SX0 = 192, SY0 = 132, SX1 = 452, SY1 = 248;              // its screen
const screenAt = (x, y) => clamp(1 - Math.hypot(x - (SX0 + SX1) / 2, (y - (SY0 + SY1) / 2) * 1.4) / 330, 0, 1) ** 1.4;

function back(p) {
  S(p, 0, 0, 639, 359, (x, y) => dstep(BACK, 0.3 + y / 900 + noise2(x * 0.01, y * 0.01, 2) * 0.2, x, y, 0.8));
  // the valley's lights, out of focus: soft discs, amber and a few cyan
  for (let i = 0; i < 26; i++) {
    const x = h(i, 1) * 640, y = 30 + h(i, 2) * 200, r = 6 + h(i, 3) * 14, cy = h(i, 4) > 0.75;
    const ramp = cy ? CY : AMB;
    S(p, x - r, y - r, x + r, y + r, (px, py) => {
      const d = Math.hypot(px - x, py - y) / r;
      if (d > 1) return;
      if ((px + py) % 2 && d > 0.85) return;
      return dstep(ramp, (cy ? 0.25 : 0.3) + (d > 0.8 ? 0.15 : 0) - d * 0.1, px, py, 0.6);
    });
  }
}

function arm(p) {
  S(p, 0, 60, 639, 359, (x, y) => {
    const c = axis(x), w = half(x), d = (y - c) / w;
    if (Math.abs(d) > 1) return;
    const s = screenAt(x, y);
    const fold = noise2(x * 0.03, d * 2, 5);
    // the sleeve: rounded (lighter toward its top where the screen light falls), creased
    let v = 0.3 + (1 - Math.abs(d + 0.35)) * 0.25 + s * 0.6 + (fold > 0.62 ? 0.12 : fold < 0.3 ? -0.1 : 0);
    if (d < -0.92) return dstep(CY, 0.3 + s * 0.6, x, y);           // the rim the screen lights along the sleeve's top
    if (d > 0.8) v -= 0.12;                                        // the underside turning away
    return dstep(HOOD, v, x, y);
  });
  // the cuff
  S(p, 548, 40, 639, 260, (x, y) => {
    const c = axis(x), w = half(x) + 2, d = (y - c) / w;
    if (Math.abs(d) > 1) return;
    return dstep(HOOD, 0.45 + screenAt(x, y) * 0.4 + ((y >> 2) % 2 ? 0.05 : 0), x, y);
  });
}

function terminal(p) {
  // straps round the sleeve either side of the case
  for (const sx of [BX0 - 24, BX1 + 8]) {
    S(p, sx, 40, sx + 16, 340, (x, y) => {
      const c = axis(x), w = half(x) + 1, d = (y - c) / w;
      if (Math.abs(d) > 1) return;
      return dstep(CASE, 0.25 + screenAt(x, y) * 0.5 + (x === sx + 3 || x === sx + 12 ? 0.15 : 0), x, y);
    });
  }
  // the case: chamfered corners, a bevel lit from the screen, screws
  S(p, BX0, BY0, BX1, BY1, (x, y) => {
    const cx = Math.min(x - BX0, BX1 - x), cy = Math.min(y - BY0, BY1 - y);
    if (cx + cy < 10) return;
    const edge = cx < 3 || cy < 3;
    return dstep(CASE, 0.35 + (edge ? 0.2 : 0) + (y - BY0 < 3 ? 0.15 : 0) - (BY1 - y < 3 ? 0.15 : 0), x, y);
  });
  for (const [x, y] of [[BX0 + 8, BY0 + 8], [BX1 - 9, BY0 + 8], [BX0 + 8, BY1 - 9], [BX1 - 9, BY1 - 9]]) { p.rect(x, y, 2, 2, CASE[1]); p.px(x, y, CASE[5]); }
  // the screen
  S(p, SX0, SY0, SX1, SY1, (x, y) => {
    const v = 0.22 + screenAt(x, y) * 0.25 + ((y - SY0) % 3 === 0 ? -0.06 : 0);
    return dstep(CY, v, x, y, 0.7);
  });
  p.glow((SX0 + SX1) / 2, (SY0 + SY1) / 2, 260, CY[4], 0.18);
  const L = SX0 + 14;
  p.text("SIGNAL ACQUIRED", L, SY0 + 12, CY[5], { font: "mini", scale: 2 });
  p.text("SUBJECT: LEO-18", L, SY0 + 30, CY[4], { font: "mini", scale: 2 });
  p.text("DIRECTIVE:", L, SY0 + 54, CY[4], { font: "mini", scale: 2 });
  p.text("FOLLOW THE VECTOR", L, SY0 + 70, CY[6], { font: "big", scale: 2, shadow: CY[2] });
  // the vector, drawn large at the right of the screen
  const ax = SX1 - 46, ay = SY0 + 46;
  for (let k = 0; k < 30; k++) { p.rect(ax - 14 + k, ay + 14 - k, 3, 3, CY[6]); }
  p.rect(ax + 4, ay - 16, 14, 3, CY[6]); p.rect(ax + 15, ay - 16, 3, 14, CY[6]);
  p.glow(ax + 2, ay, 30, CY[5], 0.3);
  // a blinking cursor and a status lamp
  p.rect(L, SY1 - 14, 8, 3, CY[6]);
  p.rect(BX1 - 26, BY0 + 6, 8, 3, hex("#ff5a5a"));
  // rain beading on the glass: a bright crescent where the screen shows through, a dark core
  for (let i = 0; i < 34; i++) {
    const x = Math.round(SX0 + 6 + h(i, 11) * (SX1 - SX0 - 12)), y = Math.round(SY0 + 6 + h(i, 12) * (SY1 - SY0 - 12)), r = 1 + ((h(i, 13) * 3) | 0);
    p.rect(x - r, y - r + 1, 2 * r + 1, 2 * r, CY[2]);
    p.rect(x - r + 1, y + r, 2 * r - 1, 1, CY[6]);
    p.px(x - r + 1, y - r + 1, CY[6]);
  }
}

function rain(p) {
  for (let i = 0; i < 140; i++) {
    const x = h(i, 61) * 700 - 40, y = h(i, 62) * 400 - 30, len = 8 + ((h(i, 63) * 12) | 0), near = h(i, 64) > 0.7;
    const s = screenAt(x, y);
    for (let j = 0; j < len; j++) p.blend(Math.round(x + j * 0.25), Math.round(y + j), s > 0.3 ? CY[5] : hex("#8aa4c0"), (near ? 0.35 : 0.14) + s * 0.3);
  }
}

export function draw(p) {
  back(p);
  arm(p);
  terminal(p);
  rain(p);
}
