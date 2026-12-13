// THE CONSTANT, final frame 1 "Unobserved". A dark marble corridor on the Apogee runs to the siphon: a great
// glowing core at the far end that drains the tether, a lever on a pedestal before it under a gold sign. Two cold
// spotlights hang at the far end; their two shadows of Leo run back toward us across the polished floor. Leo stands
// in the middle, back to us, a silhouette against the core's glow: the hood is up, the yellow vest hangs from his
// right hand. Everything that matters sits in y 44..316 (the player's black bars cover the rest). 640x360, a still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene final: Unobserved",
  desc: "A dark marble corridor to the glowing siphon core and its lever; Leo, vest in hand, between two shadows.",
  tags: ["cutscene", "background", "interior", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 51 },
};

const R = (...a) => a.map(hex);
const MARB = R("#07070a", "#0e0e12", "#16151a", "#211f24", "#2e2b2f", "#3f3a3b", "#575048", "#7a705f", "#a69a80", "#d8ccac");
const GOLD = R("#1c1004", "#3e260a", "#6e4610", "#a8701c", "#e0a634", "#ffd77a", "#fff4cc");
const CORE = R("#2a0a04", "#5a1a06", "#9a3a0a", "#d86a14", "#ffa83a", "#ffd890", "#fff6e0");
const REDL = R("#3a0a0e", "#7a1820", "#c8323a", "#ff6a5a");
const HOOD = R("#030305", "#08090d", "#101219", "#1a1d27", "#272b38", "#3a3f50");
const VEST = R("#2a1a04", "#6a4408", "#b07a10", "#e8a818", "#ffd860");
const BAND = R("#4a525e", "#7a8494", "#b8c2d0", "#e8f0f8");
const HAIR = R("#020203", "#07070b", "#101018", "#1c1d26", "#2c2e3a");
const LEG = R("#020306", "#06080f", "#0c1120", "#151d30", "#202b44");
const STEEL = R("#050608", "#0c0e12", "#16181e", "#22252d", "#323642", "#4a505e");
const COOL = R("#9fb4d0", "#d6e4f4", "#ffffff");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const VX = 320, VY = 150;                         // vanishing point
const FX0 = 262, FX1 = 378, FY0 = 92, FY1 = 196;  // the far opening, where the siphon chamber is
const SPOTS = [[282, 98], [358, 98]];
const LEO = 320, FEET = 266, H = 84;
// the light: the core's warm glow from the far end, strongest down the middle; the two spots' cold pools
const warmAt = (x, y) => clamp(1 - Math.hypot((x - VX) * 0.8, (y - VY) * 1.2) / 330, 0, 1) ** 1.6;
const coolAt = (x, y) => SPOTS.reduce((m, [sx]) => Math.max(m, clamp(1 - Math.hypot(x - (VX + (sx - VX) * 1.8), (y - 236) * 1.4) / 95, 0, 1) ** 1.5), 0);

function corridor(p) {
  S(p, 0, 0, 639, 359, (x, y) => {
    const dx = x - VX, dy = y - VY;
    if (x >= FX0 && x <= FX1 && y >= FY0 && y <= FY1) return;           // the chamber draws itself
    const w = warmAt(x, y);
    if (dy > 0 && Math.abs(dx) * (FY1 - VY) <= dy * (FX1 - VX) + 1) {
      // the floor: polished dark marble in slabs, gold seams converging on the core, the core's light reflected
      // as a long streak down the middle and the spots' cold pools to either side
      const depth = (FY1 - VY) / Math.max(dy, 1), u = dx * depth;
      const row = Math.floor(Math.log(dy) * 7);
      if (Math.abs(((u % 29) + 29) % 29 - 14.5) > 14.5 - 0.6 * depth) return dstep(GOLD, 0.25 + w * 0.6, x, y);
      if (Math.abs(Math.log(dy) * 7 - row - 0.5) > 0.47) return dstep(MARB, 0.2 + w * 0.3, x, y);
      const streak = clamp(1 - Math.abs(dx) / (14 + dy * 0.35), 0, 1) ** 2 * clamp((dy - 40) / 90, 0, 1);
      const vein = noise2(u * 0.06, depth * 3 + row, 3) > 0.6 ? 0.06 : 0;
      const v = 0.14 + w * 0.32 + coolAt(x, y) * 0.32 + vein + streak * 0.28;
      return streak > 0.35 ? dstep(CORE, 0.25 + streak * 0.45, x, y) : dstep(MARB, v, x, y);
    }
    if (dy < 0 && Math.abs(dx) * (VY - FY0) <= -dy * (FX1 - VX) + 1) {
      // the ceiling: coffers receding, nearly black, a warm line on each rib
      const rib = Math.floor(Math.log(-dy) * 8) % 2 === 0 && Math.abs(Math.log(-dy) * 8 % 1) < 0.18;
      return dstep(rib ? GOLD : MARB, (rib ? 0.15 : 0.08) + w * 0.4, x, y);
    }
    // the walls: dark panels between gold-edged pilasters, each pilaster's inner face catching the core
    const depth = (FX1 - VX) / Math.max(Math.abs(dx), 1), v = dy * depth;
    const k = Math.log(Math.abs(dx)) * 5.5, f = k - Math.floor(k);
    if (f < 0.16) return dstep(GOLD, 0.12 + w * 0.75 + (f < 0.05 ? 0.12 : 0), x, y);
    if (f < 0.3) return dstep(MARB, 0.18 + w * 0.5, x, y);
    const panel = Math.abs(v) < 34 && Math.abs(v) > 31 ? 0.08 : 0;
    return dstep(MARB, 0.1 + w * 0.38 + panel + (noise2(v * 0.05, k * 2, 5) > 0.66 ? 0.05 : 0), x, y);
  });
  // a dark vignette: the corners fall away into the hall's dark
  S(p, 0, 0, 639, 359, (x, y) => {
    const d = Math.hypot((x - VX) / 330, (y - VY - 30) / 210);
    if (d < 0.95) return;
    const o = { a: clamp((d - 0.95) * 2.2, 0, 0.85) };
    return bay(x, y) + 0.5 < o.a ? MARB[0] : undefined;
  });
}

