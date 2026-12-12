// The cargo rocket standing in the launch shaft of THE CONSTANT (level 5), 70 px across: a painted fairing, a dark
// ribbed interstage with hazard chevrons, a foam-insulated oxidiser tank sweating frost, a scorched engine section
// and swept fins. Lit by floodlights from the upper left and by the exhaust glow from below; the red beacons rim
// its right edge. It lives: a strobe on the nose, nav lights, status LEDs, vapour venting from the umbilical ports,
// frost flaking off the tank, the underglow breathing. Origin: the middle of its base, on the deck.
import { fit, cycle, fly, noise2, clamp, TAU, hex } from "../../core/index.js";

export const meta = {
  name: "Cargo rocket",
  desc: "A cargo rocket standing on its mount: shaded hull, seams and rivets, frosted foam tank, hazard band, scorched skirt; strobe, nav lights and LEDs blink, vapour vents from its ports, frost flakes fall.",
  tags: ["prop", "rocket", "scifi", "industrial", "loop"],
  size: [200, 300],
  origin: [100, 292],
  duration: 2,
  loop: true,
  fps: 12,
  bg: "dark",
  options: { palette: [hex("#140f12"), hex("#221a1e"), hex("#33282a"), hex("#4a3c3c"), hex("#64544f"), hex("#806d63"), hex("#a08a7a"), hex("#c4ae98")], seed: 5 },
};

const R = 35;                      // hull radius in px
const TOP = -250, NOSE = -292;     // the hull's top and the nose tip
const IS0 = -185, IS1 = -161;      // interstage
const TK0 = -161, TK1 = -62;       // the foam tank
const SK = -14;                    // the skirt starts
const PORTS = [[-1, -200], [1, -153], [-1, -95]];

const PAINT = [hex("#3a3638"), hex("#5a5456"), hex("#7c7674"), hex("#a29c96"), hex("#c8c2ba"), hex("#e6e0d6")].map(hex);          // the fairing's white
const FOAM = [hex("#3a1c10"), hex("#5a2e18"), hex("#7c4424"), hex("#9c5a30"), hex("#bc7440"), hex("#d89258")].map(hex);            // insulation foam
const FROST = [hex("#6a7c90"), hex("#9cb0c4"), hex("#cadae8"), hex("#eef6ff")].map(hex);
const RED = [hex("#4a1014"), hex("#8a1c22"), hex("#c8323a"), hex("#ff5a5a")].map(hex);
const HAZ = [hex("#2a2010"), hex("#c89a20"), hex("#f0c83a")].map(hex);

// how lit a point of the cylinder is: floods from the upper left, a warm bounce from the exhaust below
function lit(x, y) {
  const nx = clamp(x / R, -1, 1), nz = Math.sqrt(1 - nx * nx);
  const key = clamp(-nx * 0.62 + nz * 0.7, 0, 1);
  const low = clamp((y + 120) / 120, 0, 1);
  return clamp(0.12 + key * 0.78 + low * 0.12 * nz, 0, 1);
}
const step = (ramp, v) => ramp[clamp(Math.floor(v * ramp.length), 0, ramp.length - 1)];
const h = (a, b) => { const s = Math.sin(a * 127.1 + b * 311.7) * 43758.5453; return s - Math.floor(s); };

