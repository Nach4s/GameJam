// The launch shaft of THE CONSTANT (level 5), the whole 640x360 backdrop painted by hand in code, in the same
// manner as the cargo rocket that stands in it: ramps in hard steps, Bayer-dithered where light falls off, plates
// with seams, bevels, bolts and rust drips, pipes and girders shaded as solids, two lattice gantry towers, three
// umbilical arms with hoses, a neon slogan, flood lamps. Light: floods from the upper left and right, a cold
// skylight from the shaft's mouth, the exhaust's warm glow from the trench below. A still (the game moves things).
// Coordinates are the game's art grid; the deck the rocket stands on is y 308.
import { noise2, clamp, hex, textWidth } from "../../core/index.js";

export const meta = {
  name: "Launch shaft backdrop",
  desc: "Inside a rocket launch shaft: riveted rusty plates, girders, pipes, lattice towers, umbilical arms with hoses, a neon sign, flood lamps; floodlit, warm from the trench.",
  tags: ["background", "industrial", "scifi", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 5 },
};

const R = (...a) => a.map(hex);
const WALL = R("#0f0a0c", "#160f11", "#1e1517", "#271c1d", "#312323", "#3d2b29", "#4a3430", "#5a3f38", "#6c4c42");
const HOT  = R("#1a0d0c", "#2a1310", "#3e1a12", "#562314", "#723018", "#92401c", "#b45622", "#d8742c");
const STEEL = R("#0c090b", "#161114", "#211a1c", "#2e2425", "#3e3130", "#52413c", "#6a5449", "#866a58", "#a4846a");
const RUST = R("#2a120a", "#421c0e", "#5e2a14", "#7a3a1c", "#96502a");
const GREY = R("#0e0e12", "#16161c", "#1e1f26", "#282a32", "#33363e", "#40434b", "#4e525a", "#60646a", "#767a7e");
const FROST = R("#3a4452", "#56647a", "#7c8ea4", "#a8bcd0");
const SKY = R("#04061a", "#080c26", "#0e1434", "#161e44");
const NEON = R("#3a0c10", "#7a1820", "#c8323a", "#ff6a5a", "#ffc8b8");
const PIPE_Y = R("#2a1e0c", "#4a3410", "#6e4e16", "#94681e", "#b88a2a", "#d8aa44");
const PIPE_R = R("#2a0c0c", "#4a1414", "#6a1c1a", "#8c2a22", "#ae3a2c");
const HAZ = R("#1c160c", "#a07a1a", "#d4a82c");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
// a ramp step, dithered so light falls off in pixel-art bands rather than smooth gradients
const dstep = (ramp, v, x, y) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * 0.45), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };

// shade over whole pixels: the painter hands centres (x + 0.5); seams and bolts test whole coordinates
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const MOUTH0 = 180, MOUTH1 = 460, RIM = 24, DECK = 308;
const TOWERS = [[38, 67], [573, 602]];
const ARMS = [[67, 284, 108], [67, 284, 209], [356, 573, 151]];   // x0, x1, top (workers walk at top - 1)
const ROCKET = [285, 355];

// the light that reaches a point of the back wall (0..~1.2), and the exhaust's warm share
function lamp(x, y, lx, ly, r, k, dx, dy) {
  const vx = x - lx, vy = y - ly, d = Math.hypot(vx, vy);
  if (d > r) return 0;
  const cone = clamp(((vx * dx + vy * dy) / (d + 1e-6) - 0.25) / 0.6, 0, 1);
  return k * cone * (1 - d / r) ** 1.2;
}
function shadowed(x, y) {   // the rocket's shadow on the wall from the left flood: a band to its right
  return x > ROCKET[1] && x < ROCKET[1] + 46 + (y - 40) * 0.12 && y > 40 ? 0.45 : 1;
}
function cool(x, y) {
  let v = 0.34;
  v += lamp(x, y, 83, 43, 360, 0.7, 0.78, 0.62) * shadowed(x, y);
  v += lamp(x, y, 557, 108, 300, 0.55, -0.85, 0.52);
  v += 0.3 * clamp(1 - y / 130, 0, 1) * clamp(1 - Math.abs(x - 320) / 240, 0, 1);
  return v * (0.72 + 0.28 * Math.sin(Math.PI * x / 640));
}
const warm = (x, y) => 0.8 * clamp(1 - Math.hypot((x - 320) / 330, (y - 318) / 90), 0, 1) ** 1.6;
// a wall-like surface: mat scales the light (seams < 1 < bevels); warm light switches it onto the hot ramp
function surf(x, y, mat, ramp = WALL) {
  const c = cool(x, y) * mat, w = warm(x, y) * mat;
  if (w > c * 1.1 && w > 0.2) return dstep(HOT, c * 0.4 + w, x, y);
  return dstep(ramp, c + w * 0.45, x, y);
}

