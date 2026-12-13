// THE CONSTANT, cutscene 3 "Calculated Loss". Grey dawn over a drop full of fog. A tower crane's boom crosses the
// sky; from its trolley hangs the courier platform Leo was meant to ride, one chain snapped, the deck swung down
// and shedding bolts into the fog. On the crane's mast an amber board gives the arithmetic: GRADE-A STEEL EXCEEDS
// QUARTERLY MARGIN. COURIER REPLACEMENT COST: 0.00 (INTERNSHIP CREDIT). Leo, small, at the end of a girder on the
// left, looks at it. A sodium lamp on the mast, a red beacon at the boom's tip. 640x360, one still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene 3: Calculated Loss",
  desc: "A crane over a fog-filled drop; its empty courier platform hangs from one chain; an amber board prices the courier at zero; Leo watches from a girder.",
  tags: ["cutscene", "background", "fog", "dawn", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 13 },
};

const R = (...a) => a.map(hex);
const SKY = R("#0c1118", "#121a24", "#1a2430", "#24303c", "#303e4a", "#3e4e58", "#506068", "#667678");
const FOG = R("#2a343c", "#36424a", "#445058", "#546068", "#667078", "#7a8488", "#909a9a");
const STEEL = R("#07090c", "#0d1015", "#141920", "#1d232c", "#28303a", "#36404a", "#48525c");
const RUST = R("#1a0e08", "#2e1a0e", "#4a2a16", "#6a3e20", "#8a5430");
const AMB = R("#2a1606", "#5a3010", "#9a5a1a", "#e0a040", "#ffd890");
const LED = R("#1a0c02", "#6a3a08", "#e8961c", "#ffd060");
const REDL = R("#3a0a0e", "#7a1820", "#c8323a", "#ff6a5a");
const HOOD = R("#06070c", "#0e121c", "#182030", "#243046", "#34445e");
const VEST = R("#2a1a04", "#6a4408", "#b07a10", "#e8a818", "#ffd860");
const HAIR = R("#040406", "#0a0a10", "#14141c", "#22242e");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const MAST = 486, BOOM = 58, TROLLEY = 300;
const LAMP = [470, 126];
const ambAt = (x, y) => clamp(1 - Math.hypot(x - LAMP[0], y - LAMP[1]) / 200, 0, 1) ** 1.6;

function sky(p) {
  S(p, 0, 0, 639, 359, (x, y) => {
    const n = noise2(x * 0.006, y * 0.02, 3) * 0.6 + noise2(x * 0.02, y * 0.05, 4) * 0.4;
    const dawn = clamp((y - 40) / 220, 0, 1);
    return dstep(SKY, 0.15 + dawn * 0.55 + n * 0.25 + ambAt(x, y) * 0.15, x, y, 0.8);
  });
  // far gantries and a chimney standing in the fog, flat and pale
  for (const [x, w, top] of [[40, 10, 150], [150, 6, 176], [560, 14, 140], [600, 6, 186], [360, 8, 200]]) {
    S(p, x, top, x + w, 300, (px, py) => dstep(FOG, 0.28 + (py - top) / 500, px, py));
    if (w > 8) for (let y = top + 6; y < 300; y += 14) p.line(x - 10, y, x + w + 10, y, FOG[1]);
  }
}

function fog(p) {
  // the drop: fog banks filling it, brighter where the dawn lies on them, a few girders far below
  S(p, 0, 230, 639, 359, (x, y) => {
    const n = noise2(x * 0.008, y * 0.03, 7) * 0.7 + noise2(x * 0.03, y * 0.08, 8) * 0.3;
    const top = 236 + n * 30;
    if (y < top) return;
    const v = 0.3 + n * 0.35 + clamp((y - top) / 120, 0, 1) * 0.15 + ((y - Math.floor(top)) < 2 ? 0.12 : 0);
    return dstep(FOG, v, x, y, 0.8);
  });
  for (const [x, y, w] of [[200, 318, 120], [430, 300, 90], [40, 340, 80]]) {
    p.rect(x, y, w, 3, FOG[2]); for (let k = 0; k < w; k += 10) p.line(x + k, y + 3, x + k + 5, y + 10, FOG[2]);
  }
}

