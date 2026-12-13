// The Apogee's observation deck, THE CONSTANT level 7: the whole 640x360 backdrop painted in code in the manner of
// the cargo rocket. Outside the glass: space and a nebula, the planet as a lit globe (oceans, continents, clouds, the
// rim of its air), the ring's structure arching overhead. Inside: a gilded ceiling with the resort's name, two
// chandeliers, the holo-ad, lush plants in brass pots, a brass rail and a plum carpet. A still: the game moves
// the clouds, the beam, the shuttles, the drone. Coordinates are the game's art grid.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Station backdrop",
  desc: "A luxury space-station lounge: panoramic windows onto a planet and a ring, a gilded ceiling, chandeliers, a holo-ad, plants in brass pots, a plum carpet.",
  tags: ["background", "space", "scifi", "interior", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 7 },
};

const R = (...a) => a.map(hex);
const SPACE = R("#020208", "#050512", "#08081c", "#0d0c26");
const NEB = R("#100a22", "#1a0f32", "#281646", "#381e58", "#4a2868");
const OCEAN = R("#030820", "#06123a", "#0a1e56", "#102c70", "#183e8c", "#2454a8", "#3470c0", "#4c8cd4", "#6ca8e4");
const LAND = R("#0a100c", "#142014", "#1e3018", "#2a421e", "#3a5626", "#506a2e", "#6e7a3a", "#8e8a4c");
const CLOUD = R("#1a2030", "#34405a", "#5a6882", "#8a98b0", "#b8c4d6", "#e2eaf4", "#ffffff");
const ATM = R("#1a4a8a", "#3a7ac8", "#7ab8f0", "#c8ecff", "#ffffff");
const FRAME = R("#0c0a10", "#141118", "#1e1b24", "#2a2632", "#3a3442", "#4c4556", "#605868");
const GOLD = R("#2a1c08", "#4a3210", "#6e4a18", "#987024", "#c49a34", "#e8c254", "#fff0a0");
const PLUM = R("#1e0a16", "#2c1020", "#3c162c", "#4e1e3a", "#642a4a", "#7c3858", "#944868");
const LEAF = R("#06100c", "#0c1c14", "#14301c", "#1e4424", "#2a5a2c", "#3c7434", "#5a9040", "#7cac52");
const CY = R("#0a2028", "#124050", "#1c6c80", "#3aa8c0", "#8ae8f8", "#e8ffff");
const STRUCT = R("#08080c", "#101016", "#1a1a22", "#24242e", "#30303c", "#3e3e4c", "#50505e");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const GLASS0 = 24, SILL = 281, DECK = 308;
const MULL = [211, 429];
const PX = 64, PY = 389, PRX = 318, PRY = 225;                       // the planet's disc
const CH = [102, 538];                                               // chandeliers
// the room's light: warm from the chandeliers and the ceiling, a little cool from the planet at the lower left
const room = (x, y) => clamp(0.3 + Math.max(...CH.map((c) => 0.55 * clamp(1 - Math.hypot(x - c, (y - 48) * 1.2) / 230, 0, 1))) + 0.15 * clamp(1 - y / 60, 0, 1), 0, 1);
const surf = (x, y, mat, ramp) => dstep(ramp, room(x, y) * mat, x, y);

function outside(p) {
  S(p, 0, GLASS0, 639, SILL - 1, (x, y) => {
    const u = (x + 0.5 - PX) / PRX, v = (y + 0.5 - PY) / PRY, r2 = u * u + v * v;
    if (r2 < 1) return globe(x, y, u, v, r2);
    if (r2 < 1.04) return dstep(ATM, (1 - (r2 - 1) / 0.04) * (0.3 + 0.7 * clamp(-u * 0.3 - v * 0.9, 0, 1)), x, y, 0.9);   // the air's glow off the limb
    const band = clamp(1 - Math.abs((y - 120) + (x - 420) * 0.35) / 80, 0, 1);
    const n = noise2(x * 0.016, y * 0.03, 5) * 0.65 + noise2(x * 0.05, y * 0.07, 6) * 0.35;
    if (band * n > 0.27) return dstep(NEB, (band * n - 0.27) * 2.8, x, y, 0.9);
    return dstep(SPACE, 0.3 + y / 700, x, y, 0.6);
  });
  for (let i = 0; i < 220; i++) {
    const x = (h(i, 1) * 640) | 0, y = (GLASS0 + h(i, 2) * 250) | 0, u = (x - PX) / PRX, v = (y - PY) / PRY;
    if (u * u + v * v < 1.06) continue;
    const b = h(i, 3);
    p.px(x, y, b > 0.96 ? hex("#ffffff") : b > 0.8 ? hex("#c8c8e8") : b > 0.45 ? hex("#74749a") : hex("#404060"));
  }
}

