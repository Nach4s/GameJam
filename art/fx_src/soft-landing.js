// A drop onto wet concrete, felt but not heavy: water sheets out either side of the feet, two low rolls of spray
// and mist run along the floor and thin, a handful of beads hop off. No cracks, no flash, no shake.
import { Particles, P, Rng, fit, band, ease, mix, WHITE } from "../../core/index.js";

export const meta = {
  name: "Soft landing",
  desc: "A character drops onto wet concrete: water slaps out either side of the feet, two low rolls of spray and mist run along the floor and thin, beads hop off.",
  tags: ["landing", "water", "rain", "dust", "impact", "one-shot"],
  size: [96, 32],
  origin: [48, 24],
  duration: 0.95,
  loop: false,
  fps: 30,
  bg: "ground",
  options: { palette: ["#1a2034", "#2a3450", "#3e4c6c", "#5a6a8e", "#7486ac", "#a4b4d0", "#dce6f4"], seed: 9 },
};

export function create(o) {
  const C = fit(o.palette, 7), R = new Rng(o.seed), floor = () => 0;
  const back = new Particles({ rng: R, ground: floor }), front = new Particles({ rng: R, ground: floor });
  const MIST = mix(C[4], C[5], 0.4);
  // the two rolls of mist: low, fast out, drag to a stop, thin away
  for (let i = 0; i < 12; i++) {
    const s = i % 2 ? 1 : -1, v = R.range(40, 95);
    (R.chance(0.4) ? back : front).spawn(P.VAPOUR, s * R.range(3, 8), -R.range(0.5, 2.5), s * v, -R.range(3, 12), R.range(0.45, 0.75), R.chance(0.5) ? MIST : C[5], R.range(2, 3.2), R.range(0, 0.06));
  }
  // beads kicked off the sheet
  for (let i = 0; i < 9; i++) {
    const s = R.sign();
    front.spawn(P.GRIT, s * R.range(4, 10), -1, s * R.range(25, 80), -R.range(70, 140), R.range(0.35, 0.6), R.pick([C[5], C[6], C[5]]), 1, R.range(0, 0.04));
  }
  let t = 0;
  const ring = (p, far) => {
    const g = t / 0.55;
    if (g < 1) band(p, 0, 0, 5 + 16 * ease.outCubic(g), 0.2, 1.5, 0.85 * (1 - g), [C[2], C[3], C[4], C[5]], (a) => (Math.sin(a) < 0) === far);
  };
  return {
    update(dt) { t += dt; back.update(dt); front.update(dt); },
    drawBack(p) { ring(p, true); back.draw(p); },
    draw(p) {
      ring(p, false);
      front.draw(p);
      // the sheet: water slapped flat out of the sole, two frames, thinner as it goes
      if (t < 0.09) {
        const w = 6 + t * 110;
        for (let x = -w; x <= w; x++) {
          const q = Math.abs(x) / w;
          p.dot(x, -0.5, q < 0.25 ? C[6] : C[5], 0.95 - q * 0.7);
          if (q > 0.7) p.dot(x, -1.5, C[5], 0.6 * (1 - t / 0.09));
        }
        p.glowLine(-w, 0, w, 0, 5, C[5], 0.2);
      }
    },
  };
}