function sky(p) {
  S(p, MOUTH0, 0, MOUTH1 - 1, RIM - 1, (x, y) => {
    let c = dstep(SKY, 0.95 - y / RIM * 0.6, x, y);
    const s = h(x | 0, y | 0, 3);
    if (s > 0.985) c = s > 0.996 ? hex("#e8ecff") : hex("#8890b8");
    return c;
  });
}

function wall(p) {
  S(p, 0, 0, 639, DECK - 1, (x, y) => {
    if (y < RIM && x >= MOUTH0 && x < MOUTH1) return;          // the mouth, open to the sky
    if (y < RIM) {                                               // the rim: thick concrete, frost, icicles under it
      const n = noise2(x * 0.08, y * 0.3, 7);
      if (n > 0.62) return dstep(FROST, 0.4 + n * 0.5, x, y);
      return surf(x, y, 0.8 + n * 0.3);
    }
    // plates 32 x 48, every other row offset half a plate
    const row = Math.floor((y - RIM) / 48), ly = (y - RIM) - row * 48;
    const off = (row & 1) * 16, col = Math.floor((x + off) / 32), lx = (x + off) - col * 32;
    let mat = 0.9 + h(col, row) * 0.18;
    const kind = h(col, row, 5);                                 // most plates rusty steel; some grey refits, some hatches
    const ramp = kind > 0.88 ? GREY : WALL;
    if (lx === 0 || ly === 0) return surf(x, y, 0.3);            // seam
    if (lx === 1 || ly === 1) mat *= 1.35;                       // the bevel catching the flood
    else if (lx === 31 || ly === 47) mat *= 0.6;                 // the plate's lower lip, in its own shade
    if (kind > 0.93 && lx > 6 && lx < 26 && ly > 8 && ly < 40) { // a hatch: a recessed door with a handle
      if (lx === 7 || ly === 9) return surf(x, y, 0.45, ramp);
      if (lx === 25 || ly === 39) return surf(x, y, 1.35, ramp);
      if (lx > 19 && lx < 23 && ly > 22 && ly < 26) return surf(x, y, ly === 23 ? 1.6 : 0.6, STEEL);
      return surf(x, y, mat * 0.85, ramp);
    }
    if (row === 2 && ly > 18 && ly < 26) return surf(x, y, ly === 19 ? 1.2 : 0.95, RUST);   // a faded band painted round the shaft
    const bolt = (lx === 3 || lx === 28) && (ly === 4 || ly === 43);
    const boltS = (lx === 4 || lx === 29) && (ly === 5 || ly === 44);
    if (bolt) mat = 1.45; else if (boltS) mat = 0.5;
    // rust drips from the lower bolts, soot climbing from the trench, frost creeping down from the rim
    if ((lx === 3 || lx === 28) && ly > 44 && h(col, row, lx) > 0.45 && ly < 44 + 3 + h(col, row, 9) * 30) return surf(x, y, mat * 0.9, RUST);
    const streak = noise2(x * 0.9, y * 0.04, 12) * (0.4 + 0.6 * noise2(x * 0.05, y * 0.02, 13));
    if (streak > 0.6 && ly > 2 && ly < 30) return surf(x, y, mat * 0.85, RUST);
    const soot = clamp((y - 220) / 88, 0, 1) * (0.5 + 0.5 * noise2(x * 0.06, y * 0.1, 4));
    mat *= 1 - soot * 0.55;
    if (y < 64 && noise2(x * 0.12, y * 0.12, 8) > 0.7 + (y - RIM) / 60) return dstep(FROST, 0.35 + cool(x, y) * 0.5, x, y);
    return surf(x, y, mat, ramp);
  });
  // icicles hanging off the rim either side of the mouth
  for (let i = 0; i < 26; i++) {
    const x = (h(i, 1) < 0.5 ? 6 + h(i, 2) * 168 : 466 + h(i, 2) * 168) | 0, L = 2 + (h(i, 3) * 7 | 0);
    for (let k = 0; k < L; k++) p.px(x, RIM + k, dstep(FROST, 0.8 - k / L * 0.5, x, RIM + k));
  }
  // the mouth's lip: a lit edge of concrete
  for (let x = MOUTH0; x < MOUTH1; x++) { p.px(x, RIM, dstep(FROST, 0.75, x, RIM)); p.px(x, RIM + 1, surf(x, RIM + 1, 0.6)); }
}

