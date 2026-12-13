// The drowned floodplain, THE CONSTANT level 1, at night in the rain: the whole 640x360 backdrop painted in code in
// the manner of the cargo rocket. Low cloud lit from below by the city's cyan, the Apogee's ring far up in the sky
// with its tether, ridges and pylons in the haze, a broken elevated highway on cracked pillars, a corporate
// billboard, a checkpoint boom half sunk, a pole with a transformer and a fence, all standing in black flood water
// that mirrors them. A still: the game adds the rain, the drone, the pulses, the scan bar.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Floodplain backdrop",
  desc: "A flooded plain at night in the rain: low lit cloud, a ring in the sky, pylons, a broken highway on pillars, a neon billboard, mirrored in black water.",
  tags: ["background", "cyberpunk", "rain", "night", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 1 },
};

const R = (...a) => a.map(hex);
const SKY = R("#080a14", "#0c1020", "#11162a", "#171e36", "#1e2842", "#28344e", "#34425c");
const HILL = R("#0c1018", "#121824", "#1a2230", "#222c3c");
const CON = R("#090b10", "#10131a", "#171b24", "#20252f", "#2a303b", "#363d48", "#444c58", "#565e6a", "#6a7380");
const RUST = R("#1e0e0a", "#341810", "#4e2416", "#6a321c");
const WATER = R("#03050a", "#060a12", "#0a101c", "#0f1828", "#152236", "#1c2e46");
const CY = R("#0a2a34", "#145060", "#22808e", "#3aa8c0", "#8ae8f8", "#e8ffff");
const REDL = R("#3a0a0e", "#7a1820", "#c8323a", "#ff5a5a", "#ffb0a8");
const HAZ = R("#16120a", "#8a6a18", "#c89a2a");
const METAL = R("#06070a", "#0e1014", "#161a20", "#20252c", "#2c3240", "#3a4252", "#4c5668");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const WL = 210;            // the far shore: the flood starts here
const BASE = 292;          // where the near things stand in the water
const DECK0 = 194, DECK1 = 208;
const PILLARS = [32, 122, 210, 425, 515];
// light: the billboard's cyan, the boom's red lamp, a cold ambient
const cyanAt = (x, y) => 0.9 * clamp(1 - Math.hypot(x - 478, (y - 128) * 1.2) / 260, 0, 1) ** 1.4;
const redAt = (x, y) => 0.8 * clamp(1 - Math.hypot(x - 80, y - 250) / 110, 0, 1) ** 1.6;
const lit = (x, y) => 0.32 + cyanAt(x, y) * 0.8 + redAt(x, y) * 0.4;
const surf = (x, y, mat, ramp = CON) => dstep(ramp, lit(x, y) * mat, x, y);

// paint the scene above the water; mirror(y) gives the reflection
function sky(p) {
  S(p, 0, 0, 639, WL - 1, (x, y) => {
    // cloud in strata, lit from below by the city glow at the horizon
    const strata = noise2(x * 0.006, y * 0.06, 2) * 0.6 + noise2(x * 0.02, y * 0.12, 3) * 0.4;
    const under = clamp((y - 20) / 160, 0, 1);
    let v = 0.25 + strata * 0.35 + under * 0.25 + cyanAt(x, y) * 0.3;
    if (((y + Math.floor(strata * 8)) % 11) === 0 && strata > 0.45) v += 0.12;   // the lit underside of a cloud bank
    return dstep(SKY, v, x, y, 0.8);
  });
  // the Apogee's ring far up, and its tether falling to the horizon
  for (let k = 0; k < 900; k++) {
    const a = k / 900 * Math.PI * 2, x = Math.round(495 + Math.cos(a) * 120), y = Math.round(45 + Math.sin(a) * 10);
    const front = Math.sin(a) > 0;
    p.px(x, y, front ? CY[4] : CY[2]); if (front) p.px(x, y + 1, CY[2]);
    if (front && k % 30 === 0) p.px(x, y - 1, CY[5]);
  }
  p.glow(495, 45, 120, CY[3], 0.12);
  for (let y = 55; y < 200; y++) { p.px(567, y, CY[y < 120 ? 3 : 2]); p.px(566, y, CY[1]); }
}

