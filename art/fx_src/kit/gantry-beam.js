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

// A tile of a riveted truss beam: two chords and X lacing between them, rust at the joints. 16 px, seamless in
// x. Origin: the left of its centre line.
export const meta = { name: "Gantry beam", desc: "A riveted steel truss: top and bottom chords with X lacing, rust at the joints.",
  tags: ["tile", "industrial", "still"], size: [16, 14], origin: [0, 7], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  S(p, 0, -7, 15, 6, (x, y) => {
    const ly = y + 7;
    if (ly === 0) return STEEL[0];
    if (ly === 1) return STEEL[7];
    if (ly === 2) return STEEL[5];
    if (ly === 3) return STEEL[2];
    if (ly === 10) return STEEL[4];
    if (ly === 11) return STEEL[3];
    if (ly === 12) return STEEL[1];
    if (ly === 13) return STEEL[0];
    const d1 = Math.abs((x % 16) - (ly - 4) * 2.3), d2 = Math.abs((x % 16) - (15 - (ly - 4) * 2.3));
    if (d1 < 1.2 || d2 < 1.2) return (x % 16 < 3 || x % 16 > 12) ? RUST[4] : STEEL[5];
    if (d1 < 2 || d2 < 2) return STEEL[1];
  });
  p.px(1, -5, STEEL[8]); p.px(9, -5, STEEL[8]); p.px(1, 4, STEEL[6]); p.px(9, 4, STEEL[6]);
}
