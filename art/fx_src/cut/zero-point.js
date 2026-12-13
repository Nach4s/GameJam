// THE CONSTANT, cutscene 0 "Zero Point": the opening panel. Night, rain. A wet concrete ledge with a hazard barrier
// above a sleeping valley; past the valley a ridge whose crest has broken away, dead pylons along it; far up, the
// Apogee's ring and its tether. A terminal on a post at the ledge has just woken: its cyan screen is the key light.
// Leo stands at the barrier with his back to us, rim-lit by it, looking at the broken ridge. 640x360, one still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene 0: Zero Point",
  desc: "Night rain over a sleeping valley and a broken ridge; a terminal wakes on a ledge and Leo stands at the barrier, back to us.",
  tags: ["cutscene", "background", "rain", "night", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 3 },
};

const R = (...a) => a.map(hex);
const SKY = R("#06080f", "#0a0d18", "#0e1222", "#13182c", "#1a2136", "#222b42", "#2c3850");
const HILL = R("#07090e", "#0b0e16", "#10141e", "#161b27", "#1d2432", "#262f3f");
const HOUSE = R("#06070b", "#0a0c12", "#0f121a", "#151923", "#1c212d", "#252b39");
const CON = R("#07080b", "#0d0f14", "#14171e", "#1c2029", "#252a34", "#30363f", "#3d444e", "#4d5560", "#606a76");
const CY = R("#0a2a34", "#145060", "#22808e", "#3aa8c0", "#8ae8f8", "#e8ffff");
const AMB = R("#2a1606", "#5a3010", "#9a5a1a", "#e0a040", "#ffe0a0");
const REDL = R("#3a0a0e", "#7a1820", "#c8323a", "#ff6a5a");
const HAZ = R("#1a1406", "#6a5010", "#b08a20", "#e8c040");
const HOOD = R("#08090e", "#10131c", "#181d2a", "#222a3a", "#2e3850");
const VEST = R("#2a1a04", "#6a4408", "#b07a10", "#e8a818", "#ffd860");
const HAIR = R("#040406", "#0a0a10", "#14141c", "#1e2030");
const RAIN = hex("#9ab4cc");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const TX = 118, TY = 250;            // the terminal's screen centre: the key light
const LEO = 236, FEET = 342;         // Leo: centre x and feet
const FLOOR = 312;                   // the ledge's far edge, under the barrier
const cyanAt = (x, y) => clamp(1 - Math.hypot(x - TX, (y - TY) * 1.1) / 230, 0, 1) ** 1.5;
const ridgeY = (x) => {
  let y = 168 - 34 * (noise2(x * 0.006, 0.3, 4) * 0.75 + noise2(x * 0.03, 1.1, 5) * 0.25);
  const gap = clamp(1 - Math.abs(x - 408) / 46, 0, 1);          // the crest broken away
  y += 40 * gap ** 0.7 + (gap > 0 ? (h(x >> 1, 3) - 0.5) * 8 * gap : 0);
  return y;
};

function sky(p) {
  S(p, 0, 0, 639, 230, (x, y) => {
    const strata = noise2(x * 0.005, y * 0.05, 2) * 0.6 + noise2(x * 0.018, y * 0.11, 3) * 0.4;
    const low = clamp((y - 40) / 180, 0, 1);
    const band = clamp(1 - Math.abs(y - 178) / 48, 0, 1) ** 1.3;   // cloud base glowing low over the far side
    let v = 0.12 + strata * 0.34 + low * 0.12 + band * 0.42 + cyanAt(x, y) * 0.15;
    if (((y + Math.floor(strata * 9)) % 13) === 0 && strata > 0.5) v += 0.1;
    return dstep(SKY, v, x, y, 0.8);
  });
  // the Apogee's ring, high and far, and its tether down to the horizon
  for (let k = 0; k < 1000; k++) {
    const a = k / 1000 * Math.PI * 2, x = Math.round(488 + Math.cos(a) * 116), y = Math.round(90 + Math.sin(a) * 9);
    const front = Math.sin(a) > 0;
    p.px(x, y, front ? CY[4] : CY[1]); if (front) p.px(x, y + 1, CY[2]);
    if (front && k % 40 === 0) p.px(x, y - 1, CY[5]);
  }
  p.glow(488, 90, 110, CY[2], 0.1);
  for (let y = 100; y < 150; y++) { p.px(548, y, CY[y < 125 ? 3 : 2]); if (y % 9 === 0) p.px(549, y, CY[4]); }
}