// a horizontal girder: lit top, web with rivets, shaded underside
function girder(p, x0, x1, y0, hgt, ramp = STEEL) {
  S(p, x0, y0, x1, y0 + hgt - 1, (x, y) => {
    const ly = y - y0;
    let m = ly === 0 ? 1.5 : ly === 1 ? 1.2 : ly === hgt - 1 ? 0.45 : ly === hgt - 2 ? 0.7 : 0.95;
    if (ly === 3 && (x % 7) === 0) m = 1.6;
    if (ly === 4 && (x % 7) === 1) m = 0.5;
    return surf(x, y, m, ramp);
  });
}

// a vertical pipe: a cylinder lit from the left, flanges every so often, its own colour ramp
function pipe(p, x0, w, y0, y1, ramp, flange = 44) {
  S(p, x0 - 1, y0, x0 + w, y1, (x, y) => {
    const fl = ((y - y0) % flange) < 3;
    if ((x < x0 || x >= x0 + w) && !fl) return;
    const n = ((x - x0 + 0.5) / w) * 2 - 1, nz = Math.sqrt(Math.max(0, 1 - n * n));
    let k = clamp(-n * 0.55 + nz * 0.75, 0, 1) * (fl ? 1.15 : 1);
    if (fl && ((y - y0) % flange) === 2) k *= 0.5;
    return dstep(ramp, (cool(x, y) * 1.3 + warm(x, y) * 0.5) * (0.35 + k * 0.85), x, y);
  });
}

function cables(p) {
  // three bundles sagging between the towers, below the rim
  for (const [ya, yb, sag, c] of [[40, 46, 26, 0.35], [44, 52, 34, 0.25], [58, 60, 20, 0.3]]) {
    for (let x = 67; x <= 573; x++) {
      const u = (x - 67) / 506, y = Math.round(ya + (yb - ya) * u + Math.sin(Math.PI * u) * sag);
      p.px(x, y, dstep(STEEL, c, x, y));
      if ((x & 1) === 0) p.px(x, y + 1, dstep(STEEL, c * 0.6, x, y));
    }
  }
}

