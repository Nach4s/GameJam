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
// A tile of the climber station deck for the ground line: pale composite plates with a cyan light strip in the
// lip, a grille band, and the dark hull below. Seamless in x. Origin: the top left.
export const meta = { name: "Tether floor", desc: "Composite station deck plates with a cyan light strip and a grille: a seamless ground tile.",
  tags: ["tile", "scifi", "ground", "still"], size: [32, 52], origin: [0, 0], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  S(p, 0, 0, 31, 51, (x, y) => {
    if (y === 0) return ICE[8];
    if (y === 1) return ICE[6];
    if (y === 2) return (x % 8 < 6) ? CY[4] : ICE[3];
    if (y === 3) return ICE[2];
    if (y < 14) {
      const lx = x % 16;
      if (lx === 0) return ICE[1];
      if (lx === 1) return ICE[6];
      if ((lx === 3 || lx === 13) && (y === 6 || y === 11)) return ICE[8];
      return dstep(ICE, 0.66 - (y - 4) * 0.02, x, y);
    }
    if (y === 14) return ICE[0];
    if (y < 22) return (x % 3 === 0) ? ICE[0] : ICE[3];
    if (y === 22) return ICE[4];
    return dstep(ICE, 0.22 - (y - 23) * 0.006 + ((x % 32 === 16) ? 0.08 : 0), x, y, 0.5);
  });
}
