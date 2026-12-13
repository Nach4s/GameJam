// The scrapyard of cranes at a cold, dusty dawn, THE CONSTANT level 3: the whole 640x360 backdrop painted in code in
// the manner of the cargo rocket. A grey sky warming to peach round a low sun, ridges and heaps of junk in the haze
// with the sun on their rims, two lattice tower cranes (the near one rusty yellow), stacks of crushed scrap bales,
// the corporate sign on its posts, a rutted yard. A still: the game adds the hooks, the crows, the dust, the welder.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Scrapyard backdrop",
  desc: "A scrapyard at a cold dawn: a low peach sun in haze, junk heaps, two lattice tower cranes, crushed scrap bales, a sign on posts, a rutted yard.",
  tags: ["background", "industrial", "dawn", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 3 },
};

const R = (...a) => a.map(hex);
const SKY = R("#1c1c26", "#24242e", "#2e2e3a", "#383844", "#46444e", "#585058", "#6e5e60", "#8a6e66", "#a8826e", "#c89a7a", "#e8b890");
const RIDGE = R("#1e1e26", "#26262e", "#2e2e36", "#3a3840", "#48444a", "#5a5254");
const HEAP = R("#141416", "#1c1c1e", "#262426", "#322e2e", "#403a36", "#524840", "#6a5a4c", "#8a7058");
const YEL = R("#1a1206", "#2e1e08", "#4a300c", "#6a4610", "#8c5e16", "#b0781e", "#d49a2c", "#f0be4a");
const STEEL = R("#0e0e10", "#18171a", "#222024", "#2e2b2e", "#3c3838", "#4e4844", "#645a52", "#7e7064");
const SCRAP = [R("#1e0e0a", "#341812", "#4e2418", "#6a3220", "#8a4428"),      // rusted body panels
               R("#0e1420", "#162032", "#203048", "#2c4260", "#3c5678"),      // blue paint
               R("#200a0c", "#3a1014", "#561a1e", "#74262a", "#943436"),      // red paint
               R("#161618", "#26262a", "#3a3a40", "#56565e", "#7a7a84"),      // bare steel, chrome
               R("#141a10", "#20281a", "#2e3a24", "#3e4c30", "#52623e")];     // green paint
const DIRT = R("#16120e", "#201a14", "#2c241c", "#3a3026", "#4a3e30", "#5e4e3c");
const LCD = R("#061214", "#0c2a30", "#165058", "#2a8a96", "#6ad0dc", "#c8f4f8");
const SUN = R("#fff0d8", "#ffe0b8", "#f8c89a", "#e8a87e");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const SX = 556, SY = 178, GROUND = 308;
// light: the low sun from the right, a cool grey sky above; facing = how much a surface turns to the sun
const sunK = (x, y) => clamp(1 - Math.hypot(x - SX, (y - SY) * 1.6) / 520, 0, 1);
const lit = (x, y, facing = 0.5) => 0.34 + sunK(x, y) * 0.35 * (0.4 + facing);
const surf = (x, y, mat, ramp, facing) => dstep(ramp, lit(x, y, facing) * mat, x, y);

function sky(p) {
  S(p, 0, 0, 639, 300, (x, y) => {
    const d = Math.hypot(x - SX, (y - SY) * 1.9), warm = clamp(1 - d / 420, 0, 1);
    const strata = noise2(x * 0.007, y * 0.05, 3) * 0.6 + noise2(x * 0.025, y * 0.1, 4) * 0.4;
    let v = 0.2 + (Math.min(y, 230) / 230) * 0.18 + warm * warm * 0.6 + strata * 0.12;
    if (strata > 0.58 && ((y + (strata * 10 | 0)) % 9 === 0)) v += 0.06 + warm * 0.15;     // the lit underside of a cloud
    return dstep(SKY, v, x, y, 0.9);
  });
  S(p, SX - 16, SY - 16, SX + 16, SY + 16, (x, y) => {
    const d = Math.hypot(x + 0.5 - SX, y + 0.5 - SY);
    if (d < 12) return SUN[d < 9 ? 0 : d < 11 ? 1 : 2];
    if (d < 15 && bay(x, y) + 0.5 < (15 - d) / 3) return SUN[3];
  });
  p.glow(SX, SY, 90, SUN[2], 0.3);
}

const ridge = (x, base, amp, f, s) => base - amp * (noise2(x * f, 0.5, s) * 0.75 + noise2(x * f * 3.3, 1.5, s + 1) * 0.25);

