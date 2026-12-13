// THE CONSTANT, final frame 1 "Unobserved". A marble corridor on the Apogee, gold seams running to a far
// pedestal where the siphon's great lever stands under a gold sign. Two spotlights at the far end throw two shadows
// of Leo back toward us. He stands in the middle, back to us, his hoodie bare: the yellow vest hangs from his hand,
// about to drop. 640x360, one still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene final: Unobserved",
  desc: "A marble corridor to the siphon lever; two spotlights cast two shadows of Leo, who has torn off his vest.",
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
const MARB = R("#1a1814", "#2a2620", "#3c3730", "#524c42", "#6c6558", "#8a8272", "#aaa290", "#ccc4b0", "#ece6d4");
const GOLD = R("#3a2408", "#7a4e10", "#c08420", "#f0bc48", "#fff0b0");
const SHAD = R("#0a0908", "#14120f", "#1e1b17");
const REDL = R("#3a0a0e", "#7a1820", "#c8323a", "#ff6a5a");
const HOOD = R("#060608", "#0e0f14", "#181a22", "#242733", "#363a48", "#8a8272");
const VEST = R("#2a1a04", "#6a4408", "#b07a10", "#e8a818", "#ffd860");
const HAIR = R("#040406", "#0a0a10", "#16161e", "#262832", "#3a3c48");
const STEEL = R("#0a0b0e", "#16181e", "#24272f", "#363a44", "#4c525e");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const VX = 320, VY = 150;                       // vanishing point
const SPOTS = [[262, 104], [378, 104]];
const LEO = 320, FEET = 318, H = 112;
const spotAt = (x, y) => SPOTS.reduce((m, [sx, sy]) => Math.max(m, clamp(1 - Math.hypot(x - sx, (y - sy) * 0.8) / 300, 0, 1) ** 1.3), 0);

function corridor(p) {
  // one-point perspective: floor, walls and ceiling as the four wedges round the far end
  const FX0 = 268, FX1 = 372, FY0 = 112, FY1 = 186;           // the far end's opening
  S(p, 0, 0, 639, 359, (x, y) => {
    const dx = x - VX, dy = y - VY;
    let face;
    if (x >= FX0 && x <= FX1 && y >= FY0 && y <= FY1) face = "end";
    else if (dy > 0 && Math.abs(dx) * (FY1 - VY) <= dy * (FX1 - VX) + 1) face = "floor";
    else if (dy < 0 && Math.abs(dx) * (VY - FY0) <= -dy * (FX1 - VX) + 1) face = "ceil";
    else face = "wall";
    const s = spotAt(x, y);
    if (face === "end") return dstep(MARB, 0.55 + s * 0.3, x, y);
    if (face === "floor") {
      // depth along the floor, marble veining, gold seams converging on the far end
      const depth = (FY1 - VY) / Math.max(dy, 1), u = dx * depth;
      const seam = Math.abs(u % 26) < 1.2 * depth || (Math.floor(Math.log(dy) * 9) % 4 === 0 && (Math.floor(Math.log(dy) * 18) % 2 === 0));
      if (Math.abs(u % 26) < 0.9 * depth * 0.6) return GOLD[2];
      const vein = noise2(u * 0.05, depth * 2, 3) > 0.62 ? -0.12 : 0;
      return dstep(MARB, 0.48 + s * 0.45 + vein - (seam ? 0.05 : 0), x, y);
    }
    if (face === "ceil") return dstep(MARB, 0.3 + s * 0.4 + ((Math.round(Math.log(-dy) * 10)) % 3 === 0 ? 0.1 : 0), x, y);
    // walls: marble panels between gold pilasters
    const depth = (FX1 - VX) / Math.max(Math.abs(dx), 1), v = dy * depth;
    const pil = Math.floor(Math.log(Math.abs(dx)) * 6) % 3 === 0;
    if (pil) return dstep(GOLD, 0.35 + s * 0.4 + (Math.abs(v) < 2 ? 0.2 : 0), x, y);
    return dstep(MARB, 0.35 + s * 0.35 + (noise2(v * 0.08, Math.log(Math.abs(dx)) * 3, 5) > 0.65 ? -0.1 : 0), x, y);
  });
  // the siphon: a pedestal and a great lever at the far end, a red lamp, the gold sign over it
  p.rect(VX - 16, 150, 32, 36, STEEL[2]); p.rect(VX - 16, 150, 32, 2, STEEL[4]);
  p.line(VX - 2, 150, VX + 10, 122, STEEL[3]); p.line(VX - 1, 150, VX + 11, 122, STEEL[4]);
  p.rect(VX + 8, 118, 8, 6, REDL[2]); p.rect(VX + 8, 118, 8, 1, REDL[3]);
  p.glow(VX + 12, 121, 16, REDL[2], 0.4);
  p.rect(VX - 40, FY_SIGN, 80, 13, GOLD[1]);
  p.text("SIPHON", VX, FY_SIGN + 3, GOLD[4], { font: "big", align: "center" });
  // the two spotlights, hung from the ceiling
  for (const [x, y] of SPOTS) { p.rect(x - 5, y - 4, 10, 5, STEEL[3]); p.rect(x - 3, y + 1, 6, 2, MARB[8]); p.glow(x, y + 2, 40, MARB[8], 0.35); }
}
const FY_SIGN = 96;

