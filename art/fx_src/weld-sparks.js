// A welder working on an umbilical arm high in the launch shaft: the arc stutters blue-white in bursts, sparks
// spray out, fall in arcs, bounce once on the arm and die orange; a thin smoke curls up off the joint.
// Origin: the arc, on top of the arm (the arm's surface is y = 2).
import { fit, cycle, fly, flyV, clamp, TAU, hex } from "../../core/index.js";

export const meta = {
  name: "Weld sparks",
  desc: "An arc welder on a steel beam: blue-white flashes in bursts, a fan of sparks falling in arcs and bouncing, smoke curling up.",
  tags: ["industrial", "sparks", "welding", "loop"],
  size: [124, 116],
  origin: [62, 44],
  duration: 3,
  loop: true,
  fps: 15,
  bg: "dark",
  options: { palette: ["#4a1a08", "#a8401a", "#ff8a3a", "#ffd090", "#fff4d8"], seed: 3 },
};

const ON = 1.9;   // seconds of welding in each loop; the rest is the welder checking the bead
const ARM = 2;    // the arm's top surface, where sparks bounce
const BLUE = ["#2a4a8a", "#6aa8ff", "#d4ecff", "#ffffff"].map(hex);

export function draw(p, t, o) {
  const C = fit(o.palette, 5), S = o.seed, D = meta.duration;
  const welding = t < ON;
  // the arc: stuttering, a white core, blue around it, light thrown on everything
  if (welding) {
    const st = Math.sin(t * 91) + Math.sin(t * 57);
    if (st > -0.6) {
      const k = 0.6 + 0.4 * clamp(st, 0, 1);
      p.glow(0, 0, 34, BLUE[1], 0.28 * k);
      p.glow(0, 0, 8, BLUE[2], 0.8 * k);
      p.px(0, 0, BLUE[3]); p.px(-1, 0, BLUE[2]); p.px(1, 0, BLUE[2]); p.px(0, -1, BLUE[2]);
      if (st > 0.9) for (let a = 0; a < 4; a++) { const ang = a * TAU / 4 + t * 3; p.line(0, 0, Math.cos(ang) * 4, Math.sin(ang) * 3, BLUE[2], 0.8); }
    }
  }
  // sparks: born while welding, flying out and down, bouncing once off the arm, cooling to orange
  cycle(t, D, 110, S, (g) => g.range(0.5, 1.3), (age, life, r) => {
    const born = (((t - age) % D) + D) % D;
    if (born > ON) return;
    const a = r.range(-2.9, -0.25), sp = r.range(30, 115), vx = Math.cos(a) * sp, vy = Math.sin(a) * sp;
    const [x, y] = fly(0, 0, vx, vy, age, 300, 0.9);
    if (y > 70) return;
    const k = age / life, [ux, uy] = flyV(vx, vy, age, 300, 0.9), m = Math.hypot(ux, uy) || 1;
    const c = k < 0.2 ? C[4] : k < 0.5 ? C[3] : k < 0.8 ? C[2] : C[1];
    const len = clamp(m / 40, 1, 4);
    p.line(x, y, x - (ux / m) * len, y - (uy / m) * len, c);
    if (k < 0.4) p.light(x, y, C[3], 0.45);
  });
  // a few drops of molten metal: heavier, slower, falling straight off the joint
  cycle(t, D, 6, S + 31, 0.9, (age, life, r) => {
    const born = (((t - age) % D) + D) % D;
    if (born > ON) return;
    const [x, y] = fly(r.range(-1, 1), 1, r.range(-6, 6), 0, age, 260);
    if (y < 70) { p.px(x, y, age < 0.3 ? C[4] : C[2]); p.light(x, y, C[2], 0.4); }
  });
  // smoke curling up off the joint
  cycle(t, D, 7, S + 9, 2.4, (age, life, r) => {
    const k = age / life, x = Math.sin(age * 2 + r.range(0, 6)) * 4 * k + r.range(-2, 2), y = -2 - age * 16;
    p.disc(x, y, 2 + k * 6, hex("#8a8088"), (d) => 0.28 * (1 - k) * (1 - d * d));
  });
  // the bead glowing as it cools after the burst
  if (!welding) { const k = 1 - (t - ON) / (D - ON); p.px(0, 1, C[2]); p.px(1, 1, C[1]); p.glow(0, 1, 5, C[2], 0.4 * k); }
}
