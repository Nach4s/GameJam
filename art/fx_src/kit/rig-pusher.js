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
// The test rig's hydraulic pusher, set on the top of the ramp (drawn turned to the slope): a housing with a hazard
// band, bolts and an amber lamp, a cylinder, the piston rod and a push plate at its nose against the crate's back.
// 32 x 22. Origin: the nose's foot, on the ramp's surface.
export const meta = { name: "Rig pusher", desc: "A hydraulic pusher block with a hazard band, an amber lamp and a push plate.",
  tags: ["industrial", "prop", "still"], size: [32, 22], origin: [32, 22], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
export function draw(p) {
  p.place(0, 0);                    // the box below is in sheet px, from the top left
  S(p, 0, 0, 31, 21, (x, y) => {
    // the lamp on the housing
    if (x >= 6 && x <= 9 && y >= 0 && y <= 2) return y === 0 ? AMBER[3] : AMBER[2];
    if (x >= 5 && x <= 10 && y === 3) return STEEL[0];
    // the housing
    if (x <= 15 && y >= 4) {
      if (x === 0 || x === 15 || y === 4 || y === 21) return STEEL[0];
      if (y === 5) return STEEL[7];
      if (x === 1) return STEEL[6];
      if (x === 14) return STEEL[2];
      if ((x === 3 || x === 12) && (y === 7 || y === 18)) return STEEL[8];
      if (y >= 10 && y <= 14) return ((x + y) % 6) < 3 ? HAZ[3] : HAZ[0];
      if (y === 9 || y === 15) return STEEL[1];
      return dstep(STEEL, 0.46 - (y - 5) * 0.012, x, y);
    }
    // the cylinder
    if (x >= 16 && x <= 24 && y >= 8 && y <= 16) {
      if (y === 8 || y === 16) return STEEL[0];
      if (y === 9) return STEEL[7];
      if (x === 24) return STEEL[1];
      return y < 12 ? STEEL[5] : y < 15 ? STEEL[4] : STEEL[2];
    }
    // the piston rod, polished
    if (x >= 25 && x <= 29 && y >= 11 && y <= 13) return y === 11 ? STEEL[8] : y === 12 ? STEEL[6] : STEEL[1];
    // the push plate with rubber face
    if (x >= 30 && y >= 6) {
      if (x === 31) return RUBBER[y % 3 === 0 ? 2 : 1];
      return y === 6 ? STEEL[7] : STEEL[4];
    }
    return undefined;
  });
}