function land(p) {
  S(p, 0, 120, 639, 290, (x, y) => {
    const r1 = ridge(x, 205, 62, 0.007, 7), r2 = ridge(x, 236, 44, 0.02, 9), r3 = ridge(x, 262, 40, 0.035, 11);
    const rim = (top) => (y - top < 2 && x > 300 ? 0.25 * sunK(x, y) : 0);
    if (y >= r3) {                                                       // near heaps of junk, jagged, with shapes in them
      const n = noise2(x * 0.15, y * 0.15, 13);
      return dstep(HEAP, 0.32 + rim(r3) * 2 + (n > 0.62 ? 0.12 : n < 0.3 ? -0.08 : 0) + sunK(x, y) * 0.2, x, y);
    }
    if (y >= r2) return dstep(RIDGE, 0.5 + rim(r2) * 1.5 + sunK(x, y) * 0.25, x, y, 0.8);
    if (y >= r1) return dstep(RIDGE, 0.3 + rim(r1) + sunK(x, y) * 0.2, x, y, 0.8);
  });
  // wrecks half-buried in the near heaps: car roofs and beams, drawn only inside the heap's silhouette
  for (let i = 0; i < 9; i++) {
    const x = 20 + i * 70 + ((h(i, 1) * 30) | 0), w = 14 + ((h(i, 3) * 12) | 0);
    const y = Math.ceil(ridge(x + w / 2, 262, 40, 0.035, 11)) + 2, ramp = SCRAP[(h(i, 4) * SCRAP.length) | 0];
    S(p, x, y, x + w, y + 6, (px, py) => {
      if (py < ridge(px, 262, 40, 0.035, 11) + 1) return;
      const ly = py - y; return surf(px, py, ly === 0 ? 1.4 : ly < 3 ? 1.0 : 0.6, ramp, 0.6);
    });
  }
}

// a lattice member: two chords and zig-zag web between them, painted in a ramp lit from the right
function lattice(p, x0, y0, x1, y1, ramp, vertical, k = 1) {
  S(p, x0, y0, x1, y1, (x, y) => {
    const u = vertical ? x - x0 : y - y0, w = vertical ? x1 - x0 : y1 - y0, along = vertical ? y - y0 : x - x0;
    if (u === 0 || u === w) return surf(x, y, (vertical ? (u === w ? 1.4 : 0.8) : (u === 0 ? 1.4 : 0.7)) * k, ramp, vertical ? 0.8 : 0.5);
    const z = along % (w * 2);
    if (Math.abs(u - (z < w ? z : 2 * w - z)) < 0.7) return surf(x, y, 1.0 * k, ramp, 0.5);
    if (along % (w * 2) === 0) return surf(x, y, 0.9 * k, ramp, 0.5);
  });
}

function cranes(p) {
  // the far crane, paler in the haze
  lattice(p, 505, 85, 512, 275, STEEL, true, 0.95);
  lattice(p, 398, 85, 632, 91, STEEL, false, 0.95);
  p.line(508, 70, 400, 85, STEEL[3]); p.line(508, 70, 630, 85, STEEL[3]);
  for (let y = 70; y < 85; y++) { p.px(507, y, STEEL[4]); p.px(509 + ((y - 70) >> 3), y, STEEL[3]); }
  S(p, 404, 91, 424, 99, (x, y) => surf(x, y, y === 91 ? 1.3 : 0.75, STEEL, 0.5));                  // counterweight
  S(p, 596, 89, 604, 91, (x, y) => STEEL[4]);                                                          // trolley
  // the near crane: tower, A-frame top, jib, counter-jib with weights, cab, ties, trolley
  lattice(p, 85, 45, 98, GROUND - 1, YEL, true);
  lattice(p, 98, 45, 365, 52, YEL, false);
  lattice(p, 20, 45, 85, 52, YEL, false);
  for (let y = 22; y < 45; y++) { const w = (y - 22) * 0.28; p.px(Math.round(91 - w), y, surf(91, y, 1.3, YEL, 0.5)); p.px(Math.round(92 + w), y, surf(92, y, 0.9, YEL, 0.8)); }
  p.line(92, 22, 365, 45, STEEL[2]); p.line(91, 22, 22, 45, STEEL[2]);
  S(p, 22, 52, 52, 68, (x, y) => {                                                                     // concrete counterweights
    const lx = (x - 22) % 10, ly = y - 52;
    if (lx === 0 || ly === 0 || ly === 8) return surf(x, y, lx === 0 ? 0.5 : 1.3, RIDGE, 0.5);
    return surf(x, y, 1.0 - ly * 0.02 + (noise2(x * 0.4, y * 0.4, 2) > 0.7 ? -0.15 : 0), RIDGE, 0.5);
  });
  S(p, 99, 53, 116, 67, (x, y) => {                                                                    // the cab, a lamp in it
    const lx = x - 99, ly = y - 53;
    if (lx > 2 && lx < 15 && ly > 2 && ly < 8) return ly < 5 ? hex("#ffe0a0") : hex("#c8945a");
    return surf(x, y, lx === 0 || ly === 0 ? 1.5 : 0.9, YEL, 0.6);
  });
  p.glow(108, 58, 14, hex("#ffd890"), 0.35);
  S(p, 299, 52, 311, 57, (x, y) => surf(x, y, y === 52 ? 1.5 : 0.8, STEEL, 0.6));                      // trolley
  for (const wx of [301, 309]) p.px(wx, 57, STEEL[1]);
  p.text("APX-3", 160, 46, YEL[0], { font: "mini" });
}

