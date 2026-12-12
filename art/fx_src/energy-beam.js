// The valley's energy rising from the planet into The Apogee (level 7): a thin vertical beam, a white core,
// two cyan strands twisting round it, pulses climbing, a flaring source at the bottom shedding sparks, a soft glow
// the length of it. Origin: the source, at the bottom; the beam goes up.
import { fit, cycle, fly, clamp, TAU, hex } from "../../core/index.js";

export const meta = {
  name: "Energy beam",
  desc: "A vertical energy beam rising from a planet into a station: white core, twisting cyan strands, pulses climbing, a flaring source shedding sparks.",
  tags: ["scifi", "beam", "energy", "loop", "vertical"],
  size: [36, 168],
  origin: [18, 160],
  duration: 1.5,
  loop: true,
  fps: 12,
  bg: "dark",
  options: { palette: ["#0c2630", "#1c5c6c", "#3aa8c0", "#8ae8f8", "#e8ffff", "#ffffff"], seed: 8, length: 152 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 6), L = o.length, ph = t / meta.duration;
  p.glowLine(0, 0, 0, -L, 7, C[2], 0.16);
  // the core, thin and bright, a little brighter near the source
  for (let y = 0; y > -L; y--) p.blend(0, y, y > -40 ? C[5] : C[4], 0.85);
  // strands twisting round it: the near half over the core, the far half dimmer
  for (let s = 0; s < 2; s++) for (let y = 0; y > -L; y--) {
    const a = (y / 14 + ph * 2 + s * 0.5) * TAU, x = Math.sin(a) * 3;
    p.blend(x, y, Math.cos(a) > 0 ? C[3] : C[1], Math.cos(a) > 0 ? 0.8 : 0.4);
  }
  // pulses climbing, each a short bright bead with light
  for (let k = 0; k < 4; k++) {
    const u = (ph + k / 4) % 1, y = -u * L;
    p.rect(-1, y - 3, 3, 4, C[4]); p.px(0, y - 2, C[5]); p.glow(0, y - 1, 6, C[3], 0.45);
  }
  // the source: a flare that breathes, sparks shed off it and fall back
  const b = 0.75 + 0.25 * Math.sin(ph * TAU * 2);
  p.glow(0, 0, 10, C[3], 0.6 * b); p.px(0, 0, C[5]); p.px(-1, 0, C[4]); p.px(1, 0, C[4]);
  cycle(t, meta.duration, 10, o.seed, 0.7, (age, life, r) => {
    const [x, y] = fly(0, -2, r.range(-30, 30), r.range(-40, -15), age, 90, 1.5);
    if (y < 6) p.dot(x, y, age / life < 0.5 ? C[4] : C[2], 1 - age / life);
  });
}
