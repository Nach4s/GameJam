// The climber station on the orbital tether, THE CONSTANT level 6: the whole 640x360 backdrop painted in code in the
// manner of the cargo rocket: space with a nebula and stars, a sun with a corona at the left, the planet below in
// perspective (oceans, continents, clouds, the sun's glint, the terminator, the atmosphere's rim), the solar wing,
// the Apogee's ring, the dish, the tether ribbon and its collar, the station's truss with the g-field emitters.
// A still: the game moves the climbers, the fields, the lights. Coordinates are the game's art grid.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Tether backdrop",
  desc: "An orbital tether station over a planet: nebula, a sun with a corona, oceans and clouds in perspective, a solar wing, a ring station, a dish, the ribbon.",
  tags: ["background", "space", "scifi", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 6 },
};

const R = (...a) => a.map(hex);
const SPACE = R("#020310", "#04061a", "#070a22", "#0b0f2c");
const NEB = R("#0e0a26", "#170f36", "#22164a", "#2e1e5e", "#3c2a70");
const OCEAN = R("#03061a", "#060e2a", "#0a1a40", "#102a58", "#183c72", "#22508c", "#3068a8", "#4a86c4");
const LAND = R("#06080a", "#0e140e", "#182414", "#22341a", "#304622", "#42582a", "#5a6a34", "#786e40");
const CLOUD = R("#141a2a", "#28324a", "#46526c", "#6e7c96", "#9eaac0", "#ccd6e4", "#eef4fa");
const ATM = R("#0e2a5a", "#1e4c90", "#3a7ac8", "#7ab8f0", "#c8ecff");
const STEEL = R("#06070b", "#0c0e14", "#13161e", "#1c202a", "#262c38", "#323a48", "#424a5a", "#56606e", "#6e7886", "#8a94a0");
const VIO = R("#1a0c3a", "#3a1c7a", "#6a3ad0", "#9a6af0", "#c8a8ff", "#f0e4ff");
const CELL = R("#040a20", "#081636", "#0e244e", "#163468", "#204a86", "#3466a8", "#5a8ccc");
const SUN = R("#ffffff", "#fff6e4", "#ffe6b8", "#ffcc88", "#f0a060", "#b86a3a");
const CY = R("#0c2630", "#1c5c6c", "#3aa8c0", "#8ae8f8");
const GOLD = R("#3a2a10", "#6a4a18", "#a8782a", "#d8a840", "#f4d35e");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const SX = 48, SY = 143, SR = 15;                      // the sun
const PCX = 320, PCY = 1750, PR = 1568;                 // the planet: its limb passes (0, 215) and (320, 182)
const hz = (x) => PCY - Math.sqrt(PR * PR - (x - PCX) * (x - PCX));
const DECK = 308;
// light on structures: the sun from the left, a cool bounce from the planet below
const lit = (x, y) => clamp(0.32 + 0.38 * clamp(1 - Math.hypot(x - SX, (y - SY) * 1.3) / 640, 0, 1) + 0.1 * clamp((y - 60) / 200, 0, 1), 0, 1);
const surf = (x, y, mat, ramp = STEEL) => dstep(ramp, lit(x, y) * mat, x, y);

function space(p) {
  S(p, 0, 0, 639, DECK - 1, (x, y) => {
    if (y > hz(x) + 1) return;
    // a nebula band running down to the right, broken up by two scales of noise
    const band = clamp(1 - Math.abs((y - 40) - (x - 200) * 0.28) / 70, 0, 1);
    const n = noise2(x * 0.018, y * 0.03, 3) * 0.65 + noise2(x * 0.06, y * 0.08, 4) * 0.35;
    const neb = band * n;
    if (neb > 0.28) return dstep(NEB, (neb - 0.28) * 2.6, x, y, 0.9);
    // the haze of the atmosphere above the limb, thicker on the day side
    const above = hz(x) - y, day = clamp((470 - x) / 280, 0, 1);
    if (above < 14 * (0.4 + day)) return dstep(ATM, (1 - above / (14 * (0.4 + day))) * (0.25 + 0.4 * day), x, y, 1);
    return dstep(SPACE, 0.35 + y / 900, x, y, 0.6);
  });
  for (let i = 0; i < 260; i++) {                       // stars: most single px, some brighter, a few with a cross
    const x = (h(i, 1) * 640) | 0, y = (h(i, 2) * 200) | 0;
    if (y > hz(x) - 4 || (Math.abs(x - 400) < 4)) continue;
    const b = h(i, 3);
    const c = b > 0.97 ? hex("#ffffff") : b > 0.85 ? hex("#c8d0f0") : b > 0.5 ? hex("#7a84a8") : hex("#454c6a");
    p.px(x, y, c);
    if (b > 0.97) { p.px(x - 1, y, hex("#7a84a8")); p.px(x + 1, y, hex("#7a84a8")); p.px(x, y - 1, hex("#7a84a8")); p.px(x, y + 1, hex("#7a84a8")); }
  }
}

