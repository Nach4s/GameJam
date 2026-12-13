// THE CONSTANT, cutscene 5 "Previous Iteration". Inside the rocket's cabin, in red emergency light. A cracked
// windscreen looks out on the launch shaft; in the glass, faint, Leo's own reflection looks back. Below, the
// instrument panel; under its lip, where a torch beam falls, words scratched into bare metal: DON'T TRUST THE
// SLATE. YOU ALREADY FIXED THIS SILO TWICE. - LEO. 640x360, one still.
import { noise2, clamp, hex } from "../../core/index.js";

export const meta = {
  name: "Cutscene 5: Previous Iteration",
  desc: "A rocket cabin in red light: a cracked windscreen with Leo's reflection, and a warning scratched under the panel in his own name.",
  tags: ["cutscene", "background", "interior", "still"],
  size: [640, 360],
  origin: [0, 0],
  duration: 1,
  loop: true,
  fps: 1,
  bg: "dark",
  options: { seed: 31 },
};

const R = (...a) => a.map(hex);
const HULL = R("#060406", "#0e080a", "#180c10", "#241216", "#321a1e", "#442428", "#583034");
const PANEL = R("#050506", "#0b0b0e", "#131318", "#1c1c23", "#272730", "#34343f", "#454552");
const OUT = R("#020306", "#05070c", "#0a0e16", "#101622", "#18202e");
const REDL = R("#3a0a0e", "#7a1820", "#c8323a", "#ff6a5a", "#ffb0a0");
const CY = R("#0a2a34", "#145060", "#22808e", "#3aa8c0", "#8ae8f8");
const GRN = R("#06140a", "#0e3018", "#1e6a30", "#4ac060");
const AMB = R("#2a1606", "#7a4810", "#e0a040", "#ffd890");
const SCR = R("#2a2a30", "#5a5a64", "#9a9aa6", "#d8d8e0", "#ffffff");
const VEST = R("#2a1a04", "#6a4408", "#b07a10", "#e8a818");

