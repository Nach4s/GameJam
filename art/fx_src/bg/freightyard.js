// The freight yard at night, THE CONSTANT level 2: the whole 640x360 backdrop painted in code in the manner of the
// cargo rocket. Warm smog lit from below, the city's blocks and windows, the far road, stacks of corrugated
// containers, a brick smokestack with its aviation lamp, the gantry crane with its LED slogan, two sodium flood
// towers throwing cones of light, the signal, the tracks. A still: the game adds the cars, the trolley and hook,
// the signal's colour, the moths, the smoke.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Freight yard backdrop",
  desc: "A freight yard at night: sodium floodlights in smog, a lit city, stacked corrugated containers, a smokestack, a gantry crane with an LED slogan, rails.",
  tags: ["background", "industrial", "night", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 2 },
};

const R = (...a) => a.map(hex);
const SMOG = R("#0e0a0e", "#160f14", "#20141a", "#2c1a1e", "#3a2222", "#4a2c26", "#5e3a2c", "#764a32", "#8e5c3a");
const CITY = R("#0a080c", "#110d12", "#18131a", "#211a22", "#2c222a");
const STEEL = R("#0a0809", "#141011", "#1e1819", "#2a2222", "#382d2a", "#483a34", "#5c4a40", "#74604e", "#90785e");
const BRICK = R("#140a08", "#22100c", "#321812", "#442018", "#582a1e", "#6e3626");
const CONT = [R("#1a0a08", "#2e120e", "#461c14", "#5e281a", "#783420", "#94442a"),     // rust red
              R("#081410", "#0e201c", "#163028", "#1e4236", "#285646", "#346a58"),     // teal
              R("#1a1206", "#2e200a", "#46320e", "#5e4414", "#78581a", "#946e22"),     // ochre
              R("#0e0e12", "#18181e", "#24242c", "#32323c", "#42424e", "#545462"),     // grey
              R("#080c1a", "#0e162c", "#162242", "#20305a", "#2c4074", "#3a528e")];    // blue
const SOD = R("#3a1a08", "#7a3a10", "#c8681c", "#ffa64a", "#ffd090", "#fff4d8");
const AMB = R("#2a1004", "#6a2a08", "#c8601a", "#ff9a3a", "#ffd08a");
const GRN = R("#0a2a14", "#1a6a34", "#4ade80");
const REDL = R("#3a0a0e", "#a01c24", "#e63946", "#ff8a8a");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const GROUND = 308;
// sodium light from the two flood towers, falling in cones; a little green by the signal
const cone = (x, y, lx, ly) => { const dy = y - ly; if (dy < -4) return 0; const w = 30 + dy * 0.85; return clamp(1 - Math.abs(x - lx) / w, 0, 1) * clamp(1 - dy / 330, 0, 1); };
const sod = (x, y) => clamp(0.9 * Math.max(cone(x, y, 56, 48), cone(x, y, 575, 39)) + 0.5 * Math.max(0, 1 - Math.hypot(x - 56, y - 45) / 120, 1 - Math.hypot(x - 575, y - 36) / 120), 0, 1.2);
const lit = (x, y) => 0.3 + sod(x, y) * 0.75;
const surf = (x, y, mat, ramp = STEEL) => dstep(ramp, lit(x, y) * mat, x, y);

function sky(p) {
  S(p, 0, 0, 639, 250, (x, y) => {
    const n = noise2(x * 0.008, y * 0.035, 1) * 0.6 + noise2(x * 0.03, y * 0.08, 2) * 0.4;
    const glow = clamp((y - 30) / 190, 0, 1);                              // the city lights the smog from below
    return dstep(SMOG, 0.12 + glow * 0.45 + n * 0.25 + sod(x, y) * 0.15, x, y, 0.8);
  });
}

function city(p) {
  // two rows of blocks: far ones paler in the smog, near ones dark with more windows
  for (const [row, y0, hmax, ramp, lum] of [[0, 150, 90, 3, 0.55], [1, 175, 70, 1, 0.4]]) {
    let x = -10;
    for (let i = 0; x < 650; i++) {
      const w = 22 + ((h(i, row, 1) * 40) | 0), ht = 30 + ((h(i, row, 2) * hmax) | 0), top = 250 - ht + (row ? 8 : -12);
      S(p, x, top, x + w - 1, 250, (px, py) => {
        const edge = px === x;
        if ((px - x) % 4 === 1 && (py - top) % 5 === 2 && py > top + 2 && h(px >> 2, py, i + row * 50) > 0.62) return h(px, py, 3) > 0.8 ? hex("#8ae8f8") : AMB[3 + (h(px, py, 4) > 0.6 ? 1 : 0)];
        return dstep(CITY, (edge ? lum + 0.15 : lum) + (py - top) * 0.002, px, py);
      });
      if (h(i, row, 5) > 0.7) { for (let k = 0; k < 10; k++) p.px(x + (w >> 1), top - k, CITY[2]); p.px(x + (w >> 1), top - 10, REDL[2]); }
      x += w + ((h(i, row, 6) * 6) | 0);
    }
  }
  // the far road on its embankment: a dark band with a lit rail
  S(p, 0, 236, 639, 242, (x, y) => (y === 236 ? (x % 12 < 2 ? AMB[2] : CITY[3]) : CITY[1]));
}

