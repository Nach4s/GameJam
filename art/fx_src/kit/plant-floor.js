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
// A tile of the sorting plant floor for the ground line: a steel kerb with a yellow safety line, poured concrete
// slabs with a joint every 32 px, a drain grate, oil stains. Seamless in x. Origin: the top left.
export const meta = { name: "Plant floor", desc: "Concrete slabs with a steel kerb and a yellow safety line: a seamless factory ground tile.",
  tags: ["tile", "industrial", "ground", "still"], size: [32, 52], origin: [0, 0], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  S(p, 0, 0, 31, 51, (x, y) => {
    if (y === 0) return STEEL[7];
    if (y === 1) return STEEL[5];
    if (y === 2) return STEEL[2];
    if (y === 3 || y === 4) return ((x % 16) < 10) ? HAZ[y === 3 ? 4 : 3] : CON[2];
    if (y === 5) return CON[1];
    if (x === 31) return CON[1];
    if (x === 0) return CON[4];
    if (y > 8 && y < 13 && x > 9 && x < 22) return ((x % 2) === 0) ? CON[0] : CON[3];        // a drain grate
    const stain = h(Math.floor(x / 4), Math.floor(y / 3)) > 0.9 ? -0.12 : 0;
    const crack = (Math.abs(x - 6 - Math.floor(y / 3)) < 0.6 && y > 20 && y < 34) ? -0.2 : 0;
    return dstep(CON, 0.62 - (y - 6) * 0.011 + stain + crack + (h(x, y) - 0.5) * 0.06, x, y, 0.5);
  });
}
