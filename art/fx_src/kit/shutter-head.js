import { clamp, hex } from "../../core/index.js";
const R = (...a) => a.map(hex);
const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.45) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));
const STEEL = R("#0c0f16", "#161b25", "#212836", "#2e3747", "#3d4859", "#4f5c6e", "#667487", "#8a98a8", "#b8c4cc");
const RUST = R("#1c0e0a", "#33180f", "#4d2414", "#6a331b", "#8b4a26", "#a86434");
const HAZ = R("#14100a", "#2a2010", "#7a5a12", "#c8922a", "#f2c24a", "#ffe08a");
// The roll housing over a shutter gate: a steel box round the drum, lit on its top, end caps bolted on, a hazard
// strip along its bottom lip and a socket in the middle for the status lamp (drawn by the game). 26 x 11 px.
// Origin: the bottom centre (the top of the shutter's opening).
export const meta = { name: "Shutter head", desc: "The housing of a roll-up shutter's drum, with end caps, a hazard lip and a lamp socket.",
  tags: ["prop", "industrial", "still"], size: [26, 11], origin: [13, 11], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  p.place(0, 0);
  S(p, 0, 0, 25, 10, (x, y) => {
    if (x === 0 || x === 25 || y === 0 && (x < 2 || x > 23)) return STEEL[0];
    if (y === 10) return STEEL[0];
    if (y === 8 || y === 9) return HAZ[(Math.floor((x + (y === 9 ? 1 : 0)) / 2) % 2) ? 1 : 4];   // the hazard lip
    const cap = x <= 3 || x >= 22;
    if (cap) {
      if (x === 3 || x === 22) return STEEL[1];
      if (y === 1) return STEEL[6];
      if ((y === 3 || y === 6) && (x === 2 || x === 23)) return STEEL[8];         // bolts
      return dstep(STEEL, 0.42 - y * 0.03, x, y);
    }
    if (y === 0) return STEEL[2];
    if (y === 1) return STEEL[8];
    if (x >= 11 && x <= 14 && y >= 3 && y <= 6) return (x === 11 || x === 14 || y === 3 || y === 6) ? STEEL[0] : STEEL[1];  // lamp socket
    // the drum's box: lit toward the top, in shade toward the lip
    return dstep(STEEL, 0.66 - y * 0.06, x, y);
  });
}