function hull(p, M) {
  // the body from the top of the fairing to the skirt
  p.shade(-R, TOP, R - 1, SK - 1, (x, y) => {
    const v = lit(x + 0.5, y);
    if (y < IS0) {                                    // fairing: white paint, panel seams every 14 px
      let c = step(PAINT, v);
      if (Math.abs(((x + 70) % 14) - 0) < 1 && y > TOP + 4) c = step(PAINT, v - 0.25);
      return c;
    }
    if (y < IS1) {                                    // interstage: dark ribs
      const rib = ((y - IS0) % 6) < 2;
      return step(M, v * (rib ? 0.75 : 0.55));
    }
    if (y < TK1) {                                    // foam tank, sweating frost
      const n = noise2(x * 0.09, y * 0.05, 3) * 0.6 + noise2(x * 0.3, y * 0.2, 9) * 0.4;
      const fz = (y - TK0) / (TK1 - TK0);
      if (n > 0.74 - fz * 0.24) return step(FROST, v * 0.9 + 0.1);
      let c = step(FOAM, v);
      if (noise2(x * 0.5, y * 0.7, 21) > 0.78) c = step(FOAM, v - 0.18);      // foam's pitted grain
      return c;
    }
    // engine section: bare metal, soot climbing from the bottom
    const soot = clamp((y - (SK - 34)) / 34, 0, 1) * (0.6 + 0.4 * noise2(x * 0.2, y * 0.1, 4));
    return step(M, v * (1 - soot * 0.7));
  });
  // ring seams with a row of rivets above each; the panel seams on the metal
  for (const y of [IS0, IS1, TK0 + 20, TK0 + 41, TK0 + 62, TK0 + 83, TK1, TK1 + 24]) {
    for (let x = -R; x < R; x++) {
      const v = lit(x + 0.5, y);
      p.px(x, y, y >= IS0 && y <= IS1 ? M[0] : step(M, v * 0.35));
      if (x % 4 === 0 && x > -R + 1 && x < R - 2) p.px(x, y - 2, step(M, v + 0.18));
    }
  }
  for (let y = TK1 + 1; y < SK; y++) for (const sx of [-21, 0, 21]) { const v = lit(sx + 0.5, y); p.px(sx, y, step(M, v * 0.45)); }
  // hazard chevrons round the interstage
  for (let y = IS0 + 8; y < IS0 + 16; y++) for (let x = -R; x < R; x++) {
    const v = lit(x + 0.5, y), on = (((x + y) % 10) + 10) % 10 < 5;
    p.px(x, y, on ? (v > 0.5 ? HAZ[2] : HAZ[1]) : HAZ[0]);
  }
  // weathering: streaks running down from the seams and the ports
  for (let i = 0; i < 46; i++) {
    const x = Math.floor(-R + 2 + h(i, 1) * (2 * R - 4)), y0 = [IS1, TK0 + 41, TK0 + 83, TK1, TK1 + 24][i % 5] + 1;
    const len = 4 + Math.floor(h(i, 2) * 18);
    for (let y = y0; y < Math.min(SK, y0 + len); y++) {
      const v = lit(x + 0.5, y);
      if (h(i, y) > 0.2) p.px(x, y, y < TK1 ? step(FOAM, v - 0.22) : step(M, v * 0.55));
    }
  }
  // the name down the tank, red stencil, worn
  const name = "APOGEE";
  for (let k = 0; k < name.length; k++) {
    const y = TK0 + 6 + k * 16;
    p.text(name[k], 10, y, RED[2], { font: "big", scale: 2, shadow: FOAM[0] });
  }
  for (let i = 0; i < 12; i++) { const x = 10 + Math.floor(h(i, 7) * 10), y = TK0 + 6 + Math.floor(h(i, 8) * 94); if (p.get(x, y) === RED[2]) p.px(x, y, step(FOAM, lit(x, y))); }
  // corporate mark on the fairing: a ring with an arrow climbing out of it
  p.ring(-12, -222, 8, 2, RED[2]);
  p.rect(-13, -236, 2, 16, RED[2]);
  p.tri(-16, -232, -12, -239, -8, -232, RED[2]);
  p.text("CARGO 07", -26, -206, step(PAINT, 0.15), { font: "mini" });
  // an access hatch on the engine section, its handle, a status panel
  p.rect(-26, -54, 14, 20, step(M, 0.42)); p.rect(-25, -53, 12, 18, step(M, 0.58));
  p.rect(-25, -53, 12, 1, step(M, 0.78)); p.rect(-24, -45, 3, 2, M[1]);
  p.rect(14, -52, 10, 13, M[1]); p.rect(15, -51, 8, 11, M[0]);
  // the umbilical ports: bolted plates where the arms plug in
  for (const [s, y] of PORTS) {
    const x0 = s < 0 ? -R : R - 6;
    p.rect(x0, y - 5, 6, 10, step(M, 0.3)); p.rect(x0 + 1, y - 4, 4, 8, step(M, 0.5));
    for (const [bx, by] of [[1, -4], [4, -4], [1, 3], [4, 3]]) p.px(x0 + bx, y + by, step(M, 0.85));
  }
  // the nose: an ogive in the fairing's paint, a darker tip
  p.shade(-R, NOSE, R - 1, TOP - 1, (x, y) => {
    const u = (TOP - y) / (TOP - NOSE), half = R * Math.sqrt(Math.max(0, 1 - u * u * 0.92)) * (1 - u * 0.25);
    if (Math.abs(x + 0.5) > half) return;
    const v = lit(((x + 0.5) / half) * R, y);
    return u > 0.86 ? step(M, v * 0.6) : step(PAINT, v);
  });
  // the skirt flaring to the mount, three nozzle bells inside it
  p.shade(-R - 4, SK, R + 3, -1, (x, y) => {
    const u = (y - SK) / -SK, half = R + u * 4;
    if (Math.abs(x + 0.5) > half) return;
    return step(M, lit(((x + 0.5) / half) * R, y) * 0.5);
  });
  for (const nx of [-18, 0, 18]) { p.rect(nx - 6, -6, 12, 5, M[0]); p.rect(nx - 5, -5, 10, 1, hex("#8a3a18")); }
  // swept fins either side, a lit leading edge, scorched trailing edge
  for (const s of [-1, 1]) {
    const pts = [[s * R, -74], [s * R, -6], [s * 63, 0], [s * 63, -20]];
    p.poly(pts, s < 0 ? step(M, 0.62) : step(M, 0.3));
    p.line(s * R, -74, s * 63, -20, s < 0 ? step(M, 0.86) : step(M, 0.45));
    p.line(s * (R + 6), -10, s * 60, -3, M[1]);
  }
  // the rim of beacon red down the right edge
  for (let y = TOP + 4; y < SK; y++) if ((y & 7) < 6) p.blend(R - 1, y, RED[2], 0.35);
}

