// THE CONSTANT, cutscene 6 "Blackout Below". Inside a capsule climbing the tether, violet with the gravity
// field's light. Through a big round port: above, the Apogee's ring blazing gold; far below, the valley as a grid
// of lights, and the dark eating it block by block from the left. Leo stands side-on at the port, close, his face
// lit gold from above. 640x360, one still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene 6: Blackout Below",
  desc: "From a tether capsule's port: the gold ring blazes above while the valley's lights go out block by block below; Leo watches.",
  tags: ["cutscene", "background", "night", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 41 },
};

const R = (...a) => a.map(hex);
const CAB = R("#06040c", "#0c0816", "#140e22", "#1e1630", "#2a2042", "#382c56", "#4a3a6c");
const SPACE = R("#020308", "#05060e", "#090b18", "#0e1222", "#141a30");
const GOLD = R("#3a2408", "#7a4e10", "#c08420", "#f0bc48", "#fff0b0", "#ffffff");
const AMB = R("#2a1606", "#5a3010", "#9a5a1a", "#e0a040", "#ffd890");
const VIO = R("#1a0c2a", "#3a1a5a", "#6a3a9a", "#a070e0", "#d8b8ff");
const STEEL = R("#06070a", "#0e1014", "#181b22", "#242832", "#343a46", "#4a5260");
const HOOD = R("#05060a", "#0c1018", "#161c2a", "#222c40", "#323e58");
const VEST = R("#2a1a04", "#6a4408", "#b07a10", "#e8a818", "#ffd860");
const HAIR = R("#040406", "#0a0a10", "#16161e", "#262832");
const SKIN = R("#1e120a", "#3a2418", "#6a4430", "#9a6a4a", "#c8946a");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const PX = 380, PY = 176, PR = 150;          // the port
const inPort = (x, y) => Math.hypot(x - PX, y - PY) < PR;
const HOR = 150;                             // the valley's horizon inside the port
const goldAt = (x, y) => clamp(1 - Math.hypot(x - 400, y + 40) / 420, 0, 1) ** 1.4;

function cabin(p) {
  S(p, 0, 0, 639, 359, (x, y) => {
    const panel = (x % 52 === 0) || (y % 44 === 0);
    const d = Math.hypot(x - PX, y - PY);
    return dstep(CAB, 0.22 + clamp(1 - (d - PR) / 140, 0, 1) * 0.25 + goldAt(x, y) * 0.15 - (panel ? 0.08 : 0), x, y);
  });
  // a gravity strip glowing violet along the floor and a rail over it
  S(p, 0, 336, 639, 359, (x, y) => dstep(VIO, 0.3 + (y === 336 ? 0.4 : 0) + ((x >> 4) % 2 ? 0.05 : 0), x, y));
  p.glow(320, 340, 260, VIO[2], 0.15);
}

function view(p) {
  S(p, PX - PR, PY - PR, PX + PR, PY + PR, (x, y) => {
    if (!inPort(x, y)) return;
    if (y < HOR) return dstep(SPACE, 0.25 + goldAt(x, y) * 0.6 + (HOR - y < 12 ? 0.2 : 0), x, y, 0.8);
    // the valley floor seen from high: dark ground, faint haze at the horizon
    return dstep(SPACE, 0.3 + clamp(1 - (y - HOR) / 40, 0, 1) * 0.3, x, y, 0.8);
  });
  // the ring: a big arc above, gold windows, very bright
  for (let k = 0; k < 2200; k++) {
    const a = Math.PI + k / 2200 * Math.PI, x = PX + 40 + Math.cos(a) * 300, y = 136 + Math.sin(a) * 66;
    for (let t = 0; t < 8; t++) {
      const xx = Math.round(x), yy = Math.round(y + t);
      if (!inPort(xx, yy)) continue;
      p.px(xx, yy, t === 0 ? GOLD[5] : t % 2 && h(Math.round(x / 3), t) > 0.25 ? GOLD[4] : GOLD[2]);
    }
  }
  p.glow(PX + 40, 78, 200, GOLD[3], 0.25);
  // the tether, the capsule's own cable, going up past the port
  for (let y = PY - PR; y < HOR; y++) if (inPort(PX + 110, y)) { p.px(PX + 110, y, VIO[3]); p.px(PX + 111, y, VIO[1]); }
  // the valley's lights: blocks in perspective; left of the dark front they are out
  for (let row = 0; row < 26; row++) {
    const t = row / 26, y = Math.round(HOR + 4 + t * t * 160), sp = 3 + t * 12;
    const front = PX - 40 + Math.sin(row * 0.7) * 30 + t * 40;             // where the dark has reached on this row
    for (let x = PX - PR; x < PX + PR; x += sp) {
      const xx = Math.round(x + (h(row, x | 0) - 0.5) * sp * 0.6);
      if (!inPort(xx, y) || h(row, xx, 2) < 0.25) continue;
      const block = Math.floor(xx / (24 + t * 40)) + row * 7;
      const out = xx < front || h(block, 3) < 0.12;
      const dim = !out && xx < front + 18;
      if (out) { if (h(xx, row, 5) < 0.15) p.px(xx, y, AMB[0]); continue; }
      const sz = t > 0.6 ? 2 : 1;
      p.rect(xx, y, sz, sz > 1 ? 1 : 1, dim ? AMB[1] : AMB[3 + (h(xx, row, 6) > 0.8 ? 1 : 0)]);
      if (t > 0.5 && !dim && h(xx, row, 7) > 0.85) p.glow(xx, y, 4, AMB[2], 0.25);
    }
  }
}