// the globe, lit from the upper right; surface features wrap with the sphere
function globe(x, y, u, v, r2) {
  const nz = Math.sqrt(1 - r2), L = -0.3 * u - 0.5 * v + 0.81 * nz;
  const k = clamp(L, 0, 1), term = clamp(k * 1.15 - 0.05 + bay(x, y) * 0.25, 0, 1);
  const su = u / (nz + 0.35) * 2.2, sv = v / (nz + 0.35) * 2.2;
  if (r2 > 0.985) return dstep(ATM, 0.25 + k * 0.75, x, y);
  const cl = noise2(su * 1.4 + 2, sv * 3.2, 31) * 0.6 + noise2(su * 4.5, sv * 9, 32) * 0.4;
  if (cl > 0.59 || (cl > 0.55 && bay(x, y) + 0.5 < (cl - 0.55) * 25)) return dstep(CLOUD, (0.05 + term * 0.9) * (0.7 + (cl - 0.57) * 1.4), x, y, 0.35);
  const land = noise2(su * 1.6 + 9, sv * 2.0, 33) * 0.7 + noise2(su * 5, sv * 6, 34) * 0.3;
  const clS = noise2((su + 0.06) * 1.4 + 2, (sv + 0.1) * 3.2, 31) * 0.6 + noise2((su + 0.06) * 4.5, (sv + 0.1) * 9, 32) * 0.4;
  const shadow = clS > 0.62 ? 0.72 : 1;
  // low in the window, behind the potted plants on the sill, the sea only: a continent there reads as a ghost bush
  const sea = clamp((y - 205) / 30, 0, 1) * 0.4;
  if (land > 0.53 + sea) return dstep(LAND, (0.05 + term * 0.85) * shadow * (0.8 + (land - 0.53) * 1.4) * (noise2(su * 14, sv * 14, 35) > 0.66 ? 0.75 : 1), x, y, 0.35);
  const spec = clamp((L - 0.82) / 0.18, 0, 1);               // the sun's highlight on the sea
  return dstep(OCEAN, ((0.03 + term * 0.6 + (land > 0.49 + sea ? 0.1 * term : 0)) + spec * spec * 0.35) * shadow, x, y, 0.4);
}

function ringArc(p) {
  // the ring's structure arching overhead: a band of panels with a lit underside and window slits
  for (let x = 0; x < 640; x++) {
    const q = (x - 352) / 390; if (Math.abs(q) >= 1) continue;
    const yc = -18 + 70 * Math.sqrt(1 - q * q);
    for (let y = Math.max(GLASS0, Math.round(yc - 16)); y <= Math.round(yc + 3); y++) {
      const ly = y - (yc - 16);
      let v = ly > 17 ? 0.85 : ly > 15 ? 0.65 : ly < 2 ? 0.75 : 0.5 + (x % 24 === 0 ? -0.2 : x % 24 === 1 ? 0.15 : 0) + (ly === 9 ? -0.15 : 0);
      const win = ly > 4 && ly < 8 && x % 6 < 3;
      p.px(x, y, win ? (h(x, 1) > 0.3 ? hex("#ffe0a0") : hex("#6a5a3a")) : dstep(STRUCT, v, x, y));
    }
  }
  // the valley's mark on the planet where the beam rises
  p.glow(171, 190, 12, CY[3], 0.5); p.px(171, 190, CY[5]);
}