function yard(p) {
  // the yard's floor between the road and the tracks: asphalt, oil stains, painted lane lines, lit by the sodium
  S(p, 0, 243, 639, 294, (x, y) => {
    if (y === 270 && (x % 24) < 12) return dstep(AMB, 0.35 + sod(x, y) * 0.3, x, y);
    const stain = noise2(x * 0.05, y * 0.2, 31) > 0.66 ? 0.7 : 1;
    return surf(x, y, (0.55 + (y - 243) * 0.008) * stain * (0.92 + h(x >> 1, y >> 1, 5) * 0.12), STEEL);
  });
}

function containers(p) {
  // stacks of corrugated boxes: ribs every 2 px, doors with lock bars on some, a lit top edge, a stencil
  const stacks = [[0, 2], [70, 3], [150, 2], [250, 3], [330, 2], [460, 3], [540, 2], [606, 3]];
  for (const [i, [sx, n]] of stacks.entries()) {
    for (let k = 0; k < n; k++) {
      const w = 64 + ((h(i, k, 1) * 18) | 0), x0 = sx + ((h(i, k, 2) * 10) | 0) - 6, y1 = 294 - k * 24, y0 = y1 - 23;
      const ramp = CONT[(h(i, k, 3) * CONT.length) | 0], door = h(i, k, 4) > 0.5;
      S(p, x0, y0, x0 + w - 1, y1, (x, y) => {
        const lx = x - x0, ly = y - y0;
        if (ly === 0) return surf(x, y, 1.7, ramp);
        if (ly === 23 || lx === w - 1) return surf(x, y, 0.4, ramp);
        if (lx === 0 || lx === 1) return surf(x, y, lx === 0 ? 1.4 : 0.6, ramp);
        if (ly < 3 || ly > 20) return surf(x, y, 0.75, ramp);                           // rails top and bottom
        if (door && lx > w - 24) {                                                       // the doors: lock bars
          if ((lx - (w - 24)) % 6 === 2) return surf(x, y, 1.3, STEEL);
          if (lx === w - 12) return surf(x, y, 0.4, ramp);
        }
        const rib = (lx & 1) ? 1.15 : 0.82;
        const rust = noise2(x * 0.3, y * 0.15, i * 7 + k) > 0.7 ? 0.75 : 1;
        return surf(x, y, rib * rust, ramp);
      });
      if (h(i, k, 5) > 0.4) p.text(["APX", "CNST", "VRD", "OXO"][(h(i, k, 6) * 4) | 0] + " " + ((h(i, k, 7) * 900 + 100) | 0), x0 + 5, y0 + 9, surf(x0 + 5, y0 + 9, 1.9, STEEL), { font: "mini" });
    }
  }
}

function stack(p) {
  // a tapered brick chimney with bands, a lip, ladder rungs, the red aviation lamp near the top
  S(p, 126, 62, 150, 250, (x, y) => {
    const half = 7 + (y - 62) * 0.02, cx = 138, lx = x - (cx - half);
    if (x < cx - half || x > cx + half) return;
    const n = (x + 0.5 - cx) / half, k = clamp(-n * 0.45 + Math.sqrt(1 - n * n) * 0.8, 0, 1);
    if (y < 66) return surf(x, y, y === 62 ? 1.6 : 0.8, STEEL);
    const band = (y - 66) % 36 < 3, brick = ((y >> 1) & 1) ? (x % 4 === 0) : (x % 4 === 2);
    if (band) return surf(x, y, 0.5 + k, STEEL);
    return surf(x, y, (0.45 + k * 0.85) * ((y & 1) === 0 || brick ? 0.75 : 1), BRICK);
  });
  for (let y = 80; y < 240; y += 4) p.px(144 + ((y - 62) * 0.02 | 0), y, STEEL[5]);
  p.rect(135, 68, 6, 4, REDL[2]); p.rect(136, 68, 3, 2, REDL[3]); p.glow(138, 70, 16, REDL[2], 0.45);
}

