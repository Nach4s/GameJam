// THE CONSTANT, cutscene 4 "Wrong Direction". From a gallery high over the sorting hall: every conveyor in the
// hall climbs, parcels riding them up into three shafts in the ceiling, and a hazard band over the shafts reads
// EXPORT: APOGEE. Cable bundles climb the walls beside them with cyan current running up. Nothing comes down. On the
// gallery a wall terminal glows red: LOCAL ALLOCATION: 0.0%. Leo at the rail, back to us, looks up at it all.
// Sodium lamps, steam. 640x360, one still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene 4: Wrong Direction",
  desc: "A sorting hall where every conveyor climbs into ceiling shafts marked EXPORT: APOGEE; a red terminal reads LOCAL ALLOCATION 0.0%; Leo at the gallery rail.",
  tags: ["cutscene", "background", "industrial", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 21 },
};

const R = (...a) => a.map(hex);
const WALL = R("#0a0806", "#120e0a", "#1a140e", "#241c14", "#30261a", "#3e3020", "#4e3c28");
const STEEL = R("#07080b", "#0e1014", "#16191f", "#20242c", "#2c313b", "#3a404c", "#4c5360");
const BELT = R("#0a0a0a", "#141414", "#1e1e1e", "#2a2a2a", "#383836");
const BOX = R("#2a1a0c", "#4a3018", "#6a4626", "#8e6236", "#b0804a");
const AMB = R("#2a1606", "#5a3010", "#9a5a1a", "#e0a040", "#ffd890");
const CY = R("#0a2a34", "#145060", "#22808e", "#3aa8c0", "#8ae8f8", "#e8ffff");
const HAZ = R("#1a1406", "#6a5010", "#b08a20", "#e8c040");
const RED = R("#1a0406", "#4a0c10", "#8a1a20", "#d03a3a", "#ff8070");
const HOOD = R("#06070c", "#0e121c", "#182030", "#243046", "#34445e");
const VEST = R("#2a1a04", "#6a4408", "#b07a10", "#e8a818", "#ffd860");
const HAIR = R("#040406", "#0a0a10", "#14141c", "#22242e");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const SHAFTS = [[150, 70], [300, 80], [450, 70]];   // [centre x, width]
const SHAFT_Y = 84;                                  // shaft mouths
const LAMPS = [[90, 150], [330, 160], [560, 150]];
const TERM = [548, 246];
const ambAt = (x, y) => LAMPS.reduce((m, [lx, ly]) => Math.max(m, clamp(1 - Math.hypot(x - lx, (y - ly) * 1.3) / 170, 0, 1) ** 1.6), 0);
const redAt = (x, y) => clamp(1 - Math.hypot(x - TERM[0], y - TERM[1]) / 140, 0, 1) ** 1.6;

function hall(p) {
  S(p, 0, 0, 639, 359, (x, y) => {
    const panel = (x % 64 === 0) || (y % 48 === 0);
    const n = noise2(x * 0.05, y * 0.05, 3);
    return dstep(WALL, 0.18 + ambAt(x, y) * 0.55 + n * 0.12 - (panel ? 0.08 : 0) + y / 1600, x, y, 0.7);
  });
  // the ceiling band with the shafts cut into it
  S(p, 0, 0, 639, SHAFT_Y, (x, y) => dstep(STEEL, 0.25 + (y > SHAFT_Y - 4 ? 0.2 : 0) + ((x >> 3) % 2 ? 0.03 : 0), x, y));
  for (const [cx, w] of SHAFTS) {
    S(p, cx - w / 2, 0, cx + w / 2, SHAFT_Y, (x, y) => {
      // looking up a shaft: side walls converging into a bright core where the light comes down; ribs across
      const e = Math.abs(x - cx) / (w / 2), core = clamp(1 - e * 1.6, 0, 1);
      if (e > 0.55 + (y / SHAFT_Y) * 0.3) return dstep(STEEL, 0.15 + (y % 10 === 0 ? 0.2 : 0) + core * 0.2, x, y);
      return dstep(CY, 0.1 + core * 0.55 + (y / SHAFT_Y) * 0.15 + (y % 10 === 0 ? -0.1 : 0), x, y);
    });
    p.glow(cx, SHAFT_Y, w, CY[3], 0.3);
  }
  // the hazard band over the shafts: EXPORT: APOGEE, repeated
  S(p, 0, SHAFT_Y, 639, SHAFT_Y + 20, (x, y) => (y < SHAFT_Y + 2 || y > SHAFT_Y + 17) ? (((x + y) >> 3) % 2 ? HAZ[3] : STEEL[1]) : dstep(HAZ, 0.6 + ambAt(x, y) * 0.3, x, y));
  for (const [cx] of SHAFTS) p.text("EXPORT: APOGEE", cx, SHAFT_Y + 4, STEEL[0], { font: "big", scale: 1, align: "center" });
}

