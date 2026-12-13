// A launch-shaft worker walking an umbilical arm, seen from the side, facing right: hard hat with a head lamp,
// hi-vis vest with a reflective band, dark overalls, boots, a tool belt; arms swing against the legs, the body
// bobs one px on the passing pose. Lit by the floods from the upper left. Origin: between the feet, on the arm.
import { clamp, hex, TAU } from "../../core/index.js";

export const meta = {
  name: "Shaft worker",
  desc: "A worker in a hard hat and hi-vis vest walking right: swinging arms and legs, a one-px bob, a head lamp, reflective band.",
  tags: ["character", "industrial", "walk", "loop", "directional"],
  size: [24, 30],
  origin: [12, 28],
  duration: 0.8,
  loop: true,
  fps: 10,
  bg: "dark",
  options: { seed: 1 },
};

const SKIN = [hex("#5a3424"), hex("#8a5a3c"), hex("#b07a54")];
const SUIT = [hex("#16161e"), hex("#262836"), hex("#363a4c")];
const VEST = [hex("#7a3a0c"), hex("#d8661c"), hex("#ff9a3a")];
const HAT = [hex("#7a5a10"), hex("#d8a820"), hex("#ffe070")];
const BAND = hex("#e8f0f0"), BOOT = hex("#0c0a0c");

// a limb as a 2 px wide segment, lighter on its upper-left edge
function limb(p, x0, y0, x1, y1, ramp) {
  const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1);
  for (let i = 0; i <= n; i++) {
    const x = Math.round(x0 + (x1 - x0) * i / n), y = Math.round(y0 + (y1 - y0) * i / n);
    p.px(x, y, ramp[2]); p.px(x + 1, y, ramp[1]);
  }
}

export function draw(p, t) {
  const ph = (t / meta.duration) * TAU, s = Math.sin(ph), bob = Math.abs(Math.cos(ph)) > 0.7 ? 0 : -1;
  const hip = -11 + bob, sh = -19 + bob;
  // far leg and far arm, a shade darker
  limb(p, 0, hip, Math.round(-s * 3), -1, SUIT.map((c, i) => SUIT[Math.max(0, i - 1)]));
  p.rect(Math.round(-s * 3) - 1, -1, 3, 1, BOOT);
  limb(p, 0, sh + 1, Math.round(s * 3), sh + 7, SUIT.map((c, i) => SUIT[Math.max(0, i - 1)]));
  // torso: overalls with the vest over them, a reflective band, the belt
  p.shade(-2, sh, 2, hip, (x, y) => (x < -0.5 ? VEST[2] : x < 1.5 ? VEST[1] : VEST[0]));
  for (let x = -2; x <= 2; x++) p.px(x, sh + 4, BAND);
  p.rect(-2, hip - 1, 5, 1, hex("#2a1e14")); p.px(2, hip - 1, hex("#c8a050"));
  // near leg and near arm
  limb(p, 0, hip, Math.round(s * 3), -1, SUIT);
  p.rect(Math.round(s * 3) - 1, -1, 4, 1, BOOT);
  limb(p, 0, sh + 1, Math.round(-s * 3), sh + 7, VEST);
  p.px(Math.round(-s * 3), sh + 8, SKIN[1]);
  // head: face toward us in profile, the hard hat with a brim and a lamp
  p.rect(-1, sh - 4, 4, 4, SKIN[1]); p.px(-1, sh - 4, SKIN[2]); p.px(2, sh - 2, SKIN[0]);
  p.rect(-2, sh - 6, 5, 2, HAT[1]); p.rect(-2, sh - 6, 2, 1, HAT[2]); p.rect(-2, sh - 4, 6, 1, HAT[0]);
  p.px(3, sh - 5, hex("#fff6d0")); p.glow(4, sh - 5, 5, hex("#ffe8b0"), 0.6);
}