function hills(p) {
  const ridge = (x, base, amp, f, s) => base - amp * (noise2(x * f, 0.5, s) * 0.7 + noise2(x * f * 3, 1.5, s + 1) * 0.3);
  S(p, 0, 120, 639, WL - 1, (x, y) => {
    const r1 = ridge(x, 200, 50, 0.008, 5), r2 = ridge(x, 206, 26, 0.015, 7);
    if (y >= r2) return dstep(HILL, 0.6 + cyanAt(x, y) * 0.35 - (y - r2) * 0.003, x, y);
    if (y >= r1) return dstep(HILL, 0.38 + (y - r1) * 0.004 + cyanAt(x, y) * 0.2, x, y);
  });
  // pylons: lattice towers in the haze, wires sagging between them
  for (const [px, top] of [[110, 158], [330, 150]]) {
    for (let y = top; y < 206; y++) {
      const w = 2 + (y - top) * 0.14;
      p.px(Math.round(px - w), y, HILL[3]); p.px(Math.round(px + w), y, HILL[3]);
      if ((y - top) % 6 === 0) p.line(px - w, y, px + w, y, HILL[3]);
      if ((y - top) % 12 < 6) p.px(Math.round(px - w + (y - top) % 6 * w / 3), y, HILL[2]);
    }
    p.line(px - 9, top + 6, px + 9, top + 6, HILL[3]); p.line(px - 6, top + 14, px + 6, top + 14, HILL[3]);
  }
  for (const [x0, x1, y0] of [[-20, 101, 168], [119, 321, 164], [339, 660, 160]]) for (let k = 0; k < 3; k++)
    for (let x = x0; x <= x1; x++) { const u = (x - x0) / (x1 - x0), y = Math.round(y0 + k * 3 + Math.sin(Math.PI * u) * 10); p.px(x, y, HILL[2]); }
  // the far city: a strip of lit windows on the horizon
  for (let i = 0; i < 70; i++) { const x = (h(i, 4) * 640) | 0, y = 203 + ((h(i, 5) * 8) | 0); p.px(x, y, h(i, 6) > 0.7 ? hex("#ffd890") : CY[3]); }
}

function viaduct(p) {
  // pillars: concrete columns with a lit edge, cracks, stains, rust bleeding from the bearings
  for (const px of PILLARS) S(p, px, DECK1, px + 18, BASE, (x, y) => {
    const lx = x - px;
    let m = lx === 0 ? 1.45 : lx === 1 ? 1.15 : lx === 18 ? 0.45 : lx > 13 ? 0.7 : 0.95;
    if (noise2(x * 0.4, y * 0.05, px) > 0.72) m *= 0.7;                    // water stains
    if (Math.abs(lx - 6 - Math.sin(y * 0.3 + px) * 2) < 0.6 && y > DECK1 + 24 && y < DECK1 + 60 && h(px) > 0.3) m = 0.62;   // a crack
    if (y < DECK1 + 10 && (lx === 4 || lx === 14)) return surf(x, y, 0.9, RUST);
    return surf(x, y, m);
  });
  // the deck: a slab with a lit edge, a guard rail, broken off over the gap with rebar hanging
  for (const [x0, x1] of [[0, 275], [365, 639]]) {
    S(p, x0, DECK0, x1, DECK1, (x, y) => {
      const ly = y - DECK0, brk = x0 === 0 ? x1 - x : x - x0;
      if (brk < 10 && ly > 2 + h(x, 1) * 8 + brk * 0.6) return;            // the jagged break
      if (ly === 0) return surf(x, y, 1.6);
      if (ly < 4) return surf(x, y, (x % 9 === 0) ? 0.6 : 1.15);               // the rail
      if (ly === 4) return surf(x, y, 0.4);
      if (ly === DECK1 - DECK0) return surf(x, y, 0.35);
      return surf(x, y, 0.9 + (noise2(x * 0.1, y * 0.3, 9) > 0.65 ? -0.25 : 0));
    });
    const bx = x0 === 0 ? x1 - 4 : x0 + 4, dir = x0 === 0 ? 1 : -1;
    for (let k = 0; k < 4; k++) { const sx = bx + dir * k * 2; p.line(sx, DECK1 - 2, sx + dir * (3 + k), DECK1 + 6 + k * 3, RUST[3]); }
  }
  // dead street lamps on the deck
  for (const lx of [70, 180, 400, 590]) { for (let y = DECK0 - 20; y < DECK0; y++) p.px(lx, y, surf(lx, y, 1.1, METAL)); p.line(lx, DECK0 - 20, lx + 6, DECK0 - 20, METAL[4]); p.rect(lx + 5, DECK0 - 19, 3, 2, METAL[2]); }
}