function chamber(p) {
  // the siphon chamber beyond the opening: a dark room lit by the core, a column of light rising up the tether
  S(p, FX0, FY0, FX1, FY1, (x, y) => {
    const g = clamp(1 - Math.hypot((x - VX) * 1.4, (y - 150) * 0.9) / 90, 0, 1);
    const beam = clamp(1 - Math.abs(x - VX) / 9, 0, 1) * (y < 150 ? 1 : 0);
    if (beam > 0) return dstep(CORE, 0.45 + beam * 0.5 + g * 0.1, x, y);
    return dstep(CORE, g * 0.55, x, y);
  });
  // the core: a tall glass cylinder of light, ribbed with steel bands
  S(p, VX - 22, 112, VX + 22, 178, (x, y) => {
    const t = (x - VX) / 22, round = Math.sqrt(Math.max(0, 1 - t * t));
    if (round <= 0) return;
    if ((y - 112) % 14 < 2) return dstep(STEEL, 0.4 + round * 0.4, x, y);
    return dstep(CORE, 0.5 + round * 0.45 + 0.05 * Math.sin(y * 0.9), x, y);
  });
  p.rect(VX - 25, 108, 50, 5, STEEL[3]); p.rect(VX - 25, 108, 50, 1, STEEL[5]);
  p.rect(VX - 27, 178, 54, 8, STEEL[2]); p.rect(VX - 27, 178, 54, 1, GOLD[3]);
  p.rect(VX - 3, FY0, 6, 16, STEEL[2]);
  p.glow(VX, 145, 60, CORE[4], 0.55);
  // the lever: a pedestal before the core, a long arm up and to the right, its red handle lit
  p.rect(VX + 28, 168, 18, 28, STEEL[2]); p.rect(VX + 28, 168, 18, 1, STEEL[5]); p.rect(VX + 28, 168, 1, 28, GOLD[3]);
  for (let i = 0; i < 3; i++) p.line(VX + 37 + i, 170, VX + 52 + i, 140, i === 0 ? STEEL[5] : STEEL[3]);
  p.rect(VX + 49, 134, 9, 7, REDL[2]); p.rect(VX + 49, 134, 9, 1, REDL[3]);
  p.glow(VX + 53, 137, 20, REDL[2], 0.5);
  // the gold sign over the opening
  p.rect(VX - 44, 76, 88, 14, GOLD[1]); p.rect(VX - 44, 76, 88, 1, GOLD[4]); p.rect(VX - 44, 89, 88, 1, GOLD[0]);
  p.text("SIPHON", VX, 79, GOLD[5], { font: "big", align: "center" });
  // the frame of the opening: heavy dark jambs with a warm inner edge
  p.rect(FX0 - 6, FY0 - 4, 6, FY1 - FY0 + 8, STEEL[1]); p.rect(FX1 + 1, FY0 - 4, 6, FY1 - FY0 + 8, STEEL[1]);
  p.rect(FX0 - 1, FY0, 1, FY1 - FY0, GOLD[3]); p.rect(FX1 + 1, FY0, 1, FY1 - FY0, GOLD[3]);
  p.rect(FX0 - 6, FY0 - 6, FX1 - FX0 + 13, 6, STEEL[1]);
  // the two spotlights hung over the opening, each throwing a cold cone down onto the floor
  for (const [x, y] of SPOTS) {
    p.rect(x - 5, y - 4, 10, 5, STEEL[3]); p.rect(x - 3, y + 1, 6, 2, COOL[2]);
    p.glow(x, y + 3, 30, COOL[1], 0.3);
  }
}

