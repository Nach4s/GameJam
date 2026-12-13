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

// The cable anchor: a trolley riding the gantry beam on two wheels, a hanging block with a shackle below, a
// lamp window left blank for the game to light. Origin: the shackle pin (where the cable starts).
export const meta = { name: "Anchor trolley", desc: "A rail trolley on two wheels with a hanging block and shackle: the cable anchor.",
  tags: ["industrial", "still"], size: [24, 26], origin: [12, 13], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
// origin: the beam's centre line; the wheels ride its top (y -7), the cable leaves the shackle at (0, 9)
export function draw(p) {
  for (const wx of [-6, 6]) S(p, wx - 3, -13, wx + 3, -6, (x, y) => {
    const d = Math.hypot(x - wx, y + 9.5); if (d > 3.4) return;
    if (d < 1.2) return STEEL[8]; return d < 2.4 ? STEEL[4] : STEEL[1];
  });
  S(p, -10, -5, 9, 6, (x, y) => {
    if (x === -10 || x === 9 || y === 6) return STEEL[0];
    if (y === -5) return STEEL[8];
    if (x === -9) return STEEL[6];
    if (y > -4 && y < 2 && x > -4 && x < 3) return STEEL[0];      // the lamp window: lit by the game
    if ((x === -7 || x === 6) && y === -2) return STEEL[8];
    return dstep(STEEL, 0.5 - (y + 5) * 0.02 + (x > 5 ? -0.12 : 0), x, y);
  });
  S(p, -3, 6, 3, 12, (x, y) => { const d = Math.hypot(x, y - 9); if (d < 3.2 && d > 1.4) return d < 2.2 ? STEEL[7] : STEEL[2]; });
}