function ridge(p) {
  S(p, 0, 110, 639, 232, (x, y) => {
    const r = ridgeY(x);
    if (y < r) return;
    const d = y - r;
    // the near face catches nothing; the broken crest shows raw rock in lighter bands
    const broken = clamp(1 - Math.abs(x - 408) / 46, 0, 1);
    let v = 0.2 - d * 0.003 + (d < 2 ? 0.18 : 0) + (broken > 0 && d < 34 && (y + (x >> 2)) % 5 < 2 ? 0.32 * broken : 0);
    return dstep(HILL, v, x, y, 0.7);
  });
  // rubble spilled down from the break
  for (let i = 0; i < 40; i++) {
    const x = 380 + h(i, 1) * 60, y = ridgeY(x) + 6 + h(i, 2) * 30;
    p.rect(Math.round(x), Math.round(y), 2 + ((h(i, 3) * 3) | 0), 1 + ((h(i, 4) * 2) | 0), HILL[4]);
  }
  // dead pylons along the crest, the one at the break fallen over
  const pylon = (px, lean, tall) => {
    const by = Math.round(ridgeY(px));
    for (let j = 0; j < tall; j++) {
      const w = 1 + (tall - j) * 0.12, cx = px + lean * j;
      p.px(Math.round(cx - w), by - j, HILL[3]); p.px(Math.round(cx + w), by - j, HILL[3]);
      if (j % 5 === 0) p.line(Math.round(cx - w), by - j, Math.round(cx + w), by - j, HILL[3]);
    }
    p.line(Math.round(px + lean * tall - 6), by - tall + 3, Math.round(px + lean * tall + 6), by - tall + 3, HILL[4]);
    return [Math.round(px + lean * tall), by - tall];
  };
  const tops = [pylon(250, 0, 30), pylon(330, 0.05, 32), pylon(470, -0.02, 30), pylon(560, 0, 26)];
  pylon(400, 1.2, 22);                                         // fallen at the break
  for (let i = 0; i + 1 < tops.length; i++) {
    if (i === 1) continue;                                     // the line is cut over the break
    const [ax, ay] = tops[i], [bx, by] = tops[i + 1];
    for (let x = ax; x <= bx; x++) { const t = (x - ax) / (bx - ax); p.px(x, Math.round(ay + (by - ay) * t + Math.sin(t * Math.PI) * 9) + 3, HILL[4]); }
  }
  for (const [x, y] of [tops[0], tops[3]]) { p.px(x, y - 1, REDL[3]); p.glow(x, y - 1, 5, REDL[2], 0.4); }
  p.px(tops[2][0], tops[2][1] - 1, REDL[1]);                   // one light dead
}

function valley(p) {
  // ground and haze between the ridge and the ledge
  S(p, 0, 190, 639, FLOOR + 8, (x, y) => {
    if (y < ridgeY(x) + 30) return;
    const fog = clamp((y - 200) / 110, 0, 1);
    return dstep(HOUSE, 0.18 + (1 - fog) * 0.25 + noise2(x * 0.02, y * 0.05, 9) * 0.08, x, y, 0.8);
  });
  // three rows of sleeping roofs, nearer rows lower, larger and darker; a few warm windows still lit
  const rows = [[218, 10, 0.55, 26], [238, 14, 0.42, 22], [262, 19, 0.3, 18]];
  rows.forEach(([base, sz, val, n], ri) => {
    for (let i = 0; i < n; i++) {
      const w = Math.round(sz * (1.2 + h(i, ri, 1) * 1.2)), x = Math.round(i * (640 / n) + h(i, ri, 2) * 14 - 8);
      const ht = Math.round(sz * (0.6 + h(i, ri, 3) * 0.6)), top = base - ht, peak = Math.round(sz * 0.45);
      p.rect(x, top, w, ht + 18, dstep(HOUSE, val, x, top));
      for (let k = 0; k <= peak; k++) { const in_ = Math.round((peak - k) * w / (2 * peak)); if (h(i, ri, 6) < 0.35) break;   // some roofs flat
        p.line(x + in_, top - peak + k, x + w - 1 - in_, top - peak + k, dstep(HOUSE, val + 0.08, x, top)); }
      p.line(x, top, x + Math.round(w / 2), top - peak, HOUSE[5]);
      for (let wy = top + 3; wy < base - 2; wy += Math.max(4, sz >> 2))
        for (let wx = x + 2; wx < x + w - 3; wx += Math.max(4, sz >> 2)) {
          const on = h(wx, wy, ri) < 0.05;
          const sz2 = ri === 2 ? 2 : 1;
          if (on) { p.rect(wx, wy, sz2 + 1, sz2, AMB[3]); p.glow(wx + 1, wy, 4 + ri * 2, AMB[2], 0.18); }
          else if (h(wx, wy, ri + 5) < 0.18) p.rect(wx, wy, sz2 + 1, sz2, HOUSE[0]);
        }
    }
  });
  // mist lying in the valley floor
  S(p, 0, 244, 639, FLOOR, (x, y, o) => {
    const m = noise2(x * 0.01, y * 0.08, 13);
    if (m > 0.55 && (x + y) % 2 === 0) return dstep(SKY, 0.35 + m * 0.3, x, y);
  });
}