function sun(p) {
  S(p, SX - 40, SY - 40, SX + 40, SY + 40, (x, y) => {
    const d = Math.hypot(x + 0.5 - SX, y + 0.5 - SY);
    if (d < SR - 3) return SUN[0];
    if (d < SR - 1) return SUN[1];
    if (d < SR) return SUN[2];
    if (d < 34) { const k = 1 - (d - SR) / (34 - SR); if (bay(x, y) + 0.5 < k * k * 1.1) return dstep(SUN, 2.5 / 6 + (1 - k) * 0.5, x, y); }
  });
  for (const [dx, dy, L] of [[1, 0, 26], [-1, 0, 26], [0, 1, 20], [0, -1, 20]]) for (let k = SR; k < SR + L; k++) p.px(SX + dx * k, SY + dy * k, k < SR + L * 0.5 ? SUN[2] : SUN[3]);
  p.glow(SX, SY, 70, hex("#ffe6b8"), 0.35);
}

function planet(p) {
  S(p, 0, 170, 639, DECK - 1, (x, y) => {
    const top = hz(x), d = y - top;
    if (d < 0) return;
    // perspective: features flatten toward the limb and widen toward us
    const pv = Math.pow(d + 2, 0.62) * 0.16, pu = (x - 320) * 0.006 * (0.35 + Math.pow(d + 2, 0.5) * 0.09);
    const day = clamp((395 - x) / 170 + d / 1400, 0, 1);
    const term = clamp(day + bay(x, y) * 0.3, 0, 1);     // the terminator, dithered; the right is night
    if (d < 2) return dstep(ATM, 0.3 + day * 0.7, x, y);
    if (d < 4) return dstep(ATM, 0.1 + day * 0.5, x, y);
    const shade = 0.6 + 0.4 * clamp(d / 110, 0, 1);    // the limb is dimmer: we see it through more air
    // clouds: long bands, stretched by the perspective; their thin edges let the surface through
    const cl = noise2(pu * 1.7 + 3, pv * 6.5, 21) * 0.62 + noise2(pu * 5, pv * 18, 22) * 0.38;
    if (cl > 0.62 || (cl > 0.57 && bay(x, y) + 0.5 < (cl - 0.57) * 20)) return dstep(CLOUD, (0.06 + term * 0.85) * (0.62 + (cl - 0.57) * 1.6) * shade, x, y, 0.35);
    const clS = noise2((pu - 0.05) * 1.7 + 3, (pv - 0.08) * 6.5, 21) * 0.62 + noise2((pu - 0.05) * 5, (pv - 0.08) * 18, 22) * 0.38;
    const shadow = clS > 0.62 ? 0.72 : 1;                // clouds cast their shadow down-right
    const land = noise2(pu * 1.9 + 7, pv * 2.6, 11) * 0.7 + noise2(pu * 7, pv * 9, 12) * 0.3;
    if (land > 0.57) {
      const e = land - 0.57, ridge = noise2(pu * 16, pv * 20, 13) > 0.64 ? 0.75 : 1;
      const ramp = e > 0.12 ? LAND : LAND.slice(0, 6);   // the high ground goes brown, the low stays green
      return dstep(ramp, (0.2 + term * 0.7) * shade * shadow * (term > 0.3 ? ridge : 1) * (0.8 + e * (0.4 + term * 1.2)), x, y, 0.35);
    }
    const shallow = land > 0.53 ? 0.14 : 0;              // the shelf round every coast
    const glint = clamp(1 - Math.hypot((x - 115) / 80, (d - 26) / 22), 0, 1);
    return dstep(OCEAN, ((0.05 + term * 0.6 + shallow * term) * shade + glint * glint * 0.55 * term) * shadow, x, y, 0.4);
  });
}