function belts(p) {
  // six conveyors climb from the hall floor (off the bottom) to the shafts, parcels on each
  const runs = [[-40, 300, 0], [120, 330, 0], [250, 330, 1], [380, 330, 1], [520, 330, 2], [680, 300, 2]];
  const boxes = [];
  runs.forEach(([x0, y0, si], i) => {
    const [cx] = SHAFTS[si], x1 = cx + (i % 2 ? 14 : -14), y1 = SHAFT_Y + 20;
    const len = Math.hypot(x1 - x0, y1 - y0), nx = (x1 - x0) / len, ny = (y1 - y0) / len;
    for (let s = 0; s < len; s++) {
      const bx = x0 + nx * s, by = y0 + ny * s, wide = 6 + (1 - s / len) * 8;
      for (let t = -wide; t <= wide; t++) {
        const x = Math.round(bx - ny * t), y = Math.round(by + nx * t);
        const edge = Math.abs(t) > wide - 2;
        p.px(x, y, edge ? dstep(STEEL, 0.4 + ambAt(x, y) * 0.6, x, y) : dstep(BELT, 0.3 + ambAt(x, y) * 0.5 + ((s | 0) % 6 === 0 ? 0.15 : 0), x, y));
      }
      // legs under the belt
      if ((s | 0) % 70 === 35 && by < 340) p.line(Math.round(bx), Math.round(by + wide), Math.round(bx), 360, STEEL[2]);
      // parcels riding up, smaller as they climb
      if ((s | 0) % 34 === (i * 7) % 34 && s > 10 && s < len - 10) {
        const sz = Math.round(5 + (1 - s / len) * 10), x = Math.round(bx - sz / 2), y = Math.round(by - wide * 0.4 - sz);
        boxes.push([x, y, sz]);
      }
      // an arrow chevron painted on the belt frame: UP
      if ((s | 0) % 50 === 25) { const x = Math.round(bx + ny * (wide + 3)), y = Math.round(by - nx * (wide + 3)); p.px(x, y, HAZ[3]); p.px(x - 1, y + 1, HAZ[3]); p.px(x + 1, y + 1, HAZ[3]); }
    }
  });
  drawBoxes(p, boxes);
}

function drawBoxes(p, boxes) {
  for (const [x, y, sz] of boxes) {
    p.rect(x, y, sz, sz, dstep(BOX, 0.55 + ambAt(x, y) * 0.5, x, y)); p.rect(x + sz - 1, y, 1, sz, BOX[1]);
    p.rect(x, y, sz, 1, BOX[4]); p.rect(x + (sz >> 1), y, 1, sz, BOX[1]);
  }
}

function cables(p) {
  // bundles climbing the walls into the ceiling, cyan current running up
  for (const bx of [24, 40, 600, 614]) {
    for (let y = 0; y < 360; y++) {
      for (let k = 0; k < 6; k++) p.px(bx + k, y, dstep(STEEL, 0.2 + (k === 1 ? 0.2 : 0) + ambAt(bx, y) * 0.4, bx + k, y));
      if ((y + bx * 3) % 26 < 3) { p.px(bx + 2, y, CY[5]); p.px(bx + 3, y, CY[4]); }
    }
  }
}

function lamps(p) {
  for (const [x, y] of LAMPS) {
    p.line(x, SHAFT_Y + 20, x, y - 6, STEEL[1]);
    p.rect(x - 8, y - 6, 16, 4, STEEL[3]); p.rect(x - 6, y - 2, 12, 2, AMB[4]);
    p.glow(x, y, 70, AMB[2], 0.3);
  }
  // steam drifting across the middle
  S(p, 0, 170, 639, 250, (x, y) => {
    const n = noise2(x * 0.012, y * 0.04, 17);
    if (n > 0.58 && (x + y) % 2 === 0) return dstep(WALL, 0.55 + ambAt(x, y) * 0.4, x, y);
  });
}