function ledge(p) {
  // the wet concrete ledge, the terminal's cyan in its puddles
  S(p, 0, FLOOR, 639, 359, (x, y) => {
    const d = (y - FLOOR) / (360 - FLOOR);
    const slab = ((x + Math.floor(d * 40)) % 64 === 0) || (y - FLOOR) % 19 === 0;
    const puddle = noise2(x * 0.03, y * 0.09, 21) > 0.6;
    const c = cyanAt(x, y);
    if (puddle) return c > 0.15 && (y % 2 === 0) ? dstep(CY, c * 1.4, x, y, 0.9) : dstep(CON, 0.12 + c * 0.6, x, y);
    return dstep(CON, 0.22 + d * 0.15 + c * 0.55 - (slab ? 0.1 : 0) + noise2(x * 0.2, y * 0.3, 22) * 0.06, x, y);
  });
}

function barrier(p) {
  // a concrete jersey barrier along the edge, hazard stripes, a steel rail on posts above it
  const top = 296, base = FLOOR + 10;
  S(p, 0, top, 639, base, (x, y) => {
    const d = (y - top) / (base - top), c = cyanAt(x, y);
    const seam = x % 96 === 0;
    if (y < top + 3) return dstep(CON, 0.55 + c * 0.6, x, y);
    if (y > top + 8 && y < top + 14) return ((x + y) >> 3) % 2 === 0 ? dstep(HAZ, 0.55 + c * 0.6, x, y) : CON[1];
    return dstep(CON, 0.35 - d * 0.2 + c * 0.6 - (seam ? 0.2 : 0), x, y);
  });
  for (let x = 20; x < 640; x += 72) {
    p.rect(x, 270, 3, top - 270, dstep(CON, 0.4 + cyanAt(x, 280) * 0.7, x, 280));
    p.px(x, 270, CON[7]);
  }
  for (let x = 0; x < 640; x++) {
    const c = cyanAt(x, 270);
    p.px(x, 270, dstep(CON, 0.5 + c * 0.7, x, 270)); p.px(x, 271, dstep(CON, 0.28 + c * 0.4, x, 271));
    if (c > 0.3 && x % 3 === 0) p.px(x, 270, CY[3]);
  }
}

function terminal(p) {
  // post, housing, and the screen just woken: SIGNAL ACQUIRED / LEO-18 / a vector arrow
  p.rect(TX - 2, TY + 18, 5, FEET - 6 - (TY + 18), CON[2]);
  p.rect(TX - 2, TY + 18, 1, FEET - 6 - (TY + 18), CY[1]);
  p.rect(TX - 8, FEET - 8, 17, 4, CON[3]);
  p.rect(TX - 34, TY - 22, 68, 42, CON[2]);
  p.rect(TX - 34, TY - 22, 68, 1, CON[5]);
  p.rect(TX - 31, TY - 19, 62, 36, CY[0]);
  p.glow(TX, TY, 70, CY[3], 0.35);
  p.glow(TX, TY, 26, CY[4], 0.3);
  for (let y = TY - 18; y < TY + 16; y += 2) p.line(TX - 30, y, TX + 29, y, CY[1]);     // scanlines
  p.text("SIGNAL", TX - 26, TY - 14, CY[5], { font: "mini" });
  p.text("ACQUIRED", TX - 26, TY - 7, CY[4], { font: "mini" });
  p.text("LEO-18", TX - 26, TY + 3, CY[3], { font: "mini" });
  for (let k = 0; k < 12; k++) p.px(TX + 12 + k, TY + 12 - k, CY[5]);                 // the vector
  p.line(TX + 23, TY + 1, TX + 18, TY + 1, CY[5]); p.line(TX + 23, TY + 1, TX + 23, TY + 6, CY[5]);
  p.rect(TX + 20, TY - 15, 6, 3, REDL[3]);                                             // a red status lamp
}

