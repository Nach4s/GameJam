// Smoke from the freight yard's stack: soft puffs rising from the mouth and leaning right in the wind, swelling and
// thinning as they go, warm on the side the floodlights and the city light them, cool in their own shadow.
// Origin: the stack's mouth.
import { cycle, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Stack smoke",
  desc: "Smoke from a factory chimney: puffs rising and bending right in the wind, swelling and thinning, lit warm from below and cool on top.",
  tags: ["industrial", "smoke", "loop", "ambient"],
  size: [260, 110],
  origin: [14, 102],
  duration: 4,
  loop: true,
  fps: 12,
  bg: "dark",
  options: { seed: 4 },
};

const WARM = hex("#8a5e46"), MID = hex("#5e4c4c"), COOL = hex("#3e3842");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

export function draw(p, t) {
  // the exhaust at the mouth itself: a dense warm knot, lit by the lamp below, breathing a little
  const br = 1 + Math.round(Math.sin(t / meta.duration * Math.PI * 2 * 2));
  for (const [ox, oy, r, al] of [[0, -2, 5, 0.75], [4, -6, 6 + br * 0.5, 0.6], [9, -9, 7, 0.45]])
    p.disc(ox, oy, r, (dx, dy) => (dy > 0.2 ? WARM : dy < -0.35 ? COOL : MID), (d) => clamp(al * (1 - d * d), 0, 1));
  cycle(t, meta.duration, 34, 4, 4, (age, life, r) => {
    const k = age / life, x = 2 + age * 40 + k * k * 40 + r.range(-3, 3), y = -2 - 44 * Math.sqrt(k) + k * 6 + r.range(-3, 3);
    const rad = 4 + k * 12 + r.range(0, 3);
    // a puff of three lobes; warm underneath where the floodlights reach it, cool on top, dithered between
    for (const [ox, oy, s] of [[0, 0, 1], [rad * 0.5, -rad * 0.3, 0.7], [-rad * 0.4, -rad * 0.2, 0.6]])
      p.disc(x + ox, y + oy, rad * s, (dx, dy) => {
        const v = dy + (B4[((Math.floor(y + dy * rad) & 3) << 2) | (Math.floor(x + dx * rad) & 3)] / 16 - 0.5) * 0.5;
        return v > 0.35 ? WARM : v > -0.25 ? MID : COOL;
      }, (d) => clamp((1 - k * 0.9) * 0.5 * (1 - d * d), 0, 1));
  });
}