function glassAndFrame(p) {
  // the ceiling: coffered panels with gold trim
  S(p, 0, 0, 639, GLASS0 - 1, (x, y) => {
    if (y >= GLASS0 - 3) return y === GLASS0 - 3 ? surf(x, y, 1.6, GOLD) : surf(x, y, y === GLASS0 - 1 ? 0.5 : 0.9, FRAME);
    const lx = x % 40, ly = y % 10;
    if (lx === 0 || ly === 0) return surf(x, y, 1.0, GOLD);
    if (lx === 1 || ly === 1) return surf(x, y, 0.5, FRAME);
    return surf(x, y, 0.85 + (lx > 30 ? -0.1 : 0), FRAME);
  });
  // the name plaque
  S(p, 276, 2, 364, 19, (x, y) => (x === 276 || y === 2 ? surf(x, y, 1.6, GOLD) : x === 364 || y === 19 ? surf(x, y, 0.6, GOLD) : x === 277 || y === 3 ? surf(x, y, 1.0, GOLD) : hex("#140e0a")));
  p.text("THE APOGEE", 320, 7, (gx, gy) => (gy < 2 ? GOLD[6] : gy < 4 ? GOLD[5] : GOLD[4]), { font: "big", align: "center" });
  p.glow(320, 10, 50, GOLD[5], 0.18);
  for (const dx of [100, 200, 447, 541]) { p.rect(dx - 2, GLASS0 - 4, 5, 2, GOLD[5]); p.px(dx, GLASS0 - 2, GOLD[6]); p.glow(dx, GLASS0 - 2, 14, GOLD[5], 0.3); }
  // the window frame and the mullions (the game redraws the mullions over what passes outside)
  for (const mx of MULL) S(p, mx, GLASS0, mx + 5, SILL - 1, (x, y) => (x === mx ? FRAME[4] : FRAME[2]));
  for (const ex of [0, 634]) S(p, ex, GLASS0, ex + 5, SILL - 1, (x, y) => (x === ex ? FRAME[4] : FRAME[2]));
}

function chandeliers(p) {
  for (const cx of CH) {
    for (let y = GLASS0 - 2; y < 34; y++) p.px(cx, y, (y & 1) ? GOLD[5] : GOLD[2]);
    // a crown, a bowl of gold, tiers of crystal drops
    S(p, cx - 18, 34, cx + 18, 60, (x, y) => {
      const lx = x - cx, ly = y - 34;
      const bowl = ly >= 6 && ly < 14 && Math.abs(lx) < 18 - (ly - 6) * 1.2;
      if (ly < 6 && Math.abs(lx) < 4 + ly) return surf(x, y, (lx < 0 ? 1.4 : 0.8) + (ly === 0 ? 0.3 : 0), GOLD);
      if (bowl) { const n = lx / 18; return surf(x, y, 1.3 - n * 0.6 - (ly - 6) * 0.05 + (ly === 6 ? 0.3 : 0), GOLD); }
      if (ly >= 14 && (Math.abs(lx) % 4) === 1) {             // strings of drops
        const len = 6 + ((Math.abs(lx) * 7) % 7) - Math.abs(lx) * 0.25;
        if (ly - 14 < len) return (ly - 14) % 3 === 2 ? hex("#fff8e0") : hex("#c8b890");
      }
    });
    p.glow(cx, 44, 46, hex("#ffd890"), 0.45);
    p.glow(cx, 44, 14, hex("#fff4d0"), 0.6);
  }
}

function holo(p) {
  S(p, 456, 75, 607, 112, (x, y) => {
    const lx = x - 456, ly = y - 75;
    if (lx === 0 || ly === 0 || lx === 151 || ly === 37) return CY[3];
    if (lx === 1 || ly === 1) return CY[2];
    return dstep(CY, 0.12 + (ly % 3 === 0 ? 0.08 : 0) + (1 - ly / 37) * 0.08, x, y, 0.8);
  });
  p.text("WELCOME", 466, 81, (gx, gy) => (gy < 2 ? CY[5] : CY[4]), { font: "big", scale: 2 });
  p.text("TO THE TOP", 466, 99, (gx, gy) => (gy < 2 ? CY[5] : CY[4]), { font: "big" });
  for (const [x, y] of [[600, 100], [592, 104], [600, 104]]) p.px(x, y, CY[4]);
  p.glow(531, 93, 70, CY[3], 0.2);
  // the projector under it
  S(p, 524, 112, 538, 118, (x, y) => surf(x, y, y === 112 ? 1.5 : 0.8, FRAME));
}

