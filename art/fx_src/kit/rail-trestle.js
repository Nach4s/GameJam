import { clamp, hex } from "../../core/index.js";
const R = (...a) => a.map(hex);
const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.45) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));
// warm yard steel under sodium light, dark to light
const STEEL = R("#0b0a0c", "#151317", "#1f1c21", "#2b272c", "#3a353a", "#4d464b", "#645b5e", "#857a78", "#a89a92");
const RUST = R("#1e100a", "#3a1d10", "#5c3220", "#7c4a2c");
// A bay of the rail trestle under the freight track: a riveted I-beam column, a header girder, two tiers of
// X-bracing with gusset plates, all sinking into the dark below. 38 px wide (one bay), seamless in x.
// Origin: the top left.
export const meta = { name: "Rail trestle", desc: "One bay of a riveted steel trestle under a rail track: a seamless horizontal tile.",
  tags: ["tile", "industrial", "still"], size: [38, 70], origin: [0, 0], duration: 1, loop: true, fps: 1, bg: "dark", options: { seed: 1 } };
const fade = (y) => clamp(1 - y / 78, 0.18, 1);
// a brace from (x0,y0) to (x1,y1), 2 px thick: lit along its upper edge, in shade below
function brace(px, x0, y0, x1, y1) {
  const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0));
  for (let i = 0; i <= n; i++) {
    const x = Math.round(x0 + (x1 - x0) * i / n), y = Math.round(y0 + (y1 - y0) * i / n);
    px(x, y, 0.62); px(x, y + 1, 0.4); px(x, y + 2, 0.22);
  }
}
export function draw(p) {
  p.place(0, 0);
  const g = new Map();                          // the picture as a value per px; painted in order, later wins
  const put = (x, y, v) => { if (x >= 0 && x < 38 && y >= 0 && y < 70) g.set(x + "," + y, v); };
  // two tiers of X-bracing between this column and the next
  for (const [t, b] of [[6, 36], [40, 69]]) { brace(put, 12, t, 37, b - 2); brace(put, 12, b - 2, 37, t); }
  // gusset plates where the braces cross and meet the columns
  for (const [cx, cy] of [[24, 20], [24, 54]]) for (let y = -2; y <= 2; y++) for (let x = -3; x <= 3; x++) put(cx + x, cy + y, y === -2 ? 0.66 : 0.48 - (x === 3 ? 0.1 : 0));
  // the mid tie between the tiers
  for (let x = 12; x < 38; x++) { put(x, 37, 0.6); put(x, 38, 0.42); put(x, 39, 0.24); }
  // the column: an I-beam, its left flange lit, the web in shade, the right flange dark; rivets down the flanges
  for (let y = 0; y < 70; y++) {
    for (let x = 0; x < 12; x++) {
      let v = x < 2 ? (x === 0 ? 0.72 : 0.6) : x > 9 ? 0.26 : 0.36 - (x === 2 ? 0.08 : 0);
      if ((x === 0 || x === 11) && y % 10 === 5) v = x === 0 ? 0.9 : 0.5;
      if (x >= 3 && x <= 8 && y % 34 === 33) v = 0.18;                    // a splice seam
      put(x, y, v);
    }
  }
  // the header girder along the top: a lit top edge, a bolt row
  for (let x = 0; x < 38; x++) { put(x, 0, 0.78); put(x, 1, 0.56); put(x, 2, 0.44); put(x, 3, x % 6 === 3 ? 0.82 : 0.4); put(x, 4, 0.2); }
  S(p, 0, 0, 37, 69, (x, y) => {
    const v = g.get(x + "," + y);
    if (v === undefined) return;
    // rust weeping down from the rivets and plate edges
    const rust = (x === 1 || x === 10) && (y % 10) > 5 && (y % 10) < 9 && ((x * 7 + Math.floor(y / 10) * 3) % 5 === 0);
    if (rust) return dstep(RUST, 0.55 * fade(y), x, y);
    return dstep(STEEL, v * fade(y), x, y);
  });
}
