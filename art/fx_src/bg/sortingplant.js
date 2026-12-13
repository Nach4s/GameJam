// The sorting plant, THE CONSTANT Act II: the whole 640x360 backdrop painted in code in the manner of the cargo
// rocket. A concrete hall under a sawtooth skylight, fluorescent tubes throwing cones down the wall, three glass
// conduits with a cyan core, a long conveyor on legs, a riveted hopper over its chute, the company slogan on a holo
// pane, a tiled floor with a hazard edge. A still: the game adds the parcels, the conduit pulses, the flicker, steam.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Sorting plant backdrop",
  desc: "A parcel sorting hall: skylights, fluorescent tubes, glass conduits with a cyan core, a conveyor on legs, a riveted hopper, a holo slogan.",
  tags: ["background", "industrial", "interior", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 5 },
};

const R = (...a) => a.map(hex);
const CONC = R("#0c0f0e", "#121614", "#181e1b", "#1f2622", "#27302b", "#303a34", "#3b463f", "#48544c", "#58665c");
const STEEL = R("#0a0c0c", "#121616", "#1a1f1e", "#232a28", "#2e3634", "#3a4442", "#485452", "#5a6864", "#728480");
const RUST = R("#1a120a", "#2a1c10", "#3e2a16", "#56391c", "#6e4a24", "#8a5e2e", "#a8763a");
const SKY = R("#0e1620", "#16222e", "#1e2e3c", "#283c4c", "#34485a");
const TUBE = R("#4a5c56", "#9ab8ae", "#d8f0e6", "#f4fffa");
const CY = R("#06161a", "#0c2c34", "#16505c", "#2a8a9a", "#5ac8d8", "#8ae8f8", "#d0fbff");
const HAZ = R("#2a2208", "#5a4a10", "#a08a1c", "#d8bc2c");
const RUB = R("#0a0b0b", "#121414", "#1a1d1c", "#232726");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const DECK = 308, BELT = 187;
const TUBES = [[50, 102], [255, 305], [422, 474], [580, 632]];
const CONDUITS = [181, 210, 389];
// light: each tube throws a cone down the wall; the conduits wash cyan on what is near them
const tubeK = (x, y) => { let k = 0; for (const [a, b] of TUBES) { const cx = (a + b) / 2, dy = y - 74; if (dy < -6) continue; const w = 30 + Math.max(dy, 0) * 0.55; k = Math.max(k, clamp(1 - Math.abs(x - cx) / w, 0, 1) ** 1.3 * clamp(1 - Math.max(dy, 0) / 300, 0, 1)); } return k; };
const cyanK = (x, y) => { let k = 0; for (const c of CONDUITS) if (y < 252) k = Math.max(k, clamp(1 - Math.abs(x - c) / 26, 0, 1)); return k * k; };
const lit = (x, y) => 0.27 + tubeK(x, y) * 0.6;
const surf = (x, y, mat, ramp = CONC) => dstep(ramp, lit(x, y) * mat, x, y);

function ceiling(p) {
  // the roof: a band of skylight panes in a steel grid, the sawtooth trusses below it
  S(p, 0, 0, 639, 60, (x, y) => {
    if (y < 16 || y > 52) return surf(x, y, y < 16 ? 0.45 : 0.6, STEEL);
    if (x < 24 || x > 616) return surf(x, y, 0.7, STEEL);
    const gx = (x - 24) % 24, gy = (y - 16) % 18;
    if (gx < 2 || gy < 2) return surf(x, y, gx === 0 || gy === 0 ? 1.3 : 0.8, STEEL);
    const n = noise2(x * 0.03, y * 0.1, 3), dirt = noise2(x * 0.2, y * 0.3, 4) > 0.68;
    return dstep(SKY, 0.3 + (y - 16) * 0.01 + n * 0.3 - (dirt ? 0.2 : 0), x, y, 0.8);
  });
  // trusses: a bottom chord at y 56 with zig-zag webs to the roof
  S(p, 0, 52, 639, 62, (x, y) => {
    const ly = y - 52, z = x % 20, web = Math.abs(ly - (z < 10 ? z : 20 - z)) < 0.7;
    if (ly >= 8) return surf(x, y, ly === 8 ? 1.3 : 0.6, STEEL);
    if (web) return surf(x, y, 1.0, STEEL);
  });
  for (const [a, b] of TUBES) {
    for (const hx of [a + 6, b - 6]) for (let y = 62; y < 70; y++) p.px(hx, y, STEEL[3]);
    S(p, a - 2, 69, b + 2, 77, (x, y) => {             // lit rows y 72-75, x a..b-1: the game's flicker rect
      const ly = y - 69;
      if (ly < 3) return surf(x, y, 1.2, STEEL);
      if (ly < 7 && x >= a && x < b) return TUBE[ly === 4 ? 3 : 2];
      return surf(x, y, 0.7, STEEL);
    });
    p.glow((a + b) / 2, 73, 46, TUBE[2], 0.22);
  }
}

