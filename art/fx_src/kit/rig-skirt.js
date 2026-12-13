import { clamp, hex } from "../../core/index.js";
const R = (...a) => a.map(hex);
const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.45) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));
const STEEL = R("#0c0f16", "#161b25", "#212836", "#2e3747", "#3d4859", "#4f5c6e", "#667487", "#8a98a8", "#b8c4cc");
const HAZ = R("#14100a", "#2a2010", "#7a5a12", "#c8922a", "#f2c24a", "#ffe08a");
const RUBBER = R("#08090b", "#121418", "#1c1f25");
const AMBER = R("#3a1c04", "#a8560c", "#ff9a2a", "#ffd890");
// A tile of the beam under a test-rig deck: a shadow under the deck, a lit top flange, a web with a hazard band
// between bolts, a lit bottom flange. 16 px, seamless in x. Origin: the top left (hung right under the deck).
export const meta = { name: "Rig skirt", desc: "A hazard-banded C-beam under a test-rig deck: a seamless tile.",
  tags: ["tile", "industrial", "still"], size: [16, 10], origin: [0, 0], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  S(p, 0, 0, 15, 9, (x, y) => {
    if (y === 0) return STEEL[0];
    if (y === 1) return STEEL[6];
    if (y === 2) return STEEL[3];
    if (y >= 3 && y <= 6) {
      if ((x === 2 || x === 13) && y === 4) return STEEL[8];
      if ((x === 3 || x === 14) && y === 5) return STEEL[0];
      if (x <= 4 || x >= 12) return STEEL[3];
      return ((x + y) % 6) < 3 ? HAZ[3] : HAZ[1];
    }
    if (y === 7) return STEEL[2];
    if (y === 8) return STEEL[5];
    return STEEL[0];
  });
}