function plants(p) {
  for (const [i, px] of [45, 173, 467, 595].entries()) {
    // the brass pot: a drum with bands, lit from the chandelier side
    const lightLeft = px > 320;
    S(p, px - 12, 262, px + 12, SILL - 1, (x, y) => {
      const n = (x + 0.5 - px) / 12, ly = y - 262, k = clamp((lightLeft ? -n : n) * 0.5 + Math.sqrt(Math.max(0, 1 - n * n)) * 0.7, 0, 1);
      if (Math.abs(n) > 1 - ly * 0.012) return;
      return surf(x, y, (0.5 + k * 0.9) * (ly === 0 || ly === 1 ? 1.3 : ly === 5 || ly === 13 ? 0.6 : 1), GOLD);
    });
    // a kentia palm: arching fronds from the soil, each a stalk with dense leaflets hanging from both sides;
    // the fronds behind are darker, those in front catch the chandelier on their upper leaflets
    const fronds = [];
    for (let k = 0; k < 9; k++) {
      const t = k / 8, back = k % 2 === 0;
      fronds.push({ a: Math.PI * (1.17 + t * 0.66) + (h(i, k, 11) - 0.5) * 0.12, L: 36 + h(i, k, 12) * 10 - Math.abs(t - 0.5) * 12,
        droop: 0.0035 + h(i, k, 13) * 0.003 + Math.abs(t - 0.5) * 0.008, back });
    }
    fronds.sort((m, n) => (n.back ? 1 : 0) - (m.back ? 1 : 0));          // back fronds first
    const lightX = lightLeft ? -1 : 1;
    for (const fr of fronds) {
      const bx = px + Math.cos(fr.a) * 2, by = 260;
      let ox = bx, oy = by;
      const dim = fr.back ? 0.72 : 1;
      for (let s = 0; s <= fr.L; s += 0.5) {
        const x = bx + Math.cos(fr.a) * s, y = by + Math.sin(fr.a) * s * 0.95 + fr.droop * s * s;
        const tx = x - ox, ty = y - oy, tl = Math.hypot(tx, ty) || 1;
        ox = x; oy = y;
        const X = Math.round(x), Y = Math.round(y);
        p.px(X, Y, dstep(LEAF, 0.4 * dim * room(X, Y) * 2.5, X, Y, 0.2));     // the stalk
        if (s < 8 || s % 2 !== 0) continue;               // a leaflet pair every 2 px: the feather shows
        const left = fr.L - s, len = Math.min(10, 3 + left * 0.4) * (0.85 + h(Math.round(s), fr.a * 10, 14) * 0.3);
        for (const side of [-1, 1]) {
          // a leaflet: out from the stalk at ~60°, hanging down toward its tip
          const ux = tx / tl, uy = ty / tl, nxp = -uy * side, nyp = ux * side;
          const dx = ux * 0.5 + nxp * 0.85, dy = uy * 0.5 + nyp * 0.85;
          const upper = dy < 0;
          for (let q = 1; q <= len; q++) {
            const lx = Math.round(x + dx * q), ly = Math.round(y + dy * q + q * q * 0.06);
            let v = (upper ? 0.6 : 0.42) + (dx * lightX > 0 ? 0.06 : -0.03) - q / len * 0.08;
            if (q === 1) v -= 0.06;
            p.px(lx, ly, dstep(LEAF, v * dim * room(lx, ly) * 2.5, lx, ly, 0.2));
          }
        }
      }
    }
    // the soil in the pot's mouth, the stalks rising from it
    S(p, px - 10, 260, px + 10, 261, (x, y) => dstep(LEAF, 0.06, x, y));
  }
}

function floor(p) {
  // the brass rail along the sill, then the plum carpet with a woven border
  S(p, 0, SILL, 639, 359, (x, y) => {
    const ly = y - SILL;
    if (ly < 4) return surf(x, y, ly === 0 ? 1.9 : ly === 1 ? 1.4 : ly === 3 ? 0.6 : 1.0, GOLD);
    if (ly < 6) return surf(x, y, 0.6, FRAME);
    const border = ly < 12 && ((x + ly * 2) % 8 < 3);
    if (border) return surf(x, y, 1.1, GOLD.slice(1, 5));
    const pat = ((x >> 3) + ((y - SILL) >> 3)) & 1;
    return surf(x, y, 0.95 + pat * 0.12 - (ly > 20 ? 0.1 : 0), PLUM);
  });
}

export function draw(p) {
  outside(p);
  ringArc(p);
  glassAndFrame(p);
  holo(p);
  chandeliers(p);
  plants(p);
  floor(p);
}