function solarWing(p) {
  // a wing of cells on a frame, leaning like the glint the game sweeps over it, hung on the far cable
  const sk = (y) => (y - 44) * 0.12;
  S(p, 18, 42, 150, 112, (x, y) => {
    const lx = x - 20 - sk(y), ly = y - 44;
    if (lx < -2 || lx > 122 || ly < -2 || ly > 68) return;
    if (lx < 0 || lx > 120 || ly < 0 || ly > 66) return surf(x, y, lx < 0 || ly < 0 ? 1.6 : 0.8);
    const cx = Math.floor(lx) % 8, cy = ly % 6;
    if (cx === 0 || cy === 0) return surf(x, y, (Math.floor(lx) % 40 === 0) ? 1.4 : 0.95);
    const refl = clamp(1 - Math.abs((lx - 0.6 * ly) - 40) / 30, 0, 1);   // the sky's reflection in the cells
    return dstep(CELL, 0.25 + (1 - ly / 66) * 0.2 + refl * 0.35 + (cx === 1 || cy === 1 ? 0.12 : 0), x, y);
  });
  // the strut to the cable and the cable itself
  for (let x = 141; x < 134 + 18; x++) p.px(x - 8, 78, surf(x, 78, 1.2));
  for (let y = 0; y < 235; y++) { const c = y > hz(133) - 10 ? 0.5 : 1; p.px(133, y, surf(133, y, 1.3 * c)); p.px(134, y, surf(134, y, 0.6 * c)); }
}

function ring(p) {
  const cx = 284, cy = 78, rx = 70, ry = 11;
  const tube = (half) => {
    for (let k = 0; k < 900; k++) {
      const a = k / 900 * Math.PI * 2, s = Math.sin(a);
      if (half > 0 ? s < 0 : s >= 0) continue;
      const x = Math.round(cx + Math.cos(a) * rx), y0 = Math.round(cy + s * ry);
      const lightK = clamp(0.55 - Math.cos(a) * 0.35, 0, 1) * (half > 0 ? 1.25 : 0.7);
      for (let j = -1; j <= 2; j++) {
        const m = j === -1 ? 1.5 : j === 2 ? 0.45 : 1;
        p.px(x, y0 + j, dstep(STEEL, lightK * m * 0.95, x, y0 + j));
      }
      if (half > 0 && (k % 18) === 0) p.px(x, y0, hex("#ffe0a0"));   // the habitat's windows
    }
  };
  tube(-1);
  for (let k = 0; k < 6; k++) {                          // spokes
    const a = k / 6 * Math.PI * 2 + 0.3;
    p.line(cx, cy, cx + Math.cos(a) * (rx - 2), cy + Math.sin(a) * (ry - 1), (u) => dstep(STEEL, 0.45 + (Math.sin(a) > 0 ? 0.2 : 0), cx, cy));
  }
  S(p, cx - 7, cy - 6, cx + 7, cy + 6, (x, y) => surf(x, y, x === cx - 7 || y === cy - 6 ? 1.7 : x === cx + 7 || y === cy + 6 ? 0.5 : 1.05));
  p.px(cx - 2, cy - 1, CY[3]); p.px(cx + 2, cy - 1, CY[3]); p.rect(cx - 4, cy + 2, 9, 1, GOLD[3]);
  tube(1);
  S(p, cx - rx - 10, cy + 2, cx - rx + 1, cy + 6, (x, y) => surf(x, y, y === cy + 2 ? 1.6 : 0.8));   // the docking arm, toward the shuttles
}

function dish(p) {
  const cx = 596, cy = 72, rx = 20, ry = 14;
  for (let y = 30; y < cy - 8; y++) { p.px(606, y, surf(606, y, 1.3)); p.px(607, y, surf(607, y, 0.6)); }   // mast
  S(p, cx - rx, cy - ry, cx + rx, cy + ry, (x, y) => {
    const u = (x + 0.5 - cx) / rx, v = (y + 0.5 - cy) / ry, r2 = u * u + v * v;
    if (r2 > 1) return;
    if (r2 > 0.86) return surf(x, y, 1.6 - (u + 1) * 0.4, STEEL);                      // the rim
    const bowl = clamp(0.4 - u * 0.5 + r2 * 0.4 - v * 0.2, 0, 1);                     // a bowl: lit inside on the far side
    let c = dstep(STEEL, (0.5 + bowl) * lit(x, y) * 1.6, x, y);
    if ((Math.round(Math.atan2(v, u) * 6 / Math.PI) % 1 === 0) && Math.abs(Math.atan2(v, u) * 6 / Math.PI - Math.round(Math.atan2(v, u) * 6 / Math.PI)) < 0.06) c = dstep(STEEL, 0.4 * lit(x, y), x, y);
    return c;
  });
  for (const [ax, ay] of [[cx - 13, cy - 7], [cx - 11, cy + 9], [cx + 7, cy - 10]]) p.line(ax, ay, 572, 60, STEEL[6]);
  S(p, 570, 57, 573, 61, (x, y) => surf(x, y, x === 570 ? 1.6 : 0.9));
}

