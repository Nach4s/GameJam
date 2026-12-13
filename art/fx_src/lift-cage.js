// The service lift on the launch tower: a steel cage riding its rails, lit inside by a caged bulb that hums
// (a faint flicker), a crate strapped in, a hazard-striped floor edge, a blinking travel light on top.
// Origin: the top middle, where the cable takes it.
import { clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Lift cage",
  desc: "A small industrial lift cage: steel bars, a caged bulb lighting the inside, a strapped crate, a hazard edge, a blinking light on top.",
  tags: ["prop", "industrial", "lift", "loop"],
  size: [28, 30],
  origin: [14, 3],
  duration: 1,
  loop: true,
  fps: 10,
  bg: "dark",
  options: { seed: 2 },
};

const ST = [hex("#141012"), hex("#2a2224"), hex("#463a38"), hex("#6a5a52"), hex("#8e7a6c")];
const WARM = [hex("#3a2414"), hex("#6a4220"), hex("#a8682c"), hex("#e0a050"), hex("#ffe0a0")];
const WOOD = [hex("#3a2410"), hex("#5e3c1c"), hex("#8a5e30"), hex("#b0824a")];

export function draw(p, t) {
  const ph = t / meta.duration, hum = ph > 0.42 && ph < 0.5 ? 0.75 : 1;
  // the inside, lit warm from the bulb at the top, falling off to the floor
  p.shade(-8, 1, 8, 20, (x, y) => WARM[clamp(Math.floor((1 - (y - 1) / 22) * 3.4 * hum + 0.4), 0, 3)]);
  // the crate: planks, a strap, a stencil
  p.shade(-6, 12, 3, 20, (x, y) => (y === 12 || x === -6 ? WOOD[3] : x === 3 || y === 20 ? WOOD[0] : (Math.floor(y) - 12) % 3 === 2 ? WOOD[1] : WOOD[2]));
  p.line(-6, 16, 3, 16, hex("#c8a050")); p.px(-2, 14, WOOD[0]); p.px(-1, 14, WOOD[0]);
  // the cage: frame, bars in front of the inside, roof with the sheave, floor with hazard edge
  p.rect(-9, 0, 19, 2, ST[3]); p.rect(-9, 0, 19, 1, ST[4]);
  for (let x = -9; x <= 9; x += 3) p.rect(x, 2, 1, 19, x === -9 ? ST[4] : x === 9 ? ST[1] : ST[2]);
  for (let x = -9; x <= 9; x++) { p.px(x, 21, ((x + 20) % 4) < 2 ? hex("#d4a82c") : hex("#1c160c")); p.px(x, 22, ST[1]); }
  p.rect(-2, -2, 5, 2, ST[2]); p.px(-1, -2, ST[4]);
  // the bulb in its cage, and the light it throws out through the bars
  p.px(0, 3, WARM[4]); p.px(1, 3, WARM[3]); p.glow(0, 4, 14, WARM[3], 0.35 * hum);
  // the travel light on the roof
  if (ph < 0.3) { p.px(7, -1, hex("#ffb040")); p.glow(7, -1, 6, hex("#ffb040"), 0.7); } else p.px(7, -1, hex("#5a3a10"));
}
