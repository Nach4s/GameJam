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

// A tile of a suspended deck plank: a lit steel lip, yellow and black hazard stripes, a dark underside. 12 px,
// seamless in x. Origin: the top left.
export const meta = { name: "Hazard deck", desc: "A steel deck plank with hazard stripes: a seamless tile for a hanging platform.",
  tags: ["tile", "industrial", "still"], size: [12, 16], origin: [0, 0], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  S(p, 0, 0, 11, 15, (x, y) => {
    if (y === 0) return STEEL[8];
    if (y === 1) return STEEL[6];
    if (y === 2) return STEEL[3];
    if (y < 11) {
      const stripe = ((x + y) % 12) < 6;
      const edge = y === 3 ? 0.15 : y === 10 ? -0.2 : 0;
      return stripe ? dstep(HAZ, 0.72 + edge, x, y) : dstep(HAZ, 0.12 + edge * 0.5, x, y);
    }
    if (y === 11) return STEEL[4];
    if (y < 14) return (x % 6 === 0) ? STEEL[1] : STEEL[2];
    if (y === 14) return STEEL[1];
    return STEEL[0];
  });
}