function crane(p) {
  // the mast: a square lattice going off the top
  for (let y = 0; y < 360; y++) {
    p.px(MAST - 10, y, STEEL[1]); p.px(MAST + 10, y, STEEL[2]);
    p.px(MAST - 11, y, STEEL[1]); p.px(MAST + 11, y, STEEL[1]);
    if (y % 20 === 0) p.line(MAST - 10, y, MAST + 10, y, STEEL[1]);
    const k = y % 20; if (k < 20) { p.px(MAST - 10 + k, y, STEEL[2]); }
  }
  // the boom: a triangular lattice from the mast out to the left, the counter-jib to the right with its weights
  for (let x = 90; x < 640; x++) {
    const top = BOOM - (x > MAST ? 0 : 0), bot = BOOM + 14;
    p.px(x, top, STEEL[2]); p.px(x, bot, STEEL[1]); p.px(x, bot + 1, STEEL[1]);
    const k = (x - 90) % 16;
    p.px(x, top + Math.round((k < 8 ? k : 16 - k) * 14 / 8), STEEL[1]);
  }
  p.rect(560, BOOM + 14, 40, 22, STEEL[2]); p.rect(560, BOOM + 14, 40, 2, STEEL[2]);
  for (let x = 562; x < 598; x += 6) p.rect(x, BOOM + 18, 4, 16, STEEL[1]);
  // the slewing cab with its lit window
  p.rect(MAST - 22, BOOM + 15, 26, 18, STEEL[2]);
  p.rect(MAST - 19, BOOM + 19, 14, 8, AMB[2]); p.rect(MAST - 19, BOOM + 19, 14, 1, AMB[3]);
  // the red beacon at the tip
  p.rect(89, BOOM - 3, 3, 3, REDL[3]); p.glow(90, BOOM - 2, 10, REDL[2], 0.5);
  // the sodium lamp on the mast
  p.rect(LAMP[0] - 4, LAMP[1] - 2, 8, 4, AMB[4]); p.glow(LAMP[0], LAMP[1], 60, AMB[2], 0.35);
}

function platform(p) {
  // trolley, the cable, and the platform hanging from one corner after its other chain snapped
  p.rect(TROLLEY - 8, BOOM + 15, 16, 6, STEEL[3]);
  p.line(TROLLEY, BOOM + 21, TROLLEY, 150, STEEL[1]); p.line(TROLLEY + 1, BOOM + 21, TROLLEY + 1, 150, STEEL[2]);
  p.rect(TROLLEY - 3, 150, 7, 5, STEEL[3]);                                   // the hook block
  // the chain still holding: from the hook to the deck's high corner
  const hx = TROLLEY + 2, hy = 156, ax = TROLLEY + 22, ay = 176;
  for (let k = 0; k <= 22; k++) { const x = Math.round(hx + (ax - hx) * k / 22), y = Math.round(hy + (ay - hy) * k / 22); p.px(x, y, k % 3 === 0 ? STEEL[3] : STEEL[1]); p.px(x + 1, y, STEEL[1]); }
  // the snapped chain dangling from the hook
  for (let k = 0; k < 14; k++) p.px(TROLLEY - 3 + (k % 2), 156 + k, k % 3 === 0 ? STEEL[5] : STEEL[3]);
  // the deck: a long steel plate, steep, its far end swung down; rails along it; one rail torn off
  const ang = 1.08, len = 110, ca = Math.cos(ang), sa = Math.sin(ang);
  for (let s = 0; s < len; s++) {
    for (let t = -6; t <= 6; t++) {
      const x = Math.round(ax - s * ca * 0.55 + t * sa), y = Math.round(ay + s * sa + t * ca * 0.4);
      const edge = Math.abs(t) >= 5, lit = ambAt(x, y);
      p.px(x, y, edge ? dstep(STEEL, 0.2 + lit * 1.2 + (t > 0 ? 0.25 : 0), x, y) : dstep(RUST, 0.22 + lit * 0.9 + (t > 0 ? 0.15 : 0) + (s % 12 === 0 ? -0.15 : 0), x, y));
    }
    if (s % 12 === 0 && s < 100) { const x = Math.round(ax - s * ca * 0.55 - 7 * sa), y = Math.round(ay + s * sa - 7 * ca * 0.4); p.line(x, y, x - 12, y - 4, STEEL[1]); }
    if (s < 100) { const x = Math.round(ax - s * ca * 0.55 - 7 * sa) - 12, y = Math.round(ay + s * sa - 7 * ca * 0.4) - 4; p.px(x, y, STEEL[2]); }
  }
  // hazard stripe on the deck's edge
  for (let s = 0; s < len; s += 2) { const x = Math.round(ax - s * ca * 0.55 + 4 * sa), y = Math.round(ay + s * sa + 4 * ca * 0.4); if ((s >> 2) % 2 === 0) p.px(x, y, VEST[2]); }
  // bolts and a strip of rail falling into the fog, with short streaks above them
  for (let i = 0; i < 9; i++) {
    const x = Math.round(ax - 60 + h(i, 1) * 70), y = Math.round(290 + h(i, 2) * 50);
    p.rect(x, y, 2, 2, STEEL[5]);
    for (let k = 1; k < 6; k++) p.blend(x, y - k * 2, FOG[6], 0.35 - k * 0.05);
  }
  p.line(ax - 80, 300, ax - 70, 330, STEEL[4]); p.line(ax - 79, 300, ax - 69, 330, STEEL[2]);
}