const B4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const bay = (x, y) => (B4[((y & 3) << 2) | (x & 3)] + 0.5) / 16 - 0.5;
const dstep = (ramp, v, x, y, d = 0.5) => ramp[clamp(Math.floor(v * ramp.length + bay(x | 0, y | 0) * d), 0, ramp.length - 1)];
const h = (a, b = 0, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
const S = (p, x0, y0, x1, y1, fn) => p.shade(x0, y0, x1, y1, (x, y, o) => fn(Math.floor(x), Math.floor(y), o));

const EM = [40, 20];                         // the emergency lamp, top left
const redAt = (x, y) => clamp(1 - Math.hypot(x - EM[0], y - EM[1]) / 520, 0, 1) ** 1.2;
// the windscreen: a trapezoid, wide at the bottom
const WT = 34, WB = 180, inGlass = (x, y) => y > WT && y < WB && Math.abs(x - 320) < 150 + (y - WT) * 0.5;
const PANEL_TOP = 196, LIP = 278;
const TORCH = [520, 360];                    // the torch beam comes up from the lower right onto the scratches
const beamAt = (x, y) => { const d = Math.hypot((x - 300) / 1.7, (y - 318)); return clamp(1 - d / 110, 0, 1) ** 1.3; };

function cabin(p) {
  S(p, 0, 0, 639, 359, (x, y) => {
    const rib = (x % 80 < 3) || (y % 60 < 2);
    return dstep(HULL, 0.25 + redAt(x, y) * 0.5 - (rib ? 0.1 : 0) + noise2(x * 0.06, y * 0.06, 2) * 0.08, x, y);
  });
  // the emergency lamp, caged
  p.rect(EM[0] - 14, EM[1] - 8, 28, 16, REDL[3]); p.rect(EM[0] - 14, EM[1] - 8, 28, 2, REDL[4]); for (let x = EM[0] - 10; x < EM[0] + 10; x += 4) p.rect(x, EM[1] - 6, 1, 12, HULL[1]);
  p.glow(EM[0], EM[1], 90, REDL[2], 0.35);
}

function windscreen(p) {
  // outside: the dark launch shaft, gantry lines, red beacons down its wall
  S(p, 0, WT, 639, WB, (x, y) => {
    if (!inGlass(x, y)) return;
    const wall = (x % 46 === 0) || ((y + (x >> 2)) % 38 === 0);
    return dstep(OUT, 0.3 + (y - WT) / 400 + (wall ? 0.15 : 0) + noise2(x * 0.03, y * 0.03, 5) * 0.1, x, y, 0.8);
  });
  for (const [x, y] of [[200, 70], [440, 60], [260, 150], [400, 140]]) { p.px(x, y, REDL[3]); p.glow(x, y, 8, REDL[2], 0.4); }
  // the reflection: Leo's head and shoulders, ghost-pale in the glass, the vest a dull smear
  S(p, 240, 60, 400, WB, (x, y) => {
    if (!inGlass(x, y)) return;
    const hx = (x - 320) / 24, hy = (y - 128) / 26;
    const head = hx * hx + hy * hy <= 1;
    const sh = y > 152 && Math.abs(x - 320) < 32 + (y - 152) * 1.4;
    if (!head && !sh) return;
    const edge = head ? hx * hx + hy * hy > 0.8 : Math.abs(x - 320) > 28 + (y - 152) * 1.4;
    // a ghost: a thin pale edge, the inside only a sparse dither over the dark shaft
    if (edge) return (x + y) % 3 === 0 ? undefined : CY[head ? 2 : 1];
    if (((x & 3) + (y & 3) * 2) % 5 !== 0) return;
    if (sh && y > 166 && Math.abs(x - 320) < 24) return VEST[1];
    return OUT[4];
  });
  // the spiky hair breaks the head's outline; the eyes are two dim points looking straight back
  for (let k = 0; k < 9; k++) { const sx = 298 + k * 5.5, len = 4 + ((h(k, 40) * 6) | 0); for (let j = 0; j < len; j++) if (j % 2 === 0) p.px(Math.round(sx + (k < 4 ? -0.6 : 0.6) * j), 104 - j, CY[2]); }
  p.rect(310, 126, 3, 1, CY[2]); p.rect(327, 126, 3, 1, CY[2]);
  // the crack: from an impact point, rays and a ring
  const ix = 372, iy = 112;
  for (let r = 0; r < 9; r++) {
    let x = ix, y = iy, a = r / 9 * Math.PI * 2 + h(r, 1) * 0.5;
    const len = 30 + h(r, 2) * 90;
    for (let s = 0; s < len; s++) {
      a += (h(r, s, 3) - 0.5) * 0.25; x += Math.cos(a); y += Math.sin(a);
      if (!inGlass(x, y)) break;
      p.px(Math.round(x), Math.round(y), SCR[s < 10 ? 3 : 2]);
    }
  }
  for (let k = 0; k < 40; k++) { const a = k / 40 * Math.PI * 2; p.px(Math.round(ix + Math.cos(a) * 9), Math.round(iy + Math.sin(a) * 7), SCR[2]); }
  p.rect(ix - 1, iy - 1, 3, 3, SCR[4]);
  // the frame round the glass
  for (let y = WT - 4; y < WB + 6; y++) {
    const half = 150 + (y - WT) * 0.5;
    for (const s of [-1, 1]) for (let k = 0; k < 7; k++) p.px(Math.round(320 + s * (half + k)), y, dstep(PANEL, 0.3 + (k === 0 ? 0.25 : 0) + redAt(320 + s * half, y) * 0.3, 0, y));
  }
  for (let x = 160; x < 480; x++) for (let k = 0; k < 5; k++) p.px(x, WT - 5 + k, dstep(PANEL, 0.35 + (k === 4 ? 0.2 : 0), x, k));
}

function panel(p) {
  S(p, 0, PANEL_TOP, 639, LIP, (x, y) => {
    const v = 0.3 + (y < PANEL_TOP + 3 ? 0.3 : 0) + redAt(x, y) * 0.35 + ((x % 90 === 0) ? -0.15 : 0);
    return dstep(PANEL, v, x, y);
  });
  // gauges, switches, little screens
  for (const [gx, gy, r] of [[90, 232, 18], [150, 238, 14], [490, 232, 18], [550, 238, 14]]) {
    S(p, gx - r, gy - r, gx + r, gy + r, (x, y) => { const d = Math.hypot(x - gx, y - gy); if (d > r) return; return d > r - 2 ? PANEL[5] : dstep(PANEL, 0.12, x, y); });
    const a = -2.4 + h(gx, 4) * 1.5; p.line(gx, gy, Math.round(gx + Math.cos(a) * (r - 4)), Math.round(gy + Math.sin(a) * (r - 4)), REDL[3]);
    for (let k = 0; k < 7; k++) { const t = -3.6 + k * 0.6; p.px(Math.round(gx + Math.cos(t) * (r - 3)), Math.round(gy + Math.sin(t) * (r - 3)), SCR[2]); }
  }
  for (let i = 0; i < 14; i++) {
    const x = 210 + i * 16, y = 214;
    p.rect(x, y, 6, 10, PANEL[1]); p.rect(x + 1, y + (h(i, 7) > 0.5 ? 1 : 5), 4, 4, PANEL[5]);
    p.px(x + 2, y + 14, h(i, 8) > 0.6 ? GRN[3] : h(i, 8) > 0.3 ? AMB[2] : REDL[2]);
  }
  p.rect(236, 244, 70, 24, GRN[0]); p.text("THRUST 0", 242, 250, GRN[3], { font: "mini" }); p.text("FUEL 31", 242, 258, GRN[2], { font: "mini" });
  p.rect(334, 244, 70, 24, AMB[0]); p.text("SLATE OK", 340, 250, AMB[2], { font: "mini" }); p.text("v4.2", 340, 258, AMB[1], { font: "mini" });
  // the lip of the panel: a dark shadow line, then bare metal underneath
  p.rect(0, LIP, 640, 3, PANEL[0]);
}

function scratches(p) {
  S(p, 0, LIP + 3, 639, 359, (x, y) => {
    const brushed = ((y * 7 + (x >> 3)) % 5 === 0) ? 0.06 : 0;
    return dstep(PANEL, 0.18 + beamAt(x, y) * 0.55 + redAt(x, y) * 0.2 + brushed, x, y);
  });
  // the words, scratched: each stroke a light gouge with a dark burr under it, slightly uneven
  const lines = ["DON'T TRUST THE SLATE.", "YOU ALREADY FIXED", "THIS SILO TWICE.", "- LEO"];
  lines.forEach((t, i) => {
    const x = 200 + (i === 3 ? 150 : i * 6), y = 288 + i * 15;
    p.text(t, x + 1, y + 1, PANEL[0], { font: "mini", scale: 2 });
    p.text(t, x, y, (gx, gy) => (h(gx, gy, i) > 0.15 ? SCR[3] : SCR[1]), { font: "mini", scale: 2 });
  });
  // stray scratch marks and an underline gouged twice
  p.line(198, 345, 330, 342, SCR[2]); p.line(200, 347, 328, 344, SCR[1]);
  for (let i = 0; i < 10; i++) { const x = 180 + h(i, 9) * 300, y = 286 + h(i, 10) * 64; p.line(Math.round(x), Math.round(y), Math.round(x + 6 + h(i, 11) * 10), Math.round(y + 1), SCR[1]); }
  // the torch's warm hot spot and a little dust in the beam
  p.glow(300, 318, 120, SCR[3], 0.12);
  for (let i = 0; i < 30; i++) { const t = h(i, 12), x = TORCH[0] - (TORCH[0] - 300) * t + (h(i, 13) - 0.5) * 60 * t, y = TORCH[1] - (TORCH[1] - 318) * t + (h(i, 14) - 0.5) * 30; p.blend(Math.round(x), Math.round(y), SCR[4], 0.35); }
}

export function draw(p) {
  p.place(0, -30);              // the player's black bars cover 44 px top and bottom: keep the story inside
  cabin(p);
  windscreen(p);
  panel(p);
  scratches(p);
}
