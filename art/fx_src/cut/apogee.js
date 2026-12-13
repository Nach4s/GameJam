// THE CONSTANT, intro frame "The Apogee": the world in one picture. High up, above the clouds, the Apogee: a vast
// ring of warm gold windows round a hub, its neon rim cyan, lit like a ballroom. From its hub the tether falls
// straight through the cloud to the valley, and light climbs it: pulses of power drawn up from below. The cloud deck
// is lit gold from above; under it the valley is cold, dark, a few windows, power lines all running to the tether's
// anchor. Warm above, cold below. 640x360, one still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene intro: The Apogee",
  desc: "A vast gold ring station above lit cloud; its tether drops to a dark cold valley and light climbs it.",
  tags: ["cutscene", "background", "night", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 5 },
};

const R = (...a) => a.map(hex);
const SPACE = R("#03040a", "#060812", "#0a0d1c", "#0f1428", "#151c36");
const CLOUD = R("#0c0e18", "#16182a", "#22223a", "#33304a", "#4a4058", "#6a5664", "#8e7468", "#b89470", "#e0bc84");
const HOUSE = R("#05060a", "#090b11", "#0e1118", "#141823", "#1b202d");
const RING = R("#0a0a12", "#14141e", "#20202c", "#2e2e3c", "#40404e", "#565664", "#70707e");
const GOLD = R("#3a2408", "#7a4e10", "#c08420", "#f0bc48", "#fff0b0");
const CY = R("#0a2a34", "#145060", "#22808e", "#3aa8c0", "#8ae8f8", "#e8ffff");
const AMB = R("#2a1606", "#5a3010", "#9a5a1a", "#e0a040");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const CX = 320, CY0 = 62, RX = 272, RY = 38;       // the ring
const DECK = 176;                                   // cloud deck top
const VALLEY = 232;                                 // under the cloud
const goldAt = (x, y) => clamp(1 - Math.hypot((x - CX) / 1.8, y - CY0) / 260, 0, 1) ** 1.3;

function space(p) {
  S(p, 0, 0, 639, DECK + 20, (x, y) => dstep(SPACE, 0.2 + y / 260 + goldAt(x, y) * 0.3, x, y, 0.8));
  for (let i = 0; i < 140; i++) {
    const x = (h(i, 1) * 640) | 0, y = (h(i, 2) * 150) | 0;
    if (Math.abs((x - CX) / RX) ** 2 + Math.abs((y - CY0) / (RY + 8)) ** 2 < 1.1) continue;
    p.px(x, y, h(i, 3) > 0.85 ? CY[4] : SPACE[4] + 0);
    if (h(i, 3) > 0.93) p.px(x, y, hex("#d8e0ff"));
  }
}

function ring(p) {
  // back half first, then the hub and spokes, then the front half over them
  const band = (front) => {
    for (let k = 0; k < 2400; k++) {
      const a = k / 2400 * Math.PI * 2, s = Math.sin(a);
      if ((s > 0) !== front) continue;
      const x = CX + Math.cos(a) * RX, y = CY0 + s * RY;
      const thick = front ? 12 : 7;
      for (let t = 0; t < thick; t++) {
        const yy = Math.round(y - thick / 2 + t), xx = Math.round(x);
        const lit = front ? 0.5 + (t === 0 ? 0.3 : 0) - t * 0.03 : 0.34 + (t === 0 ? 0.15 : 0);
        p.px(xx, yy, dstep(RING, lit + Math.abs(Math.cos(a)) * -0.1, xx, yy));
        // windows: warm rows on the face, gaps where decks are dark
        if (front && t >= 2 && t <= 9 && t % 2 === 0 && h(Math.round(x / 3), t) > 0.3) p.px(xx, yy, dstep(GOLD, 0.6 + h(xx, t, 2) * 0.4, xx, yy));
        if (!front && (t === 2 || t === 4) && h(Math.round(x / 4), t) > 0.45) p.px(xx, yy, GOLD[2]);
      }
      if (front && k % 3 === 0) p.px(Math.round(x), Math.round(y + 6), CY[4]);       // the neon rim under the face
      if (front && k % 3 === 0) p.px(Math.round(x), Math.round(y - 6), CY[2]);
    }
  };
  band(false);
  // spokes from the hub to the rim
  for (let i = 0; i < 6; i++) {
    const a = i / 6 * Math.PI * 2 + 0.3, ex = CX + Math.cos(a) * RX, ey = CY0 + Math.sin(a) * RY;
    p.line(CX, CY0, Math.round(ex), Math.round(ey), RING[2]);
    p.line(CX, CY0 + 1, Math.round(ex), Math.round(ey) + 1, RING[1]);
  }
  // the hub: a stacked spire, gold at its decks
  for (let y = CY0 - 40; y < CY0 + 18; y++) {
    const w = y < CY0 - 20 ? 2 + (y - CY0 + 40) * 0.25 : y < CY0 + 6 ? 10 + Math.sin((y - CY0) * 0.6) * 3 : 10 - (y - CY0 - 6) * 0.7;
    for (let x = Math.round(CX - w); x <= Math.round(CX + w); x++) {
      const v = 0.3 + (x < CX ? 0.15 : 0) + ((y & 3) === 0 ? 0.15 : 0);
      p.px(x, y, (y & 3) === 1 && Math.abs(x - CX) < w - 1 && h(x, y) > 0.4 ? GOLD[3] : dstep(RING, v, x, y));
    }
  }
  p.px(CX, CY0 - 41, CY[5]); p.glow(CX, CY0 - 41, 6, CY[4], 0.5);
  p.glow(CX, CY0, 80, GOLD[2], 0.25);
  band(true);
  p.glow(CX, CY0 + 6, 300, GOLD[2], 0.08);
}