function board(p) {
  // the amber board on the mast: dot-matrix lines of the company's arithmetic
  const x0 = 386, y0 = 150, w = 196, hgt = 62;
  p.rect(x0 - 3, y0 - 3, w + 6, hgt + 6, STEEL[1]);
  p.rect(x0 - 3, y0 - 3, w + 6, 1, STEEL[4]);
  p.rect(x0, y0, w, hgt, LED[0]);
  for (let y = y0; y < y0 + hgt; y += 2) for (let x = x0; x < x0 + w; x += 2) p.px(x, y, hex("#120802"));
  const lines = ["GRADE-A STEEL EXCEEDS", "QUARTERLY MARGIN.", "COURIER REPLACEMENT", "COST: 0.00", "(INTERNSHIP CREDIT)"];
  lines.forEach((t, i) => p.text(t, x0 + 8, y0 + 6 + i * 11, i === 3 ? LED[3] : LED[2], { font: "mini", scale: 1 }));
  p.text("COST: 0.00", x0 + 8, y0 + 6 + 3 * 11, LED[3], { font: "mini", scale: 1 });
  p.glow(x0 + w / 2, y0 + hgt / 2, 120, LED[2], 0.18);
  p.line(MAST - 11, y0 + 10, x0 + w + 3, y0 + 10, STEEL[2]);
}

function girder(p) {
  // the girder end Leo stands on, jutting from the left over the drop
  const top = 262;
  S(p, 0, top, 150, top + 16, (x, y) => {
    const fl = y < top + 3 || y > top + 12;
    if (!fl && (x < 0 || x > 150)) return;
    if (!fl && Math.abs(x % 40 - 20) > 3 && y > top + 3 && y < top + 13) return dstep(STEEL, 0.2, x, y);
    return dstep(STEEL, 0.35 + (y === top ? 0.25 : 0) + (x > 140 ? 0.1 : 0), x, y);
  });
  for (let x = 4; x < 150; x += 12) p.rect(x, top + 1, 2, 1, STEEL[6]);              // rivets
  for (let x = 0; x < 150; x += 2) if ((x >> 3) % 2 === 0) p.px(x, top, VEST[2]);
}

function leo(p, cx, feet, H) {
  // Leo side-on, facing right, small: hair, hoodie, the vest's yellow on his side, trousers, boots. Rim from the
  // lamp and board on his right; his back to the cold fog.
  const top = feet - H, u = H / 52;
  const part = (x, y) => {
    const dy = (y - top) / u, dx = (x - cx) / u;
    if ((dx - 1) ** 2 + (dy - 6) ** 2 <= 30) return "hair";
    if (dy >= 11 && dy < 13 && dx > -3 && dx < 4) return "hood";
    if (dy >= 12 && dy < 30 && dx >= -5 && dx <= 5) return dx > -1 && dy > 13 && dy < 29 ? (dy >= 21 && dy < 23 ? "band" : "vest") : "hood";
    if (dy >= 14 && dy < 29 && dx > 4 && dx <= 7 - (dy - 14) * 0.1) return "hood";        // the near arm
    if (dy >= 29 && dy < 32 && dx > 3.5 && dx <= 6.5) return "hand";
    if (dy >= 30 && dy < 49) { const st = (dy - 30) * 0.22; if (Math.abs(dx - 2 - st) <= 2 || Math.abs(dx + 2 - st * 0.4) <= 2) return "leg"; }
    if (dy >= 49 && dy <= 52 && dx >= -4 && dx <= 9) return "boot";
    return null;
  };
  const RAMP = { hair: HAIR, hood: HOOD, vest: VEST, band: R("#4a525e", "#8a94a4", "#d8e2f0"), leg: HOOD, boot: HAIR, hand: R("#2a180e", "#5a3a26", "#8a5a3e") };
  const BASE = { hair: 0.4, hood: 0.35, vest: 0.45, band: 0.4, leg: 0.3, boot: 0.35, hand: 0.4 };
  S(p, cx - 14 * u, top - 2, cx + 14 * u, feet, (x, y) => {
    const k = part(x, y);
    if (!k) return;
    const rim = !part(x + 1, y) && x > cx - 2 * u;
    let v = BASE[k] + ambAt(x, y) * 0.5 + (rim ? 0.3 : 0) + (!part(x, y - 1) ? 0.12 : 0);
    if (k === "hair") v += noise2(x * 0.6, y * 0.3, 30) * 0.2 - 0.1;
    if (k === "leg") v -= 0.05;
    return dstep(RAMP[k], v, x, y);
  });
  for (let k = 0; k < 5; k++) p.px(Math.round(cx - 4 * u - k), Math.round(top + (2 + k * 1.2) * u), HAIR[2]);   // hair flicks back
}

export function draw(p) {
  sky(p);
  fog(p);
  crane(p);
  board(p);
  platform(p);
  girder(p);
  leo(p, 104, 262, 56);
}
