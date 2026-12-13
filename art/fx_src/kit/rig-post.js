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
// A tile of a test-rig leg: a square steel tube, lit on its left face, a bolt every 16 px. 6 px wide, seamless in y.
// Origin: the top centre.
export const meta = { name: "Rig post", desc: "A square-tube leg of a test rig: a seamless vertical tile.",
  tags: ["tile", "industrial", "still"], size: [6, 16], origin: [3, 0], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  p.place(0, 0);                    // the box below is in sheet px, from the top left
  S(p, 0, 0, 5, 15, (x, y) => {
    if (x === 0 || x === 5) return STEEL[0];
    if (y === 8 && x === 2) return STEEL[8];
    if (y === 9 && x === 3) return STEEL[0];
    if (x === 1) return STEEL[6];
    if (x === 4) return STEEL[2];
    return dstep(STEEL, 0.48 - y * 0.004, x, y);
  });
}