function towers(p) {
  for (const [x0, x1] of TOWERS) {
    const left = x0 < 320;
    // the shadow the tower throws on the wall behind
    S(p, x0 + (left ? 4 : -6), RIM, x1 + (left ? 6 : -4), DECK - 1, (x, y) => surf(x, y, 0.35));
    // legs: box sections with a lit face and a dark face
    for (const lx of [x0, x1 - 4]) S(p, lx, 0, lx + 4, DECK - 1, (x, y) => {
      const k = x - lx; return surf(x, y, k === 0 ? 1.55 : k === 1 ? 1.2 : k === 4 ? 0.4 : 0.8, STEEL);
    });
    // struts and cross braces in bays of 24
    for (let y = RIM + 4; y < DECK; y += 24) {
      for (let x = x0 + 5; x < x1 - 4; x++) { p.px(x, y, surf(x, y, 1.35, STEEL)); p.px(x, y + 1, surf(x, y + 1, 0.55, STEEL)); }
      for (let k = 0; k < 22; k++) {
        const u = k / 22, ya = y + 2 + k, xa = Math.round(x0 + 5 + u * (x1 - x0 - 10)), xb = Math.round(x1 - 5 - u * (x1 - x0 - 10));
        if (ya < DECK) { p.px(xa, ya, surf(xa, ya, 1.1, STEEL)); p.px(xb, ya, surf(xb, ya, 0.7, STEEL)); }
      }
    }
    // a ladder on the outer face
    const lx = left ? x0 - 5 : x1 + 1;
    for (let y = RIM; y < DECK; y++) {
      p.px(lx, y, surf(lx, y, 0.9, STEEL)); p.px(lx + 3, y, surf(lx + 3, y, 0.7, STEEL));
      if (y % 5 === 0) { p.px(lx + 1, y, surf(lx + 1, y, 1.3, STEEL)); p.px(lx + 2, y, surf(lx + 2, y, 1.1, STEEL)); }
    }
  }
  // the lift's guide rails on the inner face of the left tower
  for (const gx of [66, 83]) for (let y = 18; y < DECK; y++) p.px(gx, y, surf(gx, y, gx === 66 ? 1.3 : 0.7, STEEL));
  // beacon shelves
  for (const [bx, by] of [[73, 86], [566, 86], [73, 187], [566, 187]]) {
    S(p, bx - 8, by, bx + 8, by + 3, (x, y) => surf(x, y, y === by ? 1.5 : 0.7, STEEL));
    p.px(bx - 7, by + 4, surf(bx - 7, by + 4, 0.6, STEEL)); p.px(bx + 7, by + 4, surf(bx + 7, by + 4, 0.6, STEEL));
  }
}

function arms(p) {
  for (const [x0, x1, top] of ARMS) {
    const toRocket = x1 < 320 ? 1 : -1;
    // the shadow under the arm on the wall
    S(p, x0, top + 11, x1, top + 16, (x, y) => surf(x, y, 0.45));
    // a truss beam: top chord, triangles, bottom chord
    S(p, x0, top, x1, top + 10, (x, y) => {
      const ly = y - top, u = (x - x0) % 12;
      if (ly <= 1) return surf(x, y, ly === 0 ? 1.6 : 1.15, STEEL);
      if (ly >= 9) return surf(x, y, ly === 9 ? 0.95 : 0.5, STEEL);
      const d1 = Math.abs(u - (ly - 1) * 0.75), d2 = Math.abs(12 - u - (ly - 1) * 0.75);
      if (d1 < 0.9) return surf(x, y, 1.15, STEEL);
      if (d2 < 0.9) return surf(x, y, 0.75, STEEL);
      if (u === 0) return surf(x, y, 0.95, STEEL);
    });
    // the handrail the crew holds
    for (let x = x0; x <= x1; x++) { p.px(x, top - 8, surf(x, top - 8, 1.3, STEEL)); if ((x - x0) % 16 === 0) for (let y = top - 7; y < top; y++) p.px(x, y, surf(x, y, 0.9, STEEL)); }
    // a hose sagging under it, to a clamp at the rocket
    const hx0 = toRocket > 0 ? x0 + 6 : x1 - 6, hx1 = toRocket > 0 ? x1 - 8 : x0 + 8;
    for (let k = 0; k <= Math.abs(hx1 - hx0); k++) {
      const x = hx0 + k * Math.sign(hx1 - hx0), u = k / Math.abs(hx1 - hx0), y = Math.round(top + 12 + Math.sin(Math.PI * u) * 22);
      p.px(x, y - 1, surf(x, y, 1.0, PIPE_Y)); p.px(x, y, surf(x, y, 0.75, PIPE_Y)); p.px(x, y + 1, surf(x, y, 0.45, PIPE_Y));
      if (k % 9 === 0) { p.px(x, y - 1, surf(x, y, 1.4, STEEL)); p.px(x, y + 1, surf(x, y, 0.8, STEEL)); }
    }
    // the clamp head at the rocket end
    const cx = toRocket > 0 ? x1 - 9 : x0, cw = 10;
    S(p, cx, top - 4, cx + cw - 1, top + 14, (x, y) => {
      const lx = x - cx, ly = y - top + 4;
      let m = lx === 0 || ly === 0 ? 1.45 : lx === cw - 1 || ly === 18 ? 0.45 : 0.9;
      if (ly > 6 && ly < 12 && lx > 1 && lx < cw - 2) return dstep(HAZ, (lx + ly) % 4 < 2 ? 0.95 : 0.1, x, y);
      return surf(x, y, m, STEEL);
    });
  }
}