function ribbon(p) {
  S(p, 398, 0, 402, DECK - 1, (x, y) => {
    if (y > hz(400) + 40) { if (bay(x, y) + 0.5 > 1 - (y - hz(400) - 40) / 60) return; }
    const lx = x - 398, mark = (y % 12) === 0;
    return surf(x, y, (lx === 0 ? 1.7 : lx === 4 ? 0.45 : 1.0) * (mark ? 0.7 : 1));
  });
  // the collar where the station grips the ribbon
  S(p, 374, 100, 426, 128, (x, y) => {
    const lx = x - 374, ly = y - 100;
    if (lx === 0 || ly === 0) return surf(x, y, 1.8);
    if (lx === 52 || ly === 28) return surf(x, y, 0.4);
    if (ly === 5 || ly === 23) return surf(x, y, 0.6);
    if (ly > 9 && ly < 19 && lx > 4 && lx < 48 && lx % 7 > 1 && lx % 7 < 5) return ly < 12 ? hex("#ffe8b0") : hex("#c89a5a");
    return surf(x, y, 1.0 + (ly < 4 ? 0.2 : 0));
  });
  for (const lx of [378, 422]) p.px(lx, 103, CY[3]);
  p.text("6", 400, 120, GOLD[3], { font: "mini", align: "center" });
}

function truss(p) {
  // the station's hull overhead: panels, a lit lower edge, a lattice under it, the name plate
  S(p, 0, 0, 639, 30, (x, y) => {
    if (y < 17) {
      const lx = x % 40, ly = y % 8;
      if (lx === 0 || ly === 0) return surf(x, y, 0.45);
      if (lx === 1 || ly === 1) return surf(x, y, 1.25);
      return surf(x, y, 0.85 + h(Math.floor(x / 40), Math.floor(y / 8)) * 0.2);
    }
    if (y < 19) return surf(x, y, y === 17 ? 1.9 : 1.2);
    if (y > 28) return surf(x, y, y === 29 ? 1.3 : 0.6);
    const u = x % 14, ly = y - 19;
    if (Math.abs(u - ly * 1.4) < 0.9 || Math.abs(14 - u - ly * 1.4) < 0.9) return surf(x, y, 1.0);
  });
  S(p, 232, 18, 348, 30, (x, y) => (x === 232 || y === 18 ? surf(x, y, 1.6) : x === 348 || y === 30 ? surf(x, y, 0.4) : hex("#06121a")));
  p.text("CLIMBER STATION 6 - G ZONES", 290, 22, CY[3], { font: "mini", align: "center" });
  p.glow(290, 24, 40, CY[2], 0.12);
  // the g-field emitters: housings with violet vents, the lens the column falls from
  for (const ex of [167, 512]) {
    S(p, ex - 16, 30, ex + 16, 44, (x, y) => {
      const lx = x - ex, ly = y - 30, w = 16 - ly * 0.3;
      if (Math.abs(lx) > w) return;
      if (ly > 11) return dstep(VIO, 0.75 + (ly - 11) * 0.08 - Math.abs(lx) / w * 0.3, x, y);
      if (ly > 3 && ly < 8 && Math.abs(lx) < w - 3 && (x & 1)) return dstep(VIO, 0.55, x, y);
      return surf(x, y, lx < -w + 1.5 || ly === 0 ? 1.6 : lx > w - 1.5 ? 0.5 : 1.0);
    });
    p.glow(ex, 43, 22, VIO[3], 0.4);
  }
}

function deck(p) {
  S(p, 0, DECK, 639, 359, (x, y) => {
    const lx = x % 32, ly = (y - DECK) % 16;
    if (lx === 0 || ly === 0) return surf(x, y, 0.5);
    return surf(x, y, 0.9 + (ly === 1 ? 0.4 : 0));
  });
}

export function draw(p) {
  space(p);
  planet(p);
  sun(p);
  solarWing(p);
  ring(p);
  dish(p);
  ribbon(p);
  truss(p);
  deck(p);
}
