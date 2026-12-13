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

// A tile of a roll-up shutter for the exit gate: steel slats with a lit lip and a shadow below each, a rust
// streak or two. 18 px wide, 12 px tall and seamless in y. Origin: the top left.
export const meta = { name: "Shutter gate", desc: "Roll-up shutter slats in steel with rust streaks: a seamless tile for a gate.",
  tags: ["tile", "industrial", "still"], size: [18, 12], origin: [0, 0], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  S(p, 0, 0, 17, 11, (x, y) => {
    if (x === 0 || x === 17) return STEEL[0];
    if (x === 1) return STEEL[5];
    if (x === 16) return STEEL[1];
    const ly = y % 6;
    if (ly === 0) return STEEL[6];
    if (ly === 5) return STEEL[1];
    if (x === 9 && ly === 2) return RUST[4];
    if ((x === 9 || x === 10) && ly > 2) return RUST[3];
    return dstep(STEEL, 0.44 - ly * 0.04 + (x > 13 ? -0.1 : 0), x, y);
  });
}