function port(p) {
  // the port's thick rim, bolts round it, gold catching its top
  S(p, PX - PR - 16, PY - PR - 16, PX + PR + 16, PY + PR + 16, (x, y) => {
    const d = Math.hypot(x - PX, y - PY);
    if (d < PR || d > PR + 14) return;
    const ang = Math.atan2(y - PY, x - PX), top = clamp(-Math.sin(ang), 0, 1);
    return dstep(STEEL, 0.3 + top * 0.45 + (d < PR + 2 ? 0.2 : 0) - (d > PR + 12 ? 0.15 : 0), x, y);
  });
  for (let k = 0; k < 24; k++) { const a = k / 24 * Math.PI * 2; p.rect(Math.round(PX + Math.cos(a) * (PR + 8)) - 1, Math.round(PY + Math.sin(a) * (PR + 8)) - 1, 2, 2, STEEL[5]); }
}

function leo(p, cx, feet, H) {
  // Leo side-on facing the port, a hand up on the glass's rim. Gold from the ring rims his front and the top of his
  // hair; his back is in the cabin's violet.
  const top = feet - H, u = H / 52;
  const part = (x, y) => {
    const dy = (y - top) / u, dx = (x - cx) / u;
    if ((dx - 1) ** 2 + (dy - 6) ** 2 <= 30) return dx > 3 && dy > 4 ? "skin" : "hair";
    if (dy >= 11 && dy < 13 && dx > -3 && dx < 4) return "hood";
    if (dy >= 12 && dy < 30 && dx >= -5 && dx <= 5) return dx > -1 && dy > 13 && dy < 29 ? (dy >= 21 && dy < 23 ? "band" : "vest") : "hood";
    // the near arm raised, the hand on the port's rim
    const ax = 4 + (14 - dy) * -0.0;
    if (dy >= 8 && dy < 16 && dx > 3 + (16 - dy) * 0.9 && dx < 6.5 + (16 - dy) * 0.9) return "hood";
    if (dy >= 5 && dy < 9 && dx > 10 && dx < 13.5) return "skin";
    if (dy >= 30 && dy < 49) { const st = (dy - 30) * 0.22; if (Math.abs(dx - 2 - st) <= 2 || Math.abs(dx + 2 - st * 0.4) <= 2) return "leg"; }
    if (dy >= 49 && dy <= 52 && dx >= -4 && dx <= 9) return "boot";
    return null;
  };
  const RAMP = { hair: HAIR, hood: HOOD, vest: VEST, band: R("#4a525e", "#8a94a4", "#d8e2f0"), leg: HOOD, boot: HAIR, skin: SKIN };
  const BASE = { hair: 0.38, hood: 0.32, vest: 0.42, band: 0.4, leg: 0.28, boot: 0.35, skin: 0.4 };
  S(p, cx - 14 * u, top - 4, cx + 16 * u, feet, (x, y) => {
    const k = part(x, y);
    if (!k) return;
    const rim = (!part(x + 1, y) && x > cx - 2 * u) || !part(x, y - 1);
    if (rim && k !== "vest" && k !== "band") return dstep(k === "skin" ? SKIN : GOLD, 0.55 + goldAt(x, y) * 0.3, x, y);
    let v = BASE[k] + (rim ? 0.3 : 0) + goldAt(x, y) * 0.2 - (x < cx - 3 * u ? 0.1 : 0);
    if (k === "hair") v += noise2(x * 0.6, y * 0.3, 30) * 0.2 - 0.1;
    return dstep(RAMP[k], v, x, y);
  });
  for (let k = 0; k < 5; k++) p.px(Math.round(cx - 4 * u - k), Math.round(top + (2 + k * 1.2) * u), HAIR[2]);
}

export function draw(p) {
  p.place(0, -20);              // the player's black bars cover 44 px top and bottom: keep the story inside
  cabin(p);
  view(p);
  port(p);
  leo(p, 176, 336, 140);
}