function wall(p) {
  // precast panels 80 wide with seams and lifting anchors; grime running down from the joins; a painted wainscot
  S(p, 0, 62, 639, DECK - 1, (x, y) => {
    const lx = x % 80, ly = y - 62;
    if (lx === 0) return surf(x, y, 0.5);
    if (lx === 1) return surf(x, y, 1.25);
    if (ly % 60 === 0) return surf(x, y, 0.55);
    if (ly % 60 === 1) return surf(x, y, 1.2);
    if ((lx === 10 || lx === 70) && ly % 60 === 8) return surf(x, y, 1.5, STEEL);
    const streak = noise2(x * 0.7, y * 0.02, 9) * noise2(x * 0.05, 1, 10) > 0.42 ? 0.82 : 1;
    const grain = 0.94 + h(x >> 1, y >> 1) * 0.1;
    if (y > 232) {                                                         // the wainscot: painted, scuffed
      if (y === 233) return dstep(HAZ, 0.45 + tubeK(x, y) * 0.4, x, y);
      return surf(x, y, (noise2(x * 0.15, y * 0.3, 11) > 0.7 ? 0.8 : 1.05) * grain, STEEL);
    }
    return surf(x, y, 1.0 * streak * grain + cyanK(x, y) * 0.15);
  });
  // cyan wash on the wall round each conduit
  S(p, 150, 62, 420, 250, (x, y) => { const k = cyanK(x, y); if (k > 0.15 && bay(x, y) + 0.5 < k * 0.5) return dstep(CY, 0.25 + k * 0.25, x, y); });
  // a high walkway on the left with a railing
  S(p, 0, 112, 156, 126, (x, y) => {
    const ly = y - 112;
    if (ly === 0) return surf(x, y, 1.6, STEEL);
    if (ly < 4) return surf(x, y, (x & 1) ? 1.0 : 0.7, STEEL);                          // grating edge
    if (ly < 6) return surf(x, y, 0.5, STEEL);
    if (x % 26 === 4) return surf(x, y, 0.8, STEEL);                                   // brackets
  });
  for (let x = 0; x < 156; x++) { p.px(x, 100, surf(x, 100, 1.3, STEEL)); p.px(x, 106, surf(x, 106, 0.9, STEEL)); if (x % 13 === 0) for (let y = 100; y < 112; y++) p.px(x, y, surf(x, y, 1.0, STEEL)); }
  // a door with a lit window, low on the right of the left wall
  S(p, 26, 246, 62, DECK - 1, (x, y) => {
    const lx = x - 26, ly = y - 246;
    if (lx < 2 || lx > 34 || ly < 2) return surf(x, y, lx === 0 || ly === 0 ? 1.4 : 0.6, STEEL);
    if (lx > 10 && lx < 24 && ly > 6 && ly < 16) return ly < 9 ? hex("#f0e2b0") : hex("#b8a070");
    return surf(x, y, 0.85 + (lx === 18 ? -0.3 : 0), STEEL);
  });
  p.glow(43, 257, 18, hex("#e8d090"), 0.25);
}

function conduits(p) {
  for (const cx of CONDUITS) {
    S(p, cx - 4, 0, cx + 4, 251, (x, y) => {
      const u = x - cx;
      if (Math.abs(u) === 4) return surf(x, y, u < 0 ? 0.6 : 1.3, STEEL);                // glass walls
      if (Math.abs(u) === 3) return dstep(CY, 0.3, x, y);
      if (Math.abs(u) <= 1) return dstep(CY, 0.45 + (u === 0 ? 0.08 : 0), x, y);           // the core, dim: the pulses run bright in it
      return dstep(CY, 0.3, x, y);
    });
    for (let y = 70; y < 250; y += 36) S(p, cx - 6, y, cx + 6, y + 3, (x, yy) => surf(x, yy, yy === y ? 1.5 : 0.8, STEEL));
    S(p, cx - 9, 250, cx + 9, 262, (x, y) => {                                          // the junction box at the foot
      const lx = x - cx + 9, ly = y - 250;
      if (ly === 0) return surf(x, y, 1.5, STEEL);
      if (lx === 3 && ly === 5) return CY[5];
      return surf(x, y, lx === 0 ? 1.2 : lx === 18 ? 0.5 : 0.85, STEEL);
    });
    for (let y = 262; y < DECK; y++) { p.px(cx - 1, y, STEEL[2]); p.px(cx, y, STEEL[4]); }
    p.glowLine(cx, 0, cx, 250, 9, CY[4], 0.1);
  }
}

