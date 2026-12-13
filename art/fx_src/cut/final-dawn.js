// THE CONSTANT, final frame 2 "Dawn". The valley at sunrise, every window lit; the Apogee's ring above gone dark
// and grey, its tether a dead line. On a railing in the foreground a terminal reads QUOTA: TERMINATED / VECTOR:
// UNDEFINED. Leo sits on the railing beside it, small, watching the sun come up. 640x360, one still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene final: Dawn",
  desc: "Sunrise over a valley with all its lights on; the ring above is dark; a terminal reads QUOTA: TERMINATED; Leo sits on the rail.",
  tags: ["cutscene", "background", "dawn", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 61 },
};

const R = (...a) => a.map(hex);
const SKY = R("#141a34", "#22264a", "#3a3460", "#5a426e", "#844e6e", "#b0606a", "#d87a62", "#f0a064", "#ffc878", "#ffe8a8");
const HILL = R("#140e1c", "#1e1426", "#2a1c32", "#38263e", "#4a324c");
const HOUSE = R("#120c16", "#1a121e", "#241828", "#2e2032", "#3a2a3c");
const WIN = R("#5a3010", "#c07a28", "#ffc060", "#fff0c0");
const RING = R("#2a2632", "#3a3542", "#4c4654", "#605a68");
const STEEL = R("#0c0a0e", "#16131a", "#221e28", "#302a36", "#423a48");
const SCR = R("#06140a", "#0e3018", "#1e6a30", "#4ac060", "#b0ffc0");
const HOOD = R("#08070c", "#12101a", "#1e1a2a", "#2c263c");
const HAIR = R("#060408", "#0e0a10", "#1a141c");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const SUN = [210, 196], HOR = 200;
const sunAt = (x, y) => clamp(1 - Math.hypot(x - SUN[0], (y - SUN[1]) * 1.8) / 420, 0, 1);

function sky(p) {
  S(p, 0, 0, 639, HOR + 10, (x, y) => {
    const t = clamp(y / HOR, 0, 1);
    const n = noise2(x * 0.006, y * 0.04, 3);
    const band = ((y + Math.floor(n * 10)) % 9 === 0 && n > 0.55) ? 0.08 : 0;
    return dstep(SKY, t * 0.62 + sunAt(x, y) * 0.35 + band, x, y, 0.8);
  });
  // the sun's disc, half up
  S(p, SUN[0] - 22, SUN[1] - 22, SUN[0] + 22, SUN[1], (x, y) => Math.hypot(x - SUN[0], y - SUN[1]) <= 20 ? SKY[9] : undefined);
  p.glow(SUN[0], SUN[1], 120, SKY[8], 0.3);
  // the ring, dark now: grey, no windows, the tether a dead line
  for (let k = 0; k < 1600; k++) {
    const a = k / 1600 * Math.PI * 2, x = Math.round(420 + Math.cos(a) * 200), y = Math.round(66 + Math.sin(a) * 16);
    const front = Math.sin(a) > 0;
    for (let t = 0; t < (front ? 5 : 3); t++) p.px(x, y + t, front ? RING[t === 0 ? 3 : 1] : RING[0]);
  }
  for (let y = 82; y < HOR; y++) p.px(420, y, RING[1]);
}