function tether(p) {
  // the cable from the hub down through the cloud into the valley, power pulses climbing it
  for (let y = CY0 + 18; y < 360; y++) {
    p.px(CX, y, CY[2]); p.px(CX + 1, y, CY[1]); p.px(CX - 1, y, y > DECK ? CY[1] : RING[3]);
  }
  for (let i = 0; i < 14; i++) {
    const y = Math.round(CY0 + 30 + i * 22 + h(i, 4) * 8);
    p.rect(CX - 1, y, 3, 3, CY[5]); p.glow(CX, y + 1, 7, CY[4], 0.45);
    for (let k = 1; k < 6; k++) p.blend(CX, y + 2 + k, CY[4], 0.5 - k * 0.08);              // the trail below it: it climbs
  }
}

function cloud(p) {
  // the deck, lit gold from above where the ring shines, falling to cold violet at its underside
  S(p, 0, DECK - 14, 639, VALLEY + 4, (x, y) => {
    const n = noise2(x * 0.012, y * 0.05, 7) * 0.65 + noise2(x * 0.04, y * 0.15, 8) * 0.35;
    const topEdge = DECK - 10 + n * 22;
    if (y < topEdge) return;
    const depth = (y - topEdge) / 50;
    const gold = goldAt(x, DECK) * clamp(1 - depth * 1.6, 0, 1);
    const v = 0.18 + gold * 0.75 + (1 - clamp(depth, 0, 1)) * 0.12 + (y - topEdge < 2 ? 0.1 : 0);
    const under = VALLEY - 4 - noise2(x * 0.02, 3.3, 11) * 26 - noise2(x * 0.08, 4.4, 12) * 8;
    if (y > under) return;                                                                     // the ragged underside
    if (y > under - 5 && (x + y) % 2 === 0) return;
    return dstep(CLOUD, v, x, y, 0.8);
  });
}

function valley(p) {
  const MIST = R("#06080e", "#0b0f18", "#111826", "#182236", "#203048", "#2a3e5a");
  S(p, 0, DECK + 10, 639, 359, (x, y) => {
    // cold mist over the valley, lit by the anchor's cyan; the roofs stand dark against it
    const a = clamp(1 - Math.hypot(x - CX, (y - 300) * 1.6) / 300, 0, 1);
    const fog = clamp(1 - Math.abs(y - 250) / 70, 0, 1);
    return dstep(MIST, 0.15 + fog * 0.3 + a * 0.4 + noise2(x * 0.02, y * 0.06, 9) * 0.12, x, y, 0.8);
  });
  // rooftops, rows nearer and larger, few lights left
  [[262, 8, 0.3, 40], [292, 12, 0.2, 30], [330, 18, 0.1, 22]].forEach(([base, sz, val, n], ri) => {
    for (let i = 0; i < n; i++) {
      const w = Math.round(sz * (1.1 + h(i, ri, 1) * 1.1)), x = Math.round(i * (640 / n) + h(i, ri, 2) * 10 - 6);
      if (Math.abs(x + w / 2 - CX) < 40 + ri * 8) continue;                                     // the anchor yard
      const ht = Math.round(sz * (0.6 + h(i, ri, 3) * 0.6)), top = base - ht, peak = Math.round(sz * 0.45);
      p.rect(x, top, w, ht + 30, dstep(HOUSE, val, x, top));
      for (let k = 0; k <= peak; k++) { const in_ = Math.round((peak - k) * w / (2 * peak)); if (h(i, ri, 6) < 0.35) break;   // some roofs flat
        p.line(x + in_, top - peak + k, x + w - 1 - in_, top - peak + k, dstep(HOUSE, val + 0.06, x, top)); }
      if (h(i, ri, 4) < 0.18) { const wx = x + 2 + ((h(i, ri, 5) * (w - 5)) | 0); p.rect(wx, top + 3, 2, ri + 1, AMB[3]); p.glow(wx, top + 3, 4 + ri * 2, AMB[2], 0.2); }
    }
  });
  // the anchor: a squat plant where the tether lands, cyan-lit; power lines run to it from both sides
  p.rect(CX - 34, 300, 68, 60, HOUSE[2]);
  p.rect(CX - 26, 286, 52, 16, HOUSE[3]);
  p.rect(CX - 34, 300, 68, 1, CY[2]);
  for (let x = CX - 30; x < CX + 30; x += 6) p.rect(x, 306, 3, 2, CY[3]);
  p.glow(CX, 300, 50, CY[3], 0.3);
  for (const side of [-1, 1]) {
    for (let j = 0; j < 3; j++) {
      const x0 = side < 0 ? 0 : 639, y0 = 246 + j * 26, x1 = CX + side * 30, y1 = 292 + j * 4;
      for (let x = Math.min(x0, x1); x <= Math.max(x0, x1); x++) {
        const t = (x - x0) / (x1 - x0), y = Math.round(y0 + (y1 - y0) * t + Math.sin(t * Math.PI) * 6);
        p.px(x, y, HOUSE[4]);
        if ((x + j * 7) % 37 === 0) { p.px(x, y, CY[4]); p.px(x + side * -1, y, CY[2]); }      // current running in
      }
    }
  }
}

export function draw(p) {
  p.place(0, 24);              // the player's black bars cover 44 px top and bottom: keep the story inside
  space(p);
  ring(p);
  valley(p);
  cloud(p);
  tether(p);
}