function sign(p) {
  const msg = "FUEL IS DEBT", w = textWidth(msg, "big") * 1 + 22, x0 = 102, y0 = 61, x1 = x0 + w, y1 = 85;
  // chains to the rim
  for (const cx of [x0 + 8, x1 - 8]) for (let y = RIM; y < y0; y++) p.px(cx, y, surf(cx, y, (y & 1) ? 1.3 : 0.6, STEEL));
  // the box: a dark steel frame with bolts, a black glass face
  S(p, x0, y0, x1, y1, (x, y) => {
    const lx = x - x0, ly = y - y0, edge = lx < 2 || ly < 2 || lx > w - 2 || ly > y1 - y0 - 2;
    if (edge) return surf(x, y, lx === 0 || ly === 0 ? 1.4 : (lx > w - 1 || ly > y1 - y0 - 1) ? 0.4 : 0.9, STEEL);
    return dstep(NEON, 0.08 + (ly < 6 ? 0.05 : 0), x, y);
  });
  for (const [bx, by] of [[x0 + 1, y0 + 1], [x1 - 1, y0 + 1], [x0 + 1, y1 - 1], [x1 - 1, y1 - 1]]) p.px(bx, by, surf(bx, by, 1.7, STEEL));
  // neon tubes: a dark-red tube shadow, a hot line, a bright core; the glow is real light
  const tx = x0 + 11, ty = y0 + 8;
  p.text(msg, tx + 1, ty + 1, NEON[0], { font: "big" });
  p.text(msg, tx, ty, (gx, gy) => (gy === 0 ? NEON[4] : gy < 3 ? NEON[3] : NEON[2]), { font: "big" });
  p.glow((x0 + x1) / 2, (y0 + y1) / 2, 70, NEON[2], 0.22);
  p.glow((x0 + x1) / 2, (y0 + y1) / 2, 30, NEON[3], 0.2);
}

function floods(p) {
  for (const [lx, ly, dir] of [[83, 43, 1], [557, 108, -1]]) {
    // a bracket into the tower, a housing, a hot lens
    for (let k = 0; k < 9; k++) p.px(lx - dir * (6 + k), ly + 2, surf(lx, ly, 1.1, STEEL));
    S(p, lx - 6, ly - 4, lx + 6, ly + 4, (x, y) => {
      const ux = (x - lx) * dir, uy = y - ly;
      if (ux > 3 && Math.abs(uy) < 4) return ux > 4 ? hex("#fff6dc") : hex("#ffd890");
      return surf(x, y, uy < -2 ? 1.5 : uy > 2 ? 0.5 : 0.95, STEEL);
    });
    p.glow(lx + dir * 6, ly, 22, hex("#ffe0a0"), 0.55);
  }
}