function billboard(p) {
  // the posts and their bracing down to the deck
  for (const bx of [445, 512]) S(p, bx, 152, bx + 3, DECK0 - 1, (x, y) => surf(x, y, x === bx ? 1.5 : 0.7, METAL));
  for (let k = 0; k < 42; k++) { p.px(448 + Math.round(k * 64 / 42), 154 + k, METAL[3]); p.px(511 - Math.round(k * 64 / 42), 154 + k, METAL[2]); }
  // the frame and the face
  S(p, 405, 103, 552, 152, (x, y) => {
    const lx = x - 405, ly = y - 103;
    if (lx < 3 || ly < 3 || lx > 144 || ly > 46) return dstep(METAL, (lx === 0 || ly === 0 ? 0.9 : lx > 145 || ly > 47 ? 0.25 : 0.55) + cyanAt(x, y) * 0.2, x, y);
    return dstep(CY, 0.02 + (ly % 2 === 0 ? 0.04 : 0) + (1 - ly / 46) * 0.05, x, y, 0.8);
  });
  // the arrow icon in a ring, and the slogan in two lines
  for (let a = 0; a < 60; a++) { const t = a / 60 * Math.PI * 2; p.px(Math.round(428 + Math.cos(t) * 11), Math.round(127 + Math.sin(t) * 11), CY[3]); }
  p.line(421, 134, 434, 120, CY[5]); p.line(422, 134, 435, 120, CY[4]); p.line(429, 120, 435, 120, CY[5]); p.line(435, 120, 435, 126, CY[5]);
  const txt = (gx, gy) => (gy < 2 ? CY[5] : CY[4]);
  p.text("FOLLOW THE", 446, 113, txt, { font: "big" });
  p.text("VECTOR", 446, 127, txt, { font: "big" });
  p.line(446, 140, 540, 140, CY[3]); p.line(500, 131, 540, 131, CY[2]);
  p.glow(478, 128, 90, CY[3], 0.3); p.glow(478, 128, 40, CY[4], 0.2);
}

function boom(p) {
  // the checkpoint: a post with a red lamp, the striped boom tilted down into the water
  S(p, 74, 248, 84, BASE, (x, y) => surf(x, y, x === 74 ? 1.5 : x > 81 ? 0.5 : 0.9, METAL));
  for (let k = 0; k <= 124; k++) {
    const x = 84 + k, y = Math.round(254 - k * 0.2);
    for (let j = 0; j < 3; j++) p.px(x, y + j, dstep(HAZ, (Math.floor(k / 8) % 2 ? 0.9 : 0.05) * (j === 0 ? 1 : j === 2 ? 0.6 : 0.85) + redAt(x, y) * 0.1, x, y));
  }
  p.rect(77, 245, 6, 4, REDL[2]); p.rect(78, 246, 3, 2, REDL[4]); p.glow(80, 247, 30, REDL[3], 0.55);
}

function pole(p) {
  S(p, 618, 100, 627, BASE, (x, y) => surf(x, y, x === 618 ? 1.5 : x > 624 ? 0.45 : 0.9, METAL));
  S(p, 578, 138, 618, 168, (x, y) => {
    const lx = x - 578, ly = y - 138;
    if (lx === 0 || ly === 0) return surf(x, y, 1.6, METAL);
    if (lx === 40 || ly === 30) return surf(x, y, 0.4, METAL);
    if (ly > 4 && ly < 26 && lx % 5 === 2) return surf(x, y, 0.55, METAL);
    return surf(x, y, 1.0, METAL);
  });
  p.rect(584, 150, 10, 6, HAZ[2]); p.text("HV", 585, 150, HAZ[0], { font: "mini" });
  for (const wy of [104, 112]) p.line(560, wy + 10, 618, wy, METAL[3]);
  // the fence: posts and a diamond mesh
  for (let x = 585; x < 621; x++) for (let y = 236; y < BASE; y++) {
    if (x === 585 || x === 603 || x === 620) { p.px(x, y, surf(x, y, 1.1, METAL)); continue; }
    if (((x + y) % 6 === 0) || ((x - y + 600) % 6 === 0)) p.px(x, y, surf(x, y, 0.7, METAL));
  }
}

