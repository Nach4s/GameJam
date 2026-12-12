// The wrist terminal sends: a white blink at the screen, then three thin arcs of signal leave it forward, one after
// another, widening and thinning, and a few data dashes fly ahead and wink off. Small: it must not cover the face.
// Anchor (0, 0) is the terminal's screen; faces right.
import { Rng, fit, ease, sparkle, clamp, WHITE } from "../../core/index.js";

export const meta = {
  name: "Terminal pulse",
  desc: "A wrist terminal sends: a white blink, three thin cyan arcs of signal leave it forward one after another, and data dashes fly ahead and wink off.",
  tags: ["scifi", "hologram", "terminal", "signal", "ui", "pulse", "one-shot"],
  size: [56, 40],
  origin: [14, 20],
  duration: 0.6,
  loop: false,
  fps: 30,
  bg: "dark",
  options: { palette: ["#060a14", "#0e1a33", "#1e3a5c", "#2a6a8a", "#3aa8c0", "#8ae8f8", "#d4f8ff"], seed: 7 },
};

const ARCS = [0.0, 0.1, 0.2], LIFE = 0.32, SPAN = 0.8;

export function create(o) {
  const C = fit(o.palette, 7), R = new Rng(o.seed);
  const bits = [];
  for (let i = 0; i < 4; i++)
    bits.push({ y: R.range(-7, 7), v: R.range(55, 95), w: R.int(2, 3), d: R.range(0.03, 0.14), life: R.range(0.2, 0.34), ph: R.int(0, 2) });
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      // the blink: a cross glint for two frames, then a lit pixel
      if (t < 0.05) sparkle(p, 0, 0, t < 0.025 ? 4 : 3, C[5], C[6], 0.45);
      else if (t < 0.12) { p.px(0, 0, C[6]); p.glow(0, 0, 5, C[5], 0.25); }
      // the arcs: each a ")" that runs out to the right, 2 px thick at first, then 1, then breaks
      for (const t0 of ARCS) {
        const g = clamp((t - t0) / LIFE);
        if (g <= 0 || g >= 1) continue;
        const r = 3 + 13 * ease.outQuad(g), m = Math.ceil(r * SPAN * 2.4);
        for (let j = 0; j <= m; j++) {
          const an = -SPAN + (j / m) * 2 * SPAN;
          if (g > 0.55 && (j + Math.floor(g * 9)) % 3 === 0) continue;
          const x = Math.cos(an) * r, y = Math.sin(an) * r;
          p.px(Math.round(x), Math.round(y), g < 0.2 ? C[6] : g < 0.6 ? C[5] : C[4]);
        }
        p.glow(r * 0.7, 0, 6, C[4], 0.18 * (1 - g));
      }
      // data dashes: fly forward on a drag, blink, gone
      for (const b of bits) {
        const u = t - b.d;
        if (u < 0 || u > b.life) continue;
        if (u > b.life * 0.6 && (Math.floor(u * 30) + b.ph) % 2) continue;
        const x = 4 + b.v * 0.11 * (1 - Math.exp(-u * 10)) * 1.6;
        for (let k = 0; k < b.w; k++) p.px(Math.round(x) + k, Math.round(b.y), k === b.w - 1 ? C[6] : C[5]);
        p.light(x, b.y, C[4], 0.2);
      }
    },
  };
}
