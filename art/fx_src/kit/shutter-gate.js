import { clamp, hex } from "../../core/index.js";
const R = (...a) => a.map(hex);
const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.45) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));
const STEEL = R("#0c0f16", "#161b25", "#212836", "#2e3747", "#3d4859", "#4f5c6e", "#667487", "#8a98a8", "#b8c4cc");
const RUST = R("#1c0e0a", "#33180f", "#4d2414", "#6a331b", "#8b4a26", "#a86434");
const HAZ = R("#14100a", "#2a2010", "#7a5a12", "#c8922a", "#f2c24a", "#ffe08a");
// A tile of a roll-up shutter: a guide channel on each side, corrugated slats between (each a lit lip, a face that
// darkens to the right, a groove in shade), a row of vent slots every third slat, a rust run. 18 px wide, 12 px
// tall and seamless in y. Origin: the top left.
export const meta = { name: "Shutter gate", desc: "A roll-up steel shutter in its guide channels: a seamless vertical tile for a gate.",
  tags: ["tile", "industrial", "still"], size: [18, 12], origin: [0, 0], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  p.place(0, 0);
  S(p, 0, 0, 17, 11, (x, y) => {
    // the guide channels: lit outer edge, a dark slot the slats run in
    if (x === 0 || x === 17) return STEEL[0];
    if (x === 1) return STEEL[6];
    if (x === 2) return STEEL[2];
    if (x === 16) return STEEL[3];
    if (x === 15) return STEEL[1];
    const ly = y % 4, slat = Math.floor(y / 4);
    if (ly === 3) return STEEL[1];                                     // the groove under a slat
    if (ly === 0) return x < 11 ? STEEL[7] : STEEL[6];                 // its lit lip
    if (slat === 1 && ly === 1 && ((x >= 5 && x <= 7) || (x >= 10 && x <= 12))) return STEEL[1];   // vent slots
    if (x === 12 && slat === 2 && ly >= 1) return RUST[3];            // a rust run
    if (x === 12 && slat === 0 && ly === 2) return RUST[2];
    return dstep(STEEL, 0.62 - ly * 0.07 - (x - 3) * 0.012, x, y);
  });
}
