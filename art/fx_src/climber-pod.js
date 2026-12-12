// A cargo climber riding the orbital tether in THE CONSTANT (level 6): a boxy car clamped to the cable by two
// wheel trucks, its hold glowing with stacked energy cells from the valley (the story: the power goes UP), a
// lit cab window, a running light, the wheels spinning on the ribbon. Lit by the sun from the left. Origin: its
// centre, on the cable.
import { fit, clamp, TAU, hex } from "../../core/index.js";

export const meta = {
  name: "Climber pod",
  desc: "A cargo climber on a space tether: a shaded box car gripping the ribbon with spinning wheel trucks, a hold of glowing cyan energy cells, a lit cab, a blinking running light.",
  tags: ["scifi", "space", "vehicle", "loop", "prop"],
  size: [40, 48],
  origin: [20, 24],
  duration: 1,
  loop: true,
  fps: 12,
  bg: "dark",
  options: { palette: ["#141824", "#222a3a", "#343e54", "#4c5870", "#687690", "#8c9ab4", "#b8c4d8", "#e4ecf6"], seed: 2 },
};

const CY = ["#0c2630", "#1c5c6c", "#3aa8c0", "#8ae8f8", "#e8ffff"].map(hex);

export function draw(p, t, o) {
  const M = fit(o.palette, 8), ph = t / meta.duration;
  // the ribbon through it
  p.rect(-1, -24, 3, 48, M[2]); p.rect(-1, -24, 1, 48, M[4]);
  // wheel trucks top and bottom, the wheels spinning (their spokes step round)
  for (const y of [-17, 13]) {
    p.rect(-6, y, 13, 4, M[1]); p.rect(-6, y, 13, 1, M[4]);
    for (const x of [-5, 3]) {
      p.rect(x, y + 1, 3, 3, M[0]);
      const s = Math.floor(ph * 8 + (x > 0 ? 2 : 0)) % 4;
      p.px(x + [0, 2, 2, 0][s], y + 1 + [0, 0, 2, 2][s], M[5]);
    }
  }
  // the car: a box shaded from the sun at the left, a darker underside, panel lines and a lit top edge
  p.shade(-10, -13, 10, 12, (x, y) => {
    const u = (x + 10) / 21, v = (y + 13) / 26;
    const l = clamp(0.95 - u * 0.65 - v * 0.15, 0, 1);
    return M[clamp(Math.floor(1 + l * 6), 1, 7)];
  });
  p.rect(-10, -13, 21, 1, M[7]); p.rect(-10, 12, 21, 1, M[0]);
  p.line(-10, -2, 10, -2, M[2]);
  // the cab window: warm light, a silhouette at the controls
  p.rect(-8, -10, 8, 5, hex("#3a2a14")); p.rect(-7, -9, 6, 3, hex("#ffd890"));
  p.rect(-5, -9, 2, 3, hex("#6a4a20"));
  p.light(-4, -8, hex("#ffd890"), 0.5);
  // the hold: a window onto racks of energy cells, pulsing in turn
  p.rect(-8, 0, 17, 10, CY[0]);
  for (let i = 0; i < 4; i++) for (let j = 0; j < 2; j++) {
    const on = 0.5 + 0.5 * Math.sin((ph + i * 0.2 + j * 0.1) * TAU);
    p.rect(-7 + i * 4, 1 + j * 4, 3, 3, on > 0.6 ? CY[3] : CY[2]);
    if (on > 0.85) p.px(-6 + i * 4, 2 + j * 4, CY[4]);
  }
  p.glow(0, 5, 12, CY[2], 0.22);
  // a running light on the corner and a marker on the far side
  if (ph < 0.15) { p.px(10, -13, hex("#ff5050")); p.glow(10, -13, 6, hex("#ff5050"), 0.6); } else p.px(10, -13, hex("#5a1a1a"));
  p.px(-10, -13, ph > 0.5 && ph < 0.6 ? hex("#ffffff") : M[5]);
}