function leo(p) {
  // Leo from behind, 84 px tall: spiky hair, dark hoodie, the yellow vest with its silver band, navy trousers,
  // boots. One mask for the whole body: the terminal on his left draws a cyan rim along it, the sky a cold line
  // on the shoulders and hair; his right side falls into the night.
  const top = FEET - 84, cx = LEO;
  const part = (x, y) => {
    const dy = y - top;
    const hx = (x - cx) / 8.5, hy = (dy - 10) / 9.5;
    if (hx * hx + hy * hy <= 1) return "hair";
    if (dy >= 17 && dy < 23 && Math.abs(x - cx) <= 7) return "hood";
    if (dy >= 21 && dy < 56) {
      let w = 14 - (dy - 21) * 0.1;
      if (dy < 26) w -= (26 - dy) * 1.3;
      const ax = Math.abs(x - cx);
      if (ax <= w) return ax < w - 3 && dy > 24 && dy < 53 ? (dy >= 40 && dy < 43 ? "band" : "vest") : "hood";
      const arm = cx + Math.sign(x - cx) * (16 + (dy - 24) * 0.06);
      if (dy >= 24 && dy < 52 && Math.abs(x - arm) <= 2.5) return "hood";
      if (dy >= 52 && dy < 57 && Math.abs(x - arm) <= 2) return "hand";
    }
    if (dy >= 56 && y < FEET - 5) { const ax = Math.abs(x - cx); if (ax <= 10 && ax >= 1) return "leg"; }
    if (y >= FEET - 5 && y < FEET) { const ax = Math.abs(x - cx); if (ax <= 11 && ax >= 1) return "boot"; }
    return null;
  };
  const LEG = R("#07090f", "#0e1220", "#161d30", "#212b44", "#2e3c5a");
  const SKIN = R("#2a180e", "#5a3a26", "#8a5a3e", "#b88060");
  const BAND = R("#4a525e", "#7a8494", "#b8c2d0", "#e8f0f8");
  const RAMP = { hair: HAIR, hood: HOOD, vest: VEST, band: BAND, leg: LEG, boot: HAIR, hand: SKIN };
  const BASE = { hair: 0.42, hood: 0.38, vest: 0.5, band: 0.45, leg: 0.32, boot: 0.4, hand: 0.4 };
  S(p, cx - 24, top - 6, cx + 24, FEET, (x, y) => {
    const k = part(x, y);
    if (!k) return;
    const c = cyanAt(x, y);
    const edgeL = x < cx && !part(x - 1, y) && !part(x - 3, y);                  // open to the left: the light reaches it
    const edgeT = !part(x, y - 1);
    if (edgeL && c > 0.2) return dstep(CY, 0.35 + c * 0.8, x, y, 0.6);             // the terminal's rim
    let v = BASE[k] + c * 0.35 - (x > cx + 5 ? 0.12 : 0) + (edgeT ? 0.18 : 0);
    if (k === "hair") v += noise2(x * 0.6, y * 0.3, 30) * 0.25 - 0.1;
    if (k === "vest" && Math.abs(x - cx) < 1) v -= 0.25;                           // the vest's back seam
    if (k === "hood" && y - top >= 52) v -= 0.1;
    return dstep(RAMP[k], v, x, y);
  });
  // hair spikes over the crown, catching the cold sky
  for (let k = 0; k < 8; k++) {
    const sx = cx - 8 + k * 2.3, len = 2 + ((h(k, 41) * 4) | 0), lean = k < 4 ? -0.5 : 0.5;
    for (let j = 0; j < len; j++) p.px(Math.round(sx + lean * j), top + 1 - j, j === len - 1 ? HAIR[3] : HAIR[2]);
  }
  // the wrist terminal on his left arm answers the post with a speck of cyan
  p.rect(cx - 19, top + 49, 4, 2, CY[4]); p.glow(cx - 17, top + 50, 6, CY[3], 0.35);
}

function rain(p) {
  for (let i = 0; i < 300; i++) {
    const x = h(i, 61) * 700 - 40, y = h(i, 62) * 380 - 20, len = 4 + ((h(i, 63) * 7) | 0);
    const near = h(i, 64) > 0.75, c = cyanAt(x, y);
    for (let j = 0; j < len; j++) {
      const px = Math.round(x + j * 0.3), py = Math.round(y + j);
      p.blend(px, py, c > 0.25 ? CY[4] : RAIN, (near ? 0.42 : 0.16) + c * 0.35);
    }
  }
  // splashes on the ledge and the barrier top
  for (let i = 0; i < 60; i++) {
    const x = Math.round(h(i, 71) * 640), y = Math.round(i % 3 === 0 ? 296 : FLOOR + 14 + h(i, 72) * 40);
    p.blend(x - 1, y, RAIN, 0.4); p.blend(x + 1, y, RAIN, 0.4); p.blend(x, y - 1, RAIN, 0.3);
  }
}

export function draw(p) {
  p.place(0, -26);              // the player's black bars cover 44 px top and bottom: keep the story inside
  sky(p);
  ridge(p);
  valley(p);
  ledge(p);
  barrier(p);
  terminal(p);
  leo(p);
  rain(p);
}