const DECK_END = 359;
// the near reflections: each thing standing in the water mirrored under its base, broken by ripples
function nearReflections(p) {
  S(p, 0, BASE + 1, 639, 359, (x, y) => {
    const d = y - BASE, wob = Math.round(Math.sin(y * 1.3 + x * 0.07) * (1 + d * 0.06));
    const c = p.get(x + wob, BASE - d);
    if (!c || d % 3 === 2) return;
    const r = c & 255, g = (c >>> 8) & 255, b = (c >>> 16) & 255, l = (r * 0.3 + g * 0.5 + b * 0.2) / 255;
    if (l < 0.09) return;
    return g > r + 30 && b > r + 30 ? dstep(CY, l * 1.6, x, y, 0.9) : r > g + 40 ? dstep(REDL, l * 1.8, x, y, 0.9) : dstep(WATER, l * 2.6, x, y, 0.9);
  });
}

function water(p) {
  // black flood water: mirror the scene above, darkened and broken by ripples; then a few rain rings and debris
  const snap = p.get ? (x, y) => p.get(x, y) : null;
  S(p, 0, WL, 639, DECK_END, (x, y) => {
    const d = y - WL;
    const wob = Math.round(Math.sin(y * 0.9 + x * 0.05) * (1 + d * 0.03) + (noise2(x * 0.05, y * 0.4, 4) - 0.5) * 3);
    const my = WL - 1 - Math.floor(d * 0.9);
    if (my > 0 && snap && (d % 3 !== 2)) {
      const c = snap(x + wob, my);
      if (c) {
        const r = c & 255, g = (c >>> 8) & 255, b = (c >>> 16) & 255;
        const k = Math.max(0.35, 0.9 - d * 0.005), l = (r * 0.3 + g * 0.5 + b * 0.2) / 255 * k;
        if (l > 0.1) { const cy = (g > r + 30 && b > r + 30); return cy ? dstep(CY, l * 2.2, x, y, 0.9) : (r > g + 40 ? dstep(REDL, l * 2.5, x, y, 0.9) : dstep(WATER, l * 3.5, x, y, 0.9)); }
      }
    }
    // the billboard's glitter: a broken column of cyan streaks on the ripples under it
    const col = clamp(1 - Math.abs(x - 478) / (50 + d * 0.5), 0, 1);
    if (col > 0 && (y & 1) === 0 && h((x + (y % 6) * 3) >> 2, y, 17) < col * col * 0.45) return dstep(CY, 0.25 + col * 0.45 + (d < 20 ? 0.1 : 0), x, y, 0.9);
    return dstep(WATER, 0.35 + cyanAt(x, WL + 10) * 0.5 + (d % 5 === 0 ? 0.1 : 0), x, y, 0.8);
  });
  for (let i = 0; i < 30; i++) {
    const cx = (h(i, 7) * 640) | 0, cy = WL + 8 + ((h(i, 8) * 85) | 0), r = 2 + ((h(i, 9) * 5) | 0);
    for (let a = 0; a < 24; a++) { const t = a / 24 * Math.PI * 2; if (Math.sin(t) > -0.2) p.px(Math.round(cx + Math.cos(t) * r), Math.round(cy + Math.sin(t) * r * 0.3), WATER[5]); }
  }
  for (let i = 0; i < 6; i++) { const dx = (h(i, 11) * 600) | 0, dy = WL + 20 + ((h(i, 12) * 70) | 0); p.rect(dx, dy, 4 + ((h(i, 13) * 8) | 0), 2, RUST[1]); p.rect(dx, dy, 3, 1, RUST[2]); }
}

export function draw(p) {
  sky(p);
  hills(p);
  billboard(p);
  water(p);
  viaduct(p);
  boom(p);
  pole(p);
  nearReflections(p);
}
