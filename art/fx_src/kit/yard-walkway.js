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

// A tile of the scrapyard walkway for the ground line: riveted deck plates with a lit lip on top, a dark
// girder band, then packed scrap and dirt below. 32 px wide and seamless in x. Origin: the top left.
export const meta = { name: "Yard walkway", desc: "Riveted deck plates over a girder band and packed scrap: a seamless ground tile.",
  tags: ["tile", "industrial", "ground", "still"], size: [32, 52], origin: [0, 0], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  S(p, 0, 0, 31, 51, (x, y) => {
    if (y === 0) return STEEL[8];
    if (y === 1) return STEEL[6];
    if (y < 10) {                                   // deck plates: 16 px each, seams, bolts, worn tread
      const lx = x % 16;
      if (lx === 0) return STEEL[1];
      if (lx === 1) return STEEL[5];
      if ((lx === 3 || lx === 13) && y === 4) return STEEL[7];
      if ((lx === 3 || lx === 13) && y === 5) return STEEL[1];
      const tread = ((x + y * 2) % 5 === 0) ? -0.08 : 0;
      const rust = h(Math.floor(x / 3), y) > 0.86 ? 1 : 0;
      if (rust) return RUST[3];
      return dstep(STEEL, 0.5 - (y - 2) * 0.02 + tread, x, y);
    }
    if (y === 10) return STEEL[0];
    if (y < 20) {                                   // the girder band: a web with lightening holes every 16 px
      const lx = x % 16, cy = y - 15;
      if (y === 11) return STEEL[4];
      if (y === 19) return STEEL[1];
      if ((lx - 8) * (lx - 8) + cy * cy * 2.2 < 12) return STEEL[0];
      if ((lx - 8) * (lx - 8) + (cy + 1) * (cy + 1) * 2.2 < 12) return STEEL[3];
      return dstep(STEEL, 0.32 + (h(x, 3) > 0.9 ? 0.1 : 0), x, y);
    }
    // packed fill: courses of rounded stones and buried scrap, each lit on its top edge and shaded under, dark
    // mortar of earth between them, the courses darker with depth. Cells repeat every 32 px: seamless in x.
    if (y <= 21) return y === 20 ? STEEL[0] : RUST[0];
    const course = Math.floor((y - 22) / 5), cy = (y - 22) % 5, deep = (y - 22) / 30;
    const off = (course % 2) * 4 + (course % 3) * 1, cw = 8;
    const cx = ((x + off) % 32 + 32) % 32, cell = Math.floor(cx / cw), lx = cx % cw;
    const k = h(cell, course, 5), w = k > 0.7 ? 7 : 6;                  // some stones run the whole cell
    const inset = lx >= w || cy === 4 || ((lx === 0 || lx === w - 1) && (cy === 0 || cy === 3));
    if (inset) return deep > 0.5 ? RUST[0] : (cy === 4 && lx < w ? RUST[0] : RUST[1]);
    const lit = cy === 0 ? 0.16 : cy === 3 ? -0.12 : 0, side = lx === 0 ? 0.06 : lx === w - 1 ? -0.06 : 0;
    if (k > 0.86) return dstep(STEEL, 0.42 + lit + side - deep * 0.25, x, y);           // a buried plate
    if (k < 0.08) return dstep(RUST, 0.62 + lit, x, y);                                  // a rust shard
    return dstep(RUST, 0.36 + lit + side - deep * 0.3 + (k - 0.5) * 0.12, x, y, 0.3);    // earth and stone
  });
}