function shadows(p) {
  // two shadows of Leo from the two spots, running back toward us and splaying apart, each with its head nearest
  // us: soft at the edge so the floor's light shows through at the rim. Near his feet they are one.
  for (const [sx] of SPOTS) {
    const dir = (LEO - sx) / 38;
    S(p, 0, FEET - 2, 639, 359, (x, y) => {
      const t = (y - FEET) / 50; if (t < 0 || t > 1) return;
      const cx = LEO + dir * 70 * t;
      const w = t < 0.66 ? 7 + t * 18 : (t < 0.72 ? 8 : 12 * Math.sqrt(Math.max(0, 1 - ((t - 0.86) / 0.14) ** 2)));
      const d = Math.abs(x - cx); if (d > w) return;
      if (d > w - 2 && (x + y) % 2) return;
      return MARB[0];
    });
  }
}

function leo(p) {
  // back to us, hood up, the vest gone from his back: a black silhouette against the core, rimmed warm on top and
  // on both sides, the spots' cold light on his shoulders. The vest hangs from his right hand.
  const s = H / 84, top = FEET - H, cx = LEO;
  const part = (x, y) => {
    const dy = (y - top) / s, ax = Math.abs(x - cx) / s;
    const hx = (x - cx) / s / 9.5, hy = (dy - 10) / 10.5;
    if (hx * hx + hy * hy <= 1) return dy < 4 && ax < 5 ? "hair" : "hoodup";
    if (dy >= 17 && dy < 23 && ax <= 8) return "hood";
    if (dy >= 21 && dy < 56) {
      let w = 14 - (dy - 21) * 0.1;
      if (dy < 26) w -= (26 - dy) * 1.3;
      if (ax <= w) return "hood";
      const arm = 16 + (dy - 24) * 0.06;
      if (dy >= 24 && dy < 52 && Math.abs(ax - arm) <= 2.6) return "hood";
      if (dy >= 52 && dy < 57 && Math.abs(ax - arm) <= 2.1) return "hand";
    }
    if (dy >= 56 && y < FEET - 5 * s && ax <= 10 && ax >= 1.2) return "leg";
    if (y >= FEET - 5 * s && y < FEET && ax <= 11 && ax >= 1.2) return "boot";
    return null;
  };
  const SKIN = R("#1a0e08", "#3a2416", "#6a4430", "#a06a48");
  const RAMP = { hair: HAIR, hoodup: HOOD, hood: HOOD, leg: LEG, boot: HAIR, hand: SKIN };
  const BASE = { hair: 0.3, hoodup: 0.22, hood: 0.2, leg: 0.22, boot: 0.25, hand: 0.3 };
  S(p, cx - 28 * s, top - 4, cx + 28 * s, FEET, (x, y) => {
    const k = part(x, y);
    if (!k) return;
    const open = (a, b) => !part(x + a, y + b);
    const rimW = open(0, -1) || open(0, -2);                         // the core's glow over the crown and shoulders
    const rimS = open(-1, 0) || open(1, 0);                          // and down both sides
    if (rimW && (y - top) / s < 30) return dstep(CORE, 0.6 + (open(0, -1) ? 0.15 : 0), x, y, 0.4);
    if (rimS && (y - top) / s < 56) return dstep(CORE, 0.38, x, y, 0.4);
    let v = BASE[k] + coolAt(x, y) * 0.1;
    if (k === "hood" && Math.abs(x - cx) < 1) v -= 0.08;             // the hoodie's back seam
    if ((k === "hood" || k === "hoodup") && Math.abs(y - top - 20 * s) < 1) v += 0.12;   // the hood's edge
    return dstep(RAMP[k], v, x, y);
  });
  // the vest, hanging from his right hand, crumpled: its silver band catches the core
  const vx = cx + 17 * s, vy = top + 56 * s;
  S(p, vx - 10, vy - 1, vx + 10, vy + 30, (x, y) => {
    const t = (y - vy) / 30;
    const c = vx + Math.sin(t * 2.4) * 1.5, w = t < 0.12 ? 2 : 7 - (t > 0.9 ? (t - 0.9) * 30 : 0);
    if (w <= 0 || Math.abs(x - c) > w) return;
    if (t > 0.16 && t < 0.4 && x - c > 1 && x - c < 5) return;                  // the armhole
    if (Math.abs(t - 0.55) < 0.05) return dstep(BAND, 0.45 + (x < c ? 0.3 : 0), x, y);
    const fold = Math.sin((x - c) * 1.3 + t * 6) * 0.08;
    return dstep(VEST, 0.38 + (x < c ? 0.18 : 0) + fold, x, y);
  });
  // two loose hair tufts out of the hood's front, against the glow
  for (const [dx, len] of [[-4, 3], [3, 2]]) for (let j = 0; j < len; j++) p.px(cx + dx + (dx < 0 ? -j : j), top + 2 - j, CORE[3]);
}

function motes(p) {
  // dust hanging in the core's light down the corridor
  for (let i = 0; i < 70; i++) {
    const x = VX + (h(i, 5) - 0.5) * 300, y = 60 + h(i, 6) * 230, w = warmAt(x, y);
    if (w < 0.15) continue;
    p.blend(Math.round(x), Math.round(y), CORE[5], 0.25 + w * 0.5);
  }
}

export function draw(p) {
  corridor(p);
  chamber(p);
  shadows(p);
  motes(p);
  leo(p);
}