function gantry(p) {
  // legs with diagonal bracing, the box girder, the LED slogan, the trolley's rail
  for (const lx of [216, 424]) {
    S(p, lx, 98, lx + 12, GROUND - 1, (x, y) => {
      const u = x - lx;
      if (u === 0 || u === 12) return surf(x, y, u === 0 ? 1.4 : 0.5);
      if (u === 1 || u === 11) return surf(x, y, 0.9);
      const v = (y - 98) % 22;
      if (Math.abs(u - v * 0.5) < 0.7 || Math.abs(12 - u - v * 0.5) < 0.7) return surf(x, y, 0.95);
      if (v === 0) return surf(x, y, 1.1);
    });
  }
  S(p, 210, 82, 442, 103, (x, y) => {
    const ly = y - 82;
    if (ly === 0) return surf(x, y, 1.8);
    if (ly < 16) { if ((x - 210) % 30 === 0) return surf(x, y, 0.5); return surf(x, y, ly < 3 ? 1.2 : 0.9); }
    if (ly === 16) return surf(x, y, 0.4);
    return ly === 17 ? surf(x, y, 1.5) : surf(x, y, 0.6);
  });
  S(p, 238, 84, 412, 97, (x, y) => (x === 238 || y === 84 || x === 412 || y === 97 ? STEEL[2] : hex("#0e0604")));
  p.text("VELOCITY EQUALS VALUE", 325, 87, (gx, gy) => (gy < 2 ? AMB[4] : AMB[3]), { font: "big", align: "center" });
  p.glow(325, 90, 90, AMB[2], 0.22);
  // a cab hung off the left leg, clear of the trolley
  S(p, 196, 104, 214, 120, (x, y) => {
    if (x > 199 && x < 211 && y > 107 && y < 114) return y < 110 ? SOD[4] : SOD[3];
    return surf(x, y, x === 196 || y === 104 ? 1.5 : 0.8);
  });
}

function floods(p) {
  for (const [cx, top] of [[56, 40], [575, 31]]) {
    // the mast, the lamp bank, its bulbs; the cone is in the light on everything else
    S(p, cx - 2, top + 10, cx + 2, GROUND - 1, (x, y) => surf(x, y, x === cx - 2 ? 1.6 : x === cx + 2 ? 0.5 : 0.9));
    for (let y = top + 14; y < GROUND; y += 10) p.line(cx - 4, y, cx + 4, y - 6, STEEL[4]);
    S(p, cx - 19, top - 2, cx + 18, top + 10, (x, y) => {
      const ly = y - top + 2, lx = x - cx + 19;
      if (ly < 2) return surf(x, y, 1.2);
      if (ly > 2 && ly < 11 && lx > 1 && lx < 36) return (lx % 9 > 1 && lx % 9 < 8) ? (ly < 6 ? SOD[5] : SOD[4]) : STEEL[2];
      return surf(x, y, 0.6);
    });
    p.glow(cx, top + 6, 60, SOD[3], 0.5);
    p.glow(cx, top + 6, 22, SOD[4], 0.5);
    // the cone made visible in the smog: dithered shafts
    S(p, cx - 200, top + 10, cx + 200, GROUND - 1, (x, y) => {
      const k = cone(x, y, cx, top + 8) * clamp(1 - (y - top) / 260, 0, 1);
      if (k > 0.08 && bay(x, y) + 0.5 < k * 0.35 && ((x + y) & 1)) return SOD[2];
    });
  }
}

function signalAndTracks(p) {
  S(p, 496, 214, 498, GROUND - 1, (x, y) => surf(x, y, x === 496 ? 1.5 : 0.6));
  S(p, 492, 205, 502, 216, (x, y) => (y === 205 ? surf(x, y, 1.5) : x === 492 || x === 502 || y === 216 ? surf(x, y, 0.7) : hex("#080606")));
  p.glow(497, 211, 20, GRN[2], 0.25);
  // the tracks: ballast, sleepers, two rails catching the sodium light
  S(p, 0, 294, 639, 359, (x, y) => {
    const ly = y - 294;
    if (ly === 4 || ly === 11) return dstep(SOD, 0.35 + sod(x, y) * 0.5, x, y);
    if (ly === 5 || ly === 12) return surf(x, y, 0.7);
    if (ly > 2 && ly < 14 && x % 9 < 4) return surf(x, y, 0.75, BRICK);
    return surf(x, y, 0.45 + h(x >> 1, y) * 0.35);
  });
}

export function draw(p) {
  sky(p);
  city(p);
  stack(p);
  yard(p);
  containers(p);
  gantry(p);
  floods(p);
  signalAndTracks(p);
}
