// A rotating warning beacon on a gantry tower: a red dome with a turning mirror inside; as the mirror faces us the
// dome flares white-hot and throws a flash; the lobe slides across the dome as it turns away. Origin: the base.
import { fit, clamp, TAU, hex } from "../../core/index.js";

export const meta = {
  name: "Warning beacon",
  desc: "A rotating red warning light: a domed lamp whose inner mirror turns, sliding a bright lobe across the glass and flaring as it faces you.",
  tags: ["industrial", "light", "alarm", "beacon", "loop"],
  size: [40, 32],
  origin: [20, 22],
  duration: 1.2,
  loop: true,
  fps: 20,
  bg: "dark",
  options: { palette: ["#2a080c", "#6a1018", "#b8202a", "#ff4a4a", "#ffb0a8", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 6), a = (t / meta.duration) * TAU;
  const face = Math.cos(a), lobe = Math.sin(a) * 4;     // face > 0: the mirror turns toward us
  // the base: a dark housing with a lit top edge
  p.rect(-6, -1, 12, 3, hex("#2a2224")); p.rect(-6, -1, 12, 1, hex("#5a4a48"));
  // the dome: glass in ramp steps, the lobe sliding over it
  p.shade(-5, -9, 4, -2, (x, y) => {
    const dx = (x + 0.5) / 5, dy = (y + 1.5) / 8;
    if (dx * dx + dy * dy > 1) return;
    const near = clamp(1 - Math.abs(x + 0.5 - lobe) / 3, 0, 1) * clamp(face + 0.6, 0, 1.6);
    return C[clamp(Math.floor(1 + near * 3 + (dy < -0.5 ? 1 : 0)), 1, 5)];
  });
  p.px(-3, -7, C[4]);                                     // the glass's own highlight
  // light: a soft red pool always, a big flare as it faces us
  p.glow(0, -5, 16, C[3], 0.18 + 0.25 * clamp(face, 0, 1));
  if (face > 0.82) { p.glow(lobe, -5, 10, C[4], 0.8 * (face - 0.82) / 0.18); p.px(Math.round(lobe), -5, C[5]); p.line(lobe - 8, -5, lobe + 8, -5, C[4], 0.6); }
}
