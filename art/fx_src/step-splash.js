// A footstep on wet concrete in the rain, for a 42 px character: the sole slaps a thin film of water, a few beads
// kick back and out, a small ring runs out on the floor and fades. Quiet: it plays on every step.
import { Rng, fit, ease, GRAVITY } from "../../core/index.js";

export const meta = {
  name: "Step splash",
  desc: "A sneaker plants on wet concrete: a thin slap of water, a few beads kicked back and out in low arcs, a small flat ring that spreads and fades.",
  tags: ["water", "rain", "step", "footstep", "splash", "one-shot"],
  size: [40, 16],
  origin: [20, 12],
  duration: 0.5,
  loop: false,
  fps: 30,
  bg: "ground",
  options: { palette: ["#1a2034", "#2a3450", "#3e4c6c", "#5a6a8e", "#7486ac", "#a4b4d0", "#dce6f4"], seed: 4 },
};

export function create(o) {
  const C = fit(o.palette, 7), R = new Rng(o.seed);
  // beads: most kicked back (the foot rolls forward off the heel), one forward; low arcs, gone when they land
  const beads = [];
  for (let i = 0; i < 4; i++) {
    const s = i < 3 ? -1 : 1;
    beads.push({ x: s * R.range(1, 3), vx: s * R.range(20, 45), vy: -R.range(45, 75), d: R.range(0, 0.03), c: R.pick([C[5], C[6]]) });
  }
  let t = 0;
  // the ring, flat on the floor (squashed 4:1), whole px; far half drawn behind the shoe
  const ring = (p, far) => {
    const g = t / 0.4;
    if (g >= 1) return;
    const r = 3 + 7 * ease.outCubic(g), c = g < 0.35 ? C[5] : g < 0.7 ? C[4] : C[3];
    for (let x = -Math.ceil(r); x <= Math.ceil(r); x++) {
      const q = 1 - (x * x) / (r * r);
      if (q < 0) continue;
      const y = Math.round(Math.sqrt(q) * r * 0.25);
      if (g > 0.6 && (x + Math.floor(g * 10)) % 2) continue;
      p.px(x, far ? -y : y, c);
    }
  };
  return {
    update(dt) { t += dt; },
    drawBack(p) { ring(p, true); },
    draw(p) {
      ring(p, false);
      // the slap: a flat sheet either side of the sole for two frames
      if (t < 0.067) {
        const w = 3 + Math.round(t * 60);
        for (let x = -w; x <= w; x++) p.px(x, -1, Math.abs(x) < 2 ? C[6] : C[5]);
        p.glow(0, -1, 5, C[5], 0.15);
      }
      for (const b of beads) {
        const u = t - b.d;
        if (u < 0) continue;
        const y = -1 + b.vy * u + 0.5 * GRAVITY * 0.5 * u * u;
        if (y > 0) continue;
        p.px(Math.round(b.x + b.vx * u), Math.round(y), b.c);
      }
    },
  };
}
