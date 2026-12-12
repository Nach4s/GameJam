// A gravity emitter's field on the climber station (level 6): a violet column falling from the emitter to the
// deck; its edges shimmer, flattened rings sink through it and fade, motes drift down, the emitter's mouth glows.
// Origin: the emitter's mouth, at the top of the column.
import { fit, cycle, tileFbm, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Gravity field",
  desc: "A tall translucent violet column of artificial gravity: shimmering edges, flattened rings sinking and fading, motes drifting down, a glowing emitter mouth.",
  tags: ["scifi", "space", "field", "loop", "beam"],
  size: [48, 272],
  origin: [24, 4],
  duration: 2,
  loop: true,
  fps: 12,
  bg: "dark",
  options: { palette: ["#1a0c3a", "#3a1c7a", "#6a3ad0", "#9a6af0", "#c8a8ff", "#f0e4ff"], seed: 6, height: 264, half: 13 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 6), H = o.height, W = o.half, ph = t / meta.duration, S = o.seed;
  // the column: faint body, brighter shimmering walls (noise scrolls one tile per loop: no seam)
  p.each(-W - 1, 0, W, H, (x, y, sx, sy) => {
    const e = Math.abs(x + 0.5) / W;
    if (e > 1) return;
    const n = tileFbm(x * 0.2, y * 0.04 - ph * 8, 0, 8, S, 2);
    const fade = clamp(1 - y / H, 0.25, 1);
    const wall = clamp((e - 0.72) / 0.28, 0, 1) * (0.55 + n * 0.8);
    const a = (0.16 + wall * 0.75) * fade;
    p.blendPx(sx, sy, wall > 0.5 ? C[4] : C[2], a);
  });
  // rings sinking through it: flattened ellipses, bright at the front edge
  for (let k = 0; k < 5; k++) {
    const u = (ph + k / 5) % 1, y = 6 + u * (H - 10), a = 0.95 * (1 - u * 0.8);
    for (let x = -W; x <= W; x++) {
      const v = x / W, dy = Math.sqrt(Math.max(0, 1 - v * v)) * 2.5;
      p.blend(x, y + dy, C[5], a); p.blend(x, y - dy, C[3], a * 0.45);
    }
    p.glowLine(-W, y, W, y, 5, C[3], 0.25 * (1 - u));
  }
  // motes drifting down, wandering a little
  cycle(t, meta.duration, 16, S, (g) => g.range(1.4, 2), (age, life, r) => {
    const k = age / life, x = r.range(-W + 2, W - 2) + Math.sin(age * 4 + r.range(0, 6)) * 1.5, y = 4 + k * (H - 8) * r.range(0.6, 1);
    p.dot(x, y, k < 0.5 ? C[5] : C[4], 1 - k * 0.7);
  });
  // the mouth
  p.glow(0, 0, 14, C[3], 0.5); p.rect(-W + 2, -1, 2 * W - 3, 2, C[5]);
}
