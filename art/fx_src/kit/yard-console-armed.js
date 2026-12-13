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

// A control console on a post: a steel cabinet with a tilted screen, a keypad and a status lamp. The screen
// shows a slow scan line. Origin: the foot of the post.
export const meta = { name: "Yard console, armed", desc: "A control console on a post with a tilted cyan screen, keypad and lamp; the screen scans.",
  tags: ["industrial", "ui", "loop"], size: [26, 38], origin: [13, 37], duration: 1.6, loop: true, fps: 10, bg: "dark", options: { seed: 1 } };
export function draw(p, t) {
  const SC = GR;
  // the post and its foot plate
  S(p, -3, -20, 2, 0, (x, y) => {
    if (y === 0) return STEEL[1];
    if (y === -1) return STEEL[5];
    if (x === -3 || x === 2) return STEEL[1];
    return x === -2 ? STEEL[6] : STEEL[3];
  });
  S(p, -8, -1, 7, 0, (x, y) => y === -1 ? STEEL[6] : STEEL[1]);
  // the cabinet
  S(p, -11, -36, 10, -20, (x, y) => {
    if (x === -11 || x === 10 || y === -20) return STEEL[0];
    if (y === -36) return STEEL[8];
    if (x === -10) return STEEL[6];
    if (y === -35) return STEEL[5];
    return dstep(STEEL, 0.48 - (y + 36) * 0.012 + (x > 7 ? -0.12 : 0), x, y);
  });
  // the screen, tilted: inset, glowing, a scan line rolling down
  const scan = Math.floor((t / 1.6) * 9);
  S(p, -8, -33, 7, -25, (x, y) => {
    const ly = y + 33;
    if (x === -8 || x === 7 || ly === 0 || ly === 8) return STEEL[0];
    let v = 0.42 + (ly < 3 ? 0.12 : 0) - x * 0.008;
    if (ly === scan) v += 0.25;
    if ((x + 9) % 4 === 0 && ly > 2 && ly < 7 && h(x, ly) > 0.4) v += 0.2;   // a few glyphs
    return dstep(SC, v, x, y, 0.3);
  });
  p.glow(0, -29, 14, SC[3], 0.22);
  // the keypad and lamp
  for (let k = 0; k < 4; k++) { p.px(-7 + k * 3, -22, STEEL[7]); p.px(-7 + k * 3, -21, STEEL[1]); }
  p.px(8, -22, SC[4]); p.glow(8, -22, 4, SC[3], 0.4);
}