function belt(p) {
  // the conveyor: a rubber belt with seams, a steel side frame with rollers, legs with cross braces to the floor
  S(p, 0, BELT, 639, BELT + 12, (x, y) => {
    const ly = y - BELT;
    if (ly === 0) return dstep(RUB, 0.7 + tubeK(x, y) * 0.3, x, y);
    if (ly === 1) return x % 40 === 0 ? RUB[0] : RUB[1];
    if (ly < 4) return surf(x, y, ly === 2 ? 1.5 : 1.0, STEEL);
    if (ly < 9) { const r = x % 14; return r < 6 ? surf(x, y, (r === 2 || r === 3) ? 1.5 : 0.95, STEEL) : surf(x, y, 0.6, STEEL); }
    return surf(x, y, ly === 9 ? 1.2 : 0.5, STEEL);
  });
  for (let lx = 30; lx < 640; lx += 72) {
    S(p, lx, BELT + 12, lx + 3, DECK - 1, (x, y) => surf(x, y, x === lx ? 1.4 : x === lx + 3 ? 0.5 : 0.95, STEEL));
    p.line(lx + 3, BELT + 22, lx + 33, BELT + 60, STEEL[2]);
    p.line(lx + 3, BELT + 60, lx + 33, BELT + 22, STEEL[2]);
    S(p, lx - 3, DECK - 3, lx + 6, DECK - 1, (x, y) => surf(x, y, y === DECK - 3 ? 1.3 : 0.7, STEEL));
  }
  // safety mesh under the belt's edge
  S(p, 0, BELT + 13, 639, BELT + 28, (x, y) => { if (((x + y) % 6 === 0 || (x - y + 600) % 6 === 0) && h(x >> 3, 1) > 0.2) return surf(x, y, 0.8, STEEL); });
}

function hopper(p) {
  // a riveted steel funnel: rim with a grating, plates tapering to the throat, rust round the seams, two legs
  const top = 95, bot = 180, x0 = 478, x1 = 586, t0 = 516, t1 = 542;
  for (const lx of [488, 575]) S(p, lx, 140, lx + 4, DECK - 1, (x, y) => surf(x, y, x === lx ? 1.4 : x === lx + 4 ? 0.5 : 0.9, STEEL));
  S(p, x0, top, x1, bot, (x, y) => {
    const k = (y - top) / (bot - top), l = x0 + (t0 - x0) * k, r = x1 + (t1 - x1) * k;
    if (x < l || x > r) return;
    const u = (x - l) / (r - l), lx = x - Math.round(l), rx = Math.round(r) - x, ly = y - top;
    if (ly < 5) return surf(x, y, ly === 0 ? 1.7 : ly < 3 ? ((x & 1) ? 1.25 : 0.8) : 0.55, STEEL);
    if (lx < 2 || rx < 2) return surf(x, y, lx < 2 ? (lx === 0 ? 2.2 : 1.6) : 0.5, STEEL);
    const seam = Math.abs(u * 6 - Math.round(u * 6)) < 0.03 || (ly - 5) % 22 === 0;
    if (seam) return surf(x, y, 0.7, STEEL);
    if ((ly - 5) % 22 === 3 && Math.round(u * 24) % 2 === 0 && Math.abs(u * 24 - Math.round(u * 24)) < 0.12) return surf(x, y, 2.2, STEEL);
    const curve = 0.62 + Math.sin(u * Math.PI) * 0.3 + (u < 0.35 ? 0.15 : 0) - k * 0.2;
    const rust = noise2(x * 0.06, y * 0.12, 13) + (1 - Math.abs(u - 0.5) * 2) * 0.1 + k * 0.15;
    return rust > 0.58 ? surf(x, y, curve * 1.35, RUST) : surf(x, y, curve * 1.8, STEEL);
  });
  S(p, 520, 180, 538, 210, (x, y) => {                                                 // the chute
    const lx = x - 520;
    if (y > 205) return surf(x, y, y === 206 ? 1.4 : 0.7, STEEL);
    return surf(x, y, lx === 0 ? 1.4 : lx === 18 ? 0.5 : 0.85 + (lx > 12 ? -0.15 : 0), STEEL);
  });
  p.text("BIN 7", 532, 122, HAZ[3], { font: "big", align: "center" });
}

function slogan(p) {
  // the holo pane: faint glass, scan lines, a bright frame top and bottom, the slogan in big letters
  S(p, 244, 70, 386, 98, (x, y) => {
    const ly = y - 70;
    if (ly === 0 || ly === 28) return CY[3];
    if (bay(x, y) + 0.5 < 0.35 && (y & 1)) return CY[1];
  });
  const txt = (gx, gy) => (gy < 2 ? CY[6] : CY[5]);
  p.text("EFFICIENCY", 320, 75, txt, { font: "big", align: "center" });
  p.text("IS LOYALTY", 320, 86, txt, { font: "big", align: "center" });
  p.glow(320, 84, 72, CY[4], 0.2);
}

function floor(p) {
  S(p, 0, DECK - 4, 639, 359, (x, y) => {
    if (y < DECK) return surf(x, y, y === DECK - 4 ? 1.4 : 0.8, STEEL);                 // the skirting
    if (y < DECK + 3) return ((x >> 3) & 1) ? HAZ[2] : RUB[1];                          // hazard edge
    const ly = y - DECK - 3, tx = (x + ((ly / 16) | 0) * 12) % 24;
    if (tx === 0 || ly % 16 === 0) return surf(x, y, 0.45);
    const scuff = noise2(x * 0.04, y * 0.15, 17) > 0.6 ? 0.85 : 1;
    return surf(x, y, (0.9 - ly * 0.004) * scuff * (0.95 + h(x >> 2, y >> 2) * 0.08));
  });
}

export function draw(p) {
  ceiling(p);
  wall(p);
  hopper(p);
  conduits(p);
  belt(p);
  slogan(p);
  floor(p);
}