function shadows(p) {
  // two long shadows of Leo from the two spots, splayed toward us; each a body with a head at its far end, soft-
  // edged so the marble's veins show through at the rim
  for (const [sx] of SPOTS) {
    const dir = (LEO - sx) / 58;
    S(p, 0, FEET - 2, 639, 359, (x, y) => {
      const t = (y - FEET) / 42; if (t < 0 || t > 1) return;
      const cx = LEO + dir * 64 * t;
      const w = t < 0.72 ? 6 + t * 16 : (t < 0.78 ? 7 : 10 * Math.sqrt(Math.max(0, 1 - ((t - 0.89) / 0.11) ** 2)));
      const d = Math.abs(x - cx); if (d > w) return;
      if (d > w - 2 && (x + y) % 2) return;
      return SHAD[d > w - 3 ? 2 : 1];
    });
  }
}

function leo(p) {
  // back to us, hood up now that the vest is gone; the vest hangs from his right hand, its band catching the spots
  const top = FEET - H, u = H / 84, cx = LEO;
  const part = (x, y) => {
    const dy = (y - top) / u, dx = (x - cx) / u;
    const hx = dx / 9, hy = (dy - 10) / 10;
    if (hx * hx + hy * hy <= 1) return dy < 6 ? "hair" : "hoodup";
    if (dy >= 18 && dy < 56) {
      let w = 14 - (dy - 18) * 0.1; if (dy < 23) w -= (23 - dy) * 1.2;
      if (Math.abs(dx) <= w) return "hood";
      const arm = Math.sign(dx) * (16 + (dy - 22) * 0.06);
      if (dy >= 22 && dy < 52 && Math.abs(dx - arm) <= 2.5) return "hood";
      if (dy >= 52 && dy < 56 && Math.abs(dx - arm) <= 2) return "hand";
    }
    if (dy >= 56 && y < FEET - 5 * u && Math.abs(dx) <= 10 && Math.abs(dx) >= 1) return "leg";
    if (y >= FEET - 5 * u && y < FEET && Math.abs(dx) <= 11 && Math.abs(dx) >= 1) return "boot";
    return null;
  };
  const RAMP = { hair: HAIR, hoodup: HOOD, hood: HOOD, leg: HOOD, boot: HAIR, hand: R("#2a180e", "#5a3a26", "#8a5a3e", "#b88060") };
  const BASE = { hair: 0.35, hoodup: 0.38, hood: 0.36, leg: 0.28, boot: 0.35, hand: 0.45 };
  S(p, cx - 26 * u, top - 4, cx + 26 * u, FEET, (x, y) => {
    const k = part(x, y);
    if (!k) return;
    const rim = !part(x, y - 1) || !part(x - 1, y) || !part(x + 1, y);
    let v = BASE[k] + (rim ? 0.35 : 0) + spotAt(x, y) * 0.15;
    if (k === "hood" && Math.abs(x - cx) < 1) v -= 0.1;
    return dstep(RAMP[k], v, x, y);
  });
  // the vest dangling from his right hand
  const vx = cx + 17 * u - 8, vy = top + 56 * u;
  S(p, vx, vy, vx + 16, vy + 30, (x, y) => {
    const t = (y - vy) / 30, w = 5 + t * 3, c = vx + 8 + Math.sin(t * 3) * 2;
    if (Math.abs(x - c) > w) return;
    if (t > 0.5 && t < 0.6) return dstep(R("#5a6270", "#9aa4b4", "#e8f0f8"), 0.6, x, y);
    return dstep(VEST, 0.45 + (x > c ? 0.15 : 0), x, y);
  });
}

export function draw(p) {
  p.place(0, -24);              // the player's black bars cover 44 px top and bottom: keep the story inside
  corridor(p);
  shadows(p);
  leo(p);
}
