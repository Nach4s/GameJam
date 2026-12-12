// A small orbital shuttle of The Apogee resort, flying right: a white hull with a gold stripe, a lit cockpit and
// a row of cabin windows, its engine firing a short blue jet with a white-hot core and shock diamonds, nav lights
// blinking. Origin: the middle of the hull.
import { fit, clamp, TAU, hex, tileFbm } from "../../core/index.js";

export const meta = {
  name: "Shuttle",
  desc: "A small white orbital shuttle flying right: gold stripe, cabin windows, a lit cockpit, a blue engine jet with a white-hot core and shock diamonds, blinking nav lights.",
  tags: ["scifi", "space", "vehicle", "ship", "loop", "directional"],
  size: [56, 24],
  origin: [30, 12],
  duration: 0.5,
  loop: true,
  fps: 12,
  bg: "dark",
  options: { palette: ["#1c1e2a", "#3a3e50", "#5e6478", "#8a90a4", "#b8bccc", "#e2e4ee", "#ffffff"], seed: 4 },
};

const JET = ["#1a3a8a", "#3a7aff", "#8ac8ff", "#e8f6ff", "#ffffff"].map(hex);
const GOLD = ["#6a4a18", "#c8a050", "#f4d35e"].map(hex);

export function draw(p, t, o) {
  const M = fit(o.palette, 7), ph = t / meta.duration;
  // the engine jet: a flickering cone to the left, a white core, two diamonds
  const L = 12 + Math.sin(ph * TAU * 2) * 2;
  p.each(-14 - L, -3, -13, 3, (x, y, sx, sy) => {
    const u = (-13 - x) / L, hw = 2.6 * (1 - u * 0.7);
    if (Math.abs(y + 0.5) > hw || u > 1 || u < 0) return;
    const n = tileFbm(x * 0.3 + ph * 6, y * 0.4, 6, 0, o.seed, 2);
    const hot = clamp(1 - u * 1.2 + n * 0.3 - Math.abs(y + 0.5) / 4, 0, 1);
    p.blendPx(sx, sy, JET[clamp(Math.floor(hot * 5), 0, 4)], clamp(0.95 - u * 0.8, 0, 1));
  });
  for (const d of [-17, -21]) p.px(d, 0, JET[3]);
  p.glow(-15, 0, 9, JET[2], 0.5);
  // the hull: a lifting body, lit from above, darker belly
  p.shade(-13, -4, 15, 4, (x, y) => {
    const nose = x > 7 ? (x - 7) / 9 : 0, top = -4 + nose * 3.5, bot = 4 - nose * 2.5;
    if (y < top || y > bot) return;
    const v = (y - top) / Math.max(1, bot - top);
    return M[clamp(Math.floor(6 - v * 4.5), 1, 6)];
  });
  p.rect(-13, -3, 2, 6, M[1]);                               // engine bell
  for (let x = -10; x < 9; x++) p.px(x, 1, x % 6 === 0 ? GOLD[2] : GOLD[1]);   // the gold stripe
  for (let x = -8; x < 6; x += 3) p.px(x, -1, hex("#ffe8a0"));                 // cabin windows
  p.rect(9, -2, 4, 2, hex("#3ac8e0")); p.px(12, -2, hex("#e8ffff"));          // cockpit
  // nav lights
  p.px(-12, -4, ph < 0.3 ? hex("#ff5050") : hex("#5a1a1a"));
  p.px(3, 3, ph > 0.5 && ph < 0.8 ? hex("#6aff9a") : hex("#1a4a2a"));
  if (ph < 0.3) p.glow(-12, -4, 5, hex("#ff5050"), 0.5);
}
