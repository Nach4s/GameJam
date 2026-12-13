import { clamp, hex } from "../../core/index.js";
const R = (...a) => a.map(hex);
const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.45) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));
const STEEL = R("#0c0f16", "#161b25", "#212836", "#2e3747", "#3d4859", "#4f5c6e", "#667487", "#8a98a8", "#b8c4cc");
const RUST = R("#1c0e0a", "#33180f", "#4d2414", "#6a331b", "#8b4a26", "#a86434");
const HAZ = R("#14100a", "#2a2010", "#7a5a12", "#c8922a", "#f2c24a", "#ffe08a");
const CY = R("#0a2a34", "#145060", "#22808e", "#3aa8c0", "#8ae8f8", "#e8ffff");
const GR = R("#0a2a18", "#145a30", "#2a9a52", "#5ad884", "#b0ffc8");

const CON = R("#101214", "#1a1d20", "#25292c", "#32373a", "#41474a", "#535a5c", "#6a7172", "#878d8c");
const WOOD = R("#1e120a", "#341f10", "#4e3018", "#6b4422", "#8a5a2e", "#a8743c");
const ICE = R("#0c1420", "#141f30", "#1e2c42", "#2a3c56", "#3a4f6c", "#4f6684", "#6c84a0", "#98aec4", "#c8d8e6");
// The player's shuttle, nose: blunt. A cream hull with a lit left flank and a cyan window, an orange fairing, two
// fins with amber tips and landing struts. Flame and side jets are drawn by the game. Origin: the hull's centre.
export const meta = { name: "Shuttle (blunt nose)", desc: "A small orange and cream shuttle with a blunt fairing, fins and a lit window.",
  tags: ["scifi", "vehicle", "still"], size: [20, 36], origin: [10, 18], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
const OR = R("#2a0e08", "#5a1e10", "#8a3018", "#c04a22", "#ed7438", "#ff9a52", "#ffc488");
const CR = R("#3a3226", "#6a5e4a", "#a8987a", "#d8c8a4", "#f2e4c2", "#fff8e6");
export function draw(p) {
  const tip = 5;
  // the fairing: rows -18..-9, widening from the tip
  S(p, -7, -18, 6, -9, (x, y) => {
    const i = y + 18, w = Math.min(6, tip + Math.floor(i / 2));
    if (x < -w || x >= w) return;
    if (x === -w || x === w - 1 || i === 0) return OR[0];
    return dstep(OR, 0.62 - (x + w) / (2 * w) * 0.45 + (i < 3 ? 0.1 : 0), x, y);
  });
  // a seam ring under the fairing
  S(p, -6, -9, 5, -8, (x, y) => (x === -6 || x === 5) ? OR[0] : (y === -9 ? STEEL[6] : STEEL[3]));
  // the fins and struts
  for (const s of [-1, 1]) {
    S(p, s < 0 ? -10 : 5, 6, s < 0 ? -6 : 9, 16, (x, y) => {
      const lx = s < 0 ? x + 10 : 9 - x, ly = y - 6;
      if (lx < 4 - Math.floor(ly / 2.5)) return;
      if (lx === 4 - Math.floor(ly / 2.5) || y === 16) return OR[0];
      if (y >= 14) return HAZ[4];
      return dstep(OR, s < 0 ? 0.62 : 0.35, x, y);
    });
  }
  // the hull
  S(p, -6, -7, 5, 14, (x, y) => {
    if (x === -6 || x === 5 || y === 14) return CR[0];
    if (y > -6 && y < 1 && x > -4 && x < 3) {             // the window
      if (y === -5 || x === -3 || x === 2 || y === 0) return STEEL[1];
      return (y < -2 && x < 1) ? CY[4] : CY[2];
    }
    if (y === 4 || y === 10) return CR[2];
    if (x === -1 && (y === 7 || y === 12)) return STEEL[2];
    return dstep(CR, 0.85 - (x + 5) * 0.06 - (y > 10 ? 0.12 : 0), x, y);
  });
  // the nozzle
  S(p, -3, 15, 2, 17, (x, y) => (x === -3 || x === 2) ? STEEL[1] : (y === 15 ? STEEL[6] : STEEL[3]));
}