function bales(p) {
  // crushed scrap cubes: mixed panels in blotches, strap bands, a lit top and a sun side, stacked in rows
  const stacks = [[122, 200, 3], [210, 290, 3], [296, 365, 2], [543, 600, 3]];
  for (const [si, [x0, x1, rows]] of stacks.entries()) {
    for (let r = 0; r < rows; r++) {
      const y1 = 280 - r * 15, y0 = y1 - 14, inset = r * 3;
      for (let x = x0 + inset; x + 22 <= x1 - inset; x += 23) {
        const id = si * 100 + r * 10 + x;
        S(p, x, y0, x + 21, y1, (px, py) => {
          const lx = px - x, ly = py - y0;
          const n = noise2(px * 0.09 + id, py * 0.12, 5);
          const patch = SCRAP[(((h(id, 1) * 5) | 0) + (n > 0.62 ? 1 : n < 0.36 ? 3 : 0)) % 5];
          const crease = noise2(px * 0.35, py * 0.5, id % 31);
          let m = 0.95 + (crease > 0.66 ? 0.28 : crease < 0.3 ? -0.25 : 0);              // crumpled: lit folds and dents
          if (ly === 0) m = 1.5; else if (lx === 21) m = 1.25; else if (lx === 0 || ly === 14) m = 0.45;
          if (ly === 4 || ly === 10) return surf(px, py, 0.8, STEEL, 0.6);                // strap bands
          return surf(px, py, m, patch, lx > 14 ? 0.9 : 0.4);
        });
      }
    }
  }
}

function sign(p) {
  for (const px of [393, 477]) S(p, px, 145, px + 3, GROUND - 1, (x, y) => surf(x, y, x === px ? 0.8 : x === px + 3 ? 1.4 : 1.0, STEEL, 0.8));
  S(p, 375, 108, 495, 145, (x, y) => {
    const lx = x - 375, ly = y - 108;
    if (lx < 3 || ly < 3 || lx > 117 || ly > 34) return surf(x, y, lx === 0 || ly === 0 ? 1.5 : lx > 118 || ly > 35 ? 0.5 : 0.9, STEEL, 0.6);
    return dstep(LCD, 0.12 + (ly % 2 ? 0.03 : 0), x, y, 0.6);
  });
  const txt = (gx, gy) => (gy < 2 ? LCD[5] : LCD[4]);
  p.text("EVERY DEBT", 435, 115, txt, { font: "big", align: "center" });
  p.text("HAS A VECTOR", 435, 127, txt, { font: "big", align: "center" });
  p.glow(435, 126, 60, LCD[3], 0.22);
}

function yard(p) {
  S(p, 0, 280, 639, 359, (x, y) => {
    const rut = Math.abs(((y - 280) * 7 + x * 0.3) % 40 - 20) < 2 && y > 290;
    const n = noise2(x * 0.12, y * 0.3, 21);
    if (n > 0.72) return surf(x, y, 0.75, SCRAP[3], 0.5);                               // scattered scrap
    return surf(x, y, (0.85 + Math.min(y - 280, 40) * 0.01) * (rut ? 0.7 : 1) * (0.92 + h(x >> 1, y, 3) * 0.14), DIRT, 0.4);
  });
}

export function draw(p) {
  sky(p);
  land(p);
  cranes(p);
  yard(p);
  bales(p);
  sign(p);
}