export function drawBack(p, t, o) {
  const M = fit(o.palette, 8);
  // the exhaust's light breathing up from under the deck
  const br = 0.75 + 0.25 * Math.sin((t / meta.duration) * TAU);
  p.glow(0, 4, 70, hex("#ff6a20"), 0.22 * br);
  hull(p, M);
}

export function draw(p, t, o) {
  const D = meta.duration, ph = t / D, S = o.seed;
  // frost flaking off the tank, drifting down past the engine section
  cycle(t, D, 14, S, 1.6, (age, life, r) => {
    const x0 = r.range(-R + 2, R - 2), [x, y] = fly(x0, r.range(TK0 + 10, TK1), r.range(-4, 4), r.range(6, 14), age, 30, 1.2);
    if (y < -2) p.dot(x, y, FROST[3], 0.9 * (1 - age / life));
  });
  // vapour venting sideways from the ports: puffs that swell, slow and thin
  for (const [s, y] of PORTS) {
    // the jet: a short bright hiss right at the port
    for (let i = 0; i < 6; i++) p.blend(s * (R + 1 + i), y + ((i + Math.floor(ph * 24)) % 3) - 1, FROST[3], 0.7 - i * 0.1);
    cycle(t, D, 12, S + y, 1.3, (age, life, r) => {
      const k = age / life, [x, yy] = fly(s * (R + 3), y + r.range(-1, 1), s * r.range(26, 46), r.range(-10, -3), age, -8, 2.6);
      const rad = 1.5 + 9 * Math.pow(k, 0.7), a = 0.5 * Math.pow(1 - k, 1.3) * Math.min(1, age / 0.06);
      p.disc(x, yy, rad, FROST[1], (d) => a * (1 - d * d));
      if (k < 0.4) p.disc(x - s * rad * 0.2, yy - rad * 0.3, rad * 0.5, FROST[3], (d) => a * 0.8 * (1 - d * d));
    });
  }
  // embers and heat lifting off the mount, glowing and cooling as they rise
  cycle(t, D, 16, S + 77, (g) => g.range(1.0, 1.8), (age, life, r) => {
    const k = age / life, x = r.range(-40, 40) + Math.sin(age * 3 + r.range(0, 6)) * 3, y = -1 - age * r.range(14, 28);
    const c = k < 0.3 ? hex("#ffd090") : k < 0.7 ? hex("#ff8a3a") : hex("#a8401a");
    p.dot(x, y, c, 1 - k * 0.6); if (k < 0.4) p.light(x, y, hex("#ff8a3a"), 0.35);
  });
  // a strobe on the nose
  if (ph < 0.06 || (ph > 0.12 && ph < 0.16)) { p.px(0, NOSE + 1, hex("#ffffff")); p.glow(0, NOSE + 1, 14, hex("#e8f4ff"), 0.7); }
  // nav lights at the interstage: red on the left, green on the right, taking turns
  const left = ph < 0.5;
  p.rect(-R - 1, IS1 - 4, 2, 2, left ? RED[3] : RED[0]); if (left) p.glow(-R, IS1 - 3, 8, RED[3], 0.5);
  p.rect(R - 1, IS1 - 4, 2, 2, left ? hex(hex("#1a4a2a")) : hex(hex("#6aff9a"))); if (!left) p.glow(R, IS1 - 3, 8, hex("#6aff9a"), 0.5);
  // the status panel's LEDs scanning
  for (let i = 0; i < 4; i++) {
    const on = Math.floor(ph * 8 + i * 2) % 4 === 0;
    p.px(16 + i * 2, -48, on ? hex(hex("#6aff9a")) : hex(hex("#1a3a22"))); p.px(16 + i * 2, -44, i === Math.floor(ph * 4) ? hex(hex("#ffb03a")) : hex(hex("#3a2a10")));
  }
}