function valley(p) {
  // ridge, then the valley floor in rows of houses, every window lit warm
  S(p, 0, 150, 639, 359, (x, y) => {
    const r = HOR - 22 * noise2(x * 0.008, 0.2, 4) - 8 * noise2(x * 0.03, 0.7, 5);
    if (y < r) return;
    return dstep(HILL, 0.3 + sunAt(x, y) * 0.3 + (y - r < 2 ? 0.25 : 0) - (y - r) * 0.002, x, y, 0.7);
  });
  [[232, 8, 0.4, 44], [262, 12, 0.3, 32], [300, 18, 0.22, 22]].forEach(([base, sz, val, n], ri) => {
    for (let i = 0; i < n; i++) {
      const w = Math.round(sz * (1.1 + h(i, ri, 1) * 1.1)), x = Math.round(i * (640 / n) + h(i, ri, 2) * 10 - 6);
      const ht = Math.round(sz * (0.6 + h(i, ri, 3) * 0.6)), top = base - ht, peak = Math.round(sz * 0.45);
      p.rect(x, top, w, ht + 40, dstep(HOUSE, val + sunAt(x, top) * 0.2, x, top));
      if (h(i, ri, 6) >= 0.35) for (let k = 0; k <= peak; k++) { const in_ = Math.round((peak - k) * w / (2 * peak)); p.line(x + in_, top - peak + k, x + w - 1 - in_, top - peak + k, dstep(HOUSE, val + 0.08 + sunAt(x, top) * 0.25, x, top)); }
      const step = Math.max(3, sz >> 2);
      for (let wy = top + 2; wy < base - 1; wy += step)
        for (let wx = x + 2; wx < x + w - 2; wx += step) if (h(wx, wy, ri) < 0.55) p.rect(wx, wy, ri + 1, Math.max(1, ri), WIN[1 + ((h(wx, wy, 9) * 3) | 0)]);
    }
  });
}

function railing(p) {
  // the near railing across the bottom, the terminal on its post at the right, Leo sitting on the rail
  for (let x = 0; x < 640; x++) {
    p.px(x, 300, STEEL[3]); p.px(x, 301, STEEL[2]); p.px(x, 302, STEEL[1]);
    p.px(x, 326, STEEL[2]);
  }
  for (let x = 16; x < 640; x += 64) p.rect(x, 300, 3, 60, STEEL[2]);
  S(p, 0, 340, 639, 359, (x, y) => dstep(STEEL, 0.2 + sunAt(x, y) * 0.2, x, y));
  const tx = 520, ty = 268;
  p.rect(tx - 2, ty + 18, 4, 60, STEEL[2]);
  p.rect(tx - 50, ty - 24, 100, 44, STEEL[2]); p.rect(tx - 50, ty - 24, 100, 1, STEEL[4]);
  p.rect(tx - 46, ty - 20, 92, 36, SCR[0]);
  for (let y = ty - 20; y < ty + 16; y += 2) p.line(tx - 46, y, tx + 45, y, SCR[1]);
  p.text("QUOTA:", tx - 40, ty - 14, SCR[3], { font: "mini" });
  p.text("TERMINATED", tx - 40, ty - 6, SCR[4], { font: "mini" });
  p.text("VECTOR:", tx - 40, ty + 2, SCR[3], { font: "mini" });
  p.text("UNDEFINED", tx - 40, ty + 9, SCR[4], { font: "mini" });
  p.glow(tx, ty, 60, SCR[3], 0.2);
  // Leo sitting on the rail, back to us, a dark shape rimmed by the sunrise
  const cx = 300, seat = 300;
  S(p, cx - 20, seat - 58, cx + 20, seat + 26, (x, y) => {
    const dy = y - (seat - 58), dx = x - cx;
    let k = null;
    if ((dx / 8) ** 2 + ((dy - 9) / 9) ** 2 <= 1) k = "hair";
    else if (dy >= 17 && dy < 58 && Math.abs(dx) <= 13 - Math.max(0, 22 - dy) * 1.2) k = "hood";
    else if (dy >= 58 && dy < 84 && Math.abs(dx) <= 10 && Math.abs(dx) >= 1 && (dy < 64 || Math.abs(dx) > 3)) k = "leg";
    if (!k) return;
    const rimT = dy < 2 || (k === "hood" && dy < 22);
    const rimS = Math.abs(dx) >= (k === "hair" ? 7 : 12);
    if ((rimT || rimS) && x < cx + 4) return SKY[7];
    return dstep(k === "hair" ? HAIR : HOOD, 0.4 + (k === "hair" ? noise2(x * 0.5, y * 0.3, 30) * 0.3 : 0), x, y);
  });
  for (let k = 0; k < 7; k++) { const sx = cx - 7 + k * 2.3, len = 2 + ((h(k, 41) * 3) | 0); for (let j = 0; j < len; j++) p.px(Math.round(sx + (k < 3 ? -0.5 : 0.5) * j), seat - 58 - j + 1, k < 4 ? SKY[6] : HAIR[2]); }
}

export function draw(p) {
  sky(p);
  valley(p);
  railing(p);
}