function gallery(p) {
  // the gallery floor grating and its rail, the red terminal on its post
  S(p, 0, 300, 639, 359, (x, y) => dstep(STEEL, 0.2 + ((x % 6 === 0) || (y % 6 === 0) ? -0.1 : 0.08) + redAt(x, y) * 0.4 + ambAt(x, y) * 0.2, x, y));
  for (let x = 0; x < 640; x++) {
    p.px(x, 268, dstep(STEEL, 0.55 + redAt(x, 268) * 0.5, x, 268)); p.px(x, 269, STEEL[2]);
    p.px(x, 284, STEEL[3]);
  }
  for (let x = 10; x < 640; x += 60) p.rect(x, 268, 3, 34, STEEL[2]);
  // the terminal
  const [tx, ty] = TERM;
  p.rect(tx - 2, ty + 22, 4, 40, STEEL[2]);
  p.rect(tx - 48, ty - 26, 96, 50, STEEL[2]); p.rect(tx - 48, ty - 26, 96, 1, STEEL[5]);
  p.rect(tx - 44, ty - 22, 88, 42, RED[0]);
  for (let y = ty - 22; y < ty + 20; y += 2) p.line(tx - 44, y, tx + 43, y, RED[1]);
  p.text("LOCAL", tx - 38, ty - 16, RED[3], { font: "mini", scale: 1 });
  p.text("ALLOCATION:", tx - 38, ty - 8, RED[3], { font: "mini", scale: 1 });
  p.text("0.0%", tx - 38, ty + 2, RED[4], { font: "big", scale: 2 });
  p.glow(tx, ty, 80, RED[3], 0.3);
}

function leo(p, cx, feet, H) {
  // Leo from behind at the rail, head tipped up to the shafts. One mask; the red terminal on his right rims him,
  // the lamps light the top of his hair and shoulders.
  const top = feet - H, u = H / 84;
  const part = (x, y) => {
    const dy = (y - top) / u, dx = (x - cx) / u;
    const hx = dx / 8.5, hy = (dy - 9) / 9;
    if (hx * hx + hy * hy <= 1) return "hair";
    if (dy >= 16 && dy < 22 && Math.abs(dx) <= 7) return "hood";
    if (dy >= 20 && dy < 56) {
      let w = 14 - (dy - 20) * 0.1; if (dy < 25) w -= (25 - dy) * 1.3;
      const ax = Math.abs(dx);
      if (ax <= w) return ax < w - 3 && dy > 23 && dy < 53 ? (dy >= 39 && dy < 42 ? "band" : "vest") : "hood";
      const arm = Math.sign(dx) * (16 + (dy - 23) * 0.12);
      if (dy >= 23 && dy < 44 && Math.abs(dx - arm) <= 2.5) return "hood";     // forearms up to the rail
    }
    if (dy >= 56 && y < feet - 5 * u && Math.abs(dx) <= 10 && Math.abs(dx) >= 1) return "leg";
    if (y >= feet - 5 * u && y < feet && Math.abs(dx) <= 11 && Math.abs(dx) >= 1) return "boot";
    return null;
  };
  const RAMP = { hair: HAIR, hood: HOOD, vest: VEST, band: R("#4a525e", "#8a94a4", "#d8e2f0"), leg: HOOD, boot: HAIR };
  const BASE = { hair: 0.4, hood: 0.32, vest: 0.42, band: 0.4, leg: 0.28, boot: 0.35 };
  S(p, cx - 24 * u, top - 4, cx + 24 * u, feet, (x, y) => {
    const k = part(x, y);
    if (!k) return;
    const rimR = x > cx && !part(x + 1, y) && !part(x + 3, y) && redAt(x, y) > 0.05;
    if (rimR) return dstep(RED, 0.5 + redAt(x, y), x, y);
    let v = BASE[k] + ambAt(x, y) * 0.35 + (!part(x, y - 1) ? 0.2 : 0) - (x < cx - 6 * u ? 0.06 : 0);
    if (k === "hair") v += noise2(x * 0.5, y * 0.3, 30) * 0.25 - 0.1;
    if (k === "vest" && Math.abs(x - cx) < 1) v -= 0.25;
    return dstep(RAMP[k], v, x, y);
  });
  for (let k = 0; k < 8; k++) {
    const sx = cx + (-8 + k * 2.3) * u, len = (2 + h(k, 41) * 4) * u, lean = k < 4 ? -0.5 : 0.5;
    for (let j = 0; j < len; j++) p.px(Math.round(sx + lean * j), Math.round(top + 1 - j), j >= len - 1 ? HAIR[3] : HAIR[2]);
  }
}

export function draw(p) {
  p.place(0, -20);              // the player's black bars cover 44 px top and bottom: keep the story inside
  hall(p);
  cables(p);
  belts(p);
  lamps(p);
  gallery(p);
  leo(p, 250, 336, 84);
}
