// The Apogee's cleaning drone, hovering under the observation deck's ceiling: a gold-trimmed pod between two
// blurred rotors, a cyan eye that blinks, a scanning fan of light sweeping the glass below. Origin: its body.
import { fit, clamp, TAU, hex } from "../../core/index.js";

export const meta = {
  name: "Cleaning drone",
  desc: "A small hovering service drone: a white pod with gold trim between two blurred rotors, a blinking cyan eye, a scanning fan of light below.",
  tags: ["scifi", "drone", "robot", "loop", "prop"],
  size: [40, 52],
  origin: [20, 8],
  duration: 1.2,
  loop: true,
  fps: 12,
  bg: "dark",
  options: { palette: ["#1e1a24", "#3a3442", "#6a6270", "#a09aa4", "#d4d0d8", "#f4f2f6"], seed: 3 },
};

const GOLD = ["#6a4a18", "#c8a050", "#f4d35e"].map(hex), CY = ["#1a6070", "#3ac8e0", "#e8ffff"].map(hex);

export function draw(p, t, o) {
  const M = fit(o.palette, 6), ph = t / meta.duration;
  // the scanning fan below, sweeping side to side
  const sw = Math.sin(ph * TAU) * 6;
  p.each(-16, 4, 16, 42, (x, y, sx, sy) => {
    const u = (y - 4) / 38, hw = 1 + u * 10, cx = sw * u;
    if (Math.abs(x - cx) > hw) return;
    p.blendPx(sx, sy, CY[1], 0.16 * (1 - u) * (1 - Math.abs(x - cx) / hw * 0.5));
  });
  p.line(sw - 10, 42, sw + 10, 42, CY[1], 0.4);
  // rotors: blurred discs either side, a hub, a flicker of a blade
  for (const s of [-1, 1]) {
    p.rect(s * 9 - 1, -3, 3, 2, M[1]);
    p.ellipse(s * 13, -4, 6, 1.2, M[3], 0.35);
    const bl = Math.floor(ph * 12) % 2;
    p.line(s * 13 - (bl ? 5 : 2), -4, s * 13 + (bl ? 5 : 2), -4, M[5], 0.7);
  }
  // the pod: lit on top, gold band, darker belly
  p.shade(-7, -3, 7, 5, (x, y) => {
    const dx = (x + 0.5) / 7.5, dy = (y - 1) / 4.5;
    if (dx * dx + dy * dy > 1) return;
    return M[clamp(Math.floor(5 - (dy + 1) * 2 - dx * 0.6), 1, 5)];
  });
  for (let x = -7; x <= 7; x++) p.px(x, 2, x % 3 === 0 ? GOLD[2] : GOLD[1]);
  // the eye
  const blink = ph > 0.45 && ph < 0.52;
  p.rect(-2, 3, 4, 2, blink ? M[1] : CY[1]); if (!blink) { p.px(0, 3, CY[2]); p.glow(0, 4, 5, CY[1], 0.5); }
}