function details(p) {
  // girders: under the rim and above the deck
  girder(p, 0, 639, RIM + 2, 7);
  girder(p, 0, 639, 288, 8);
  // pipes: a gas line, a fire main, a thin conduit
  pipe(p, 140, 7, RIM + 9, DECK - 1, PIPE_Y, 46);
  pipe(p, 470, 8, RIM + 9, DECK - 1, PIPE_R, 52);
  pipe(p, 500, 3, RIM + 9, DECK - 1, STEEL, 30);
  pipe(p, 238, 4, RIM + 9, 287, STEEL, 38);
  // a valve wheel and a gauge on the gas line
  for (let a = 0; a < 40; a++) { const t = a / 40 * Math.PI * 2, x = Math.round(143 + Math.cos(t) * 6), y = Math.round(170 + Math.sin(t) * 6); p.px(x, y, dstep(PIPE_R, 0.6 + Math.cos(t + 2.3) * 0.35, x, y)); }
  p.line(137, 170, 149, 170, PIPE_R[2]); p.line(143, 164, 143, 176, PIPE_R[2]);
  p.disc(155, 140, 4, hex("#2a2422")); p.disc(155, 140, 3, hex("#d8d0c0")); p.line(155, 140, 157, 138, hex("#c8323a")); p.px(152, 138, hex("#ffffff"));
  // stencils on the wall: the shaft number, a warning, the depth marks
  p.text("SHAFT 05", 366, 40, (gx, gy) => surf(366 + gx * 2, 40 + gy * 2, 1.7), { font: "big", scale: 2 });
  p.text("KEEP CLEAR OF ARMS", 520, 222, (gx, gy) => surf(520, 222, 1.6), { font: "mini", align: "right" });
  for (let y = 60; y < 290; y += 48) { p.text(String((290 - y) * 2).padStart(3, "0"), 4, y, surf(4, y, 1.5), { font: "mini" }); p.line(4, y + 7, 16, y + 7, surf(4, y, 1.3)); }
  // a vent grille low on the wall, warm air shimmering out of it
  S(p, 206, 238, 232, 262, (x, y) => {
    const lx = x - 206, ly = y - 238;
    if (lx === 0 || ly === 0) return surf(x, y, 1.5, STEEL);
    if (lx === 26 || ly === 24) return surf(x, y, 0.4, STEEL);
    return ly % 4 === 1 ? surf(x, y, 1.2, STEEL) : dstep(HOT, 0.25 + warm(x, y) * 0.5, x, y);
  });
  // the control cabinet by the countdown: doors, a slit of screens, warning label
  S(p, 440, 246, 520, 287, (x, y) => {
    const lx = x - 440, ly = y - 246;
    if (lx === 0 || ly === 0) return surf(x, y, 1.5, STEEL);
    if (lx === 80 || ly === 41) return surf(x, y, 0.4, STEEL);
    if (lx === 40) return surf(x, y, 0.5, STEEL);
    if (ly > 5 && ly < 12 && lx > 4 && lx < 76 && lx !== 40) return (lx + ly) % 9 === 0 ? hex("#3aa8c0") : hex("#0c2630");
    return surf(x, y, 0.95 + (ly < 3 ? 0.15 : 0), STEEL);
  });
  for (const lx of [446, 486]) for (let k = 0; k < 6; k++) p.px(lx + k * 4, 263, k % 3 === 0 ? hex("#ff4a4a") : k % 3 === 1 ? hex("#6aff9a") : hex("#f0c83a"));
  p.rect(492, 274, 20, 8, HAZ[1]); p.text("HV", 496, 276, HAZ[0], { font: "mini" });
  // the countdown's mount: a post up from the deck to the panel
  for (let y = 237; y < 288; y++) { p.px(410, y, surf(410, y, 1.3, STEEL)); p.px(411, y, surf(411, y, 0.6, STEEL)); }
  S(p, 390, 224, 431, 238, (x, y) => surf(x, y, (x === 390 || y === 224) ? 1.5 : 0.55, STEEL));
}

function deck(p) {
  // the trench below the deck, glowing from the exhaust; the deck plate; hazard edge
  S(p, 0, DECK, 639, 359, (x, y) => {
    const ly = y - DECK;
    if ((x % 10) < 2 && ly > 3) return dstep(STEEL, 0.15, x, y);
    return dstep(HOT, warm(x, y) * 1.2 - ly * 0.004, x, y);
  });
  S(p, 0, 296, 639, DECK - 1, (x, y) => {
    const ly = y - 296;
    if (ly < 4) return dstep(HAZ, ((x + ly) % 12) < 6 ? 0.9 * (0.6 + cool(x, y) * 0.5) : 0.05, x, y);
    if (ly === 4) return surf(x, y, 1.5, STEEL);
    return surf(x, y, (x % 6 === 0) ? 0.5 : 0.95, STEEL);
  });
}

export function draw(p) {
  wall(p);
  sky(p);
  details(p);
  cables(p);
  towers(p);
  arms(p);
  sign(p);
  floods(p);
  deck(p);
}
