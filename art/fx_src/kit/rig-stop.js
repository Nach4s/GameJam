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
// The end stop of a test-rig deck: a steel block with a hazard cap and two rubber buffers on its face toward the
// crate (left). 10 x 18. Origin: the foot of its buffer face, on the deck.
export const meta = { name: "Rig stop", desc: "A steel end stop with a hazard cap and two rubber buffers.",
  tags: ["industrial", "prop", "still"], size: [10, 18], origin: [0, 18], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  p.place(0, 0);                    // the box below is in sheet px, from the top left
  S(p, 0, 0, 9, 17, (x, y) => {
    if (x <= 2 && ((y >= 4 && y <= 7) || (y >= 11 && y <= 14))) return x === 0 ? RUBBER[2] : RUBBER[1];
    if (x < 3) return undefined;
    if (x === 3 || x === 9 || y === 17) return STEEL[0];
    if (y <= 2) return ((x + y) % 4) < 2 ? HAZ[4] : HAZ[0];
    if (y === 3) return STEEL[0];
    if (x === 4) return STEEL[6];
    if (x === 8) return STEEL[2];
    if (x === 6 && (y === 6 || y === 13)) return STEEL[8];
    return dstep(STEEL, 0.45 - y * 0.008, x, y);
  });
}
