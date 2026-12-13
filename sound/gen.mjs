// Every sound of the game, synthesized from scratch (no samples, no third-party audio): original work of the team.
//   node sound/gen.mjs [--only name,name] [--no-music]
// Writes 16-bit WAVs at 48 kHz to godot/audio/{amb,sfx,music}/ and prints each file's loudness, true peak and DC.
// Targets: music -18 LUFS, ambience beds -24 / -30 LUFS, one-shots peak-normalized (their level is set in audio.gd);
// true peak never above -1 dBTP. Loops: ambience baked with a 1.5 s cross-fade; the music rendered three times
// over and the middle pass kept, so its reverb tails run into its own head.
import { mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import * as D from './dsp.mjs';

const { SR, buf, noise, pink, biquad, osc, env, decay, mul, add, fadeOut, reverb, bakeLoop, lufs, truePeak, dc, normalize, writeWav, rng } = D;
const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', 'godot', 'audio');
const args = process.argv.slice(2);
const ONLY = args.includes('--only') ? args[args.indexOf('--only') + 1].split(',') : null;
const NO_MUSIC = args.includes('--no-music');
const N = (s) => Math.round(s * SR);
const hz = (note) => { const m = /^([A-G])(#|b)?(-?\d)$/.exec(note); const k = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 }[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0); return 440 * Math.pow(2, (k + 12 * (Number(m[3]) + 1) - 69) / 12); };

const out = [];
function save(dir, name, ch, norm) {
  if (ONLY && !ONLY.includes(name)) return;
  normalize(ch, norm);
  mkdirSync(join(ROOT, dir), { recursive: true });
  const path = join(ROOT, dir, name + '.wav');
  writeWav(path, ch);
  const L = lufs(ch), T = truePeak(ch), d = Math.max(...dc(ch).map(Math.abs));
  out.push({ file: `${dir}/${name}.wav`, sec: (ch[0].length / SR).toFixed(2), ch: ch.length, lufs: L.toFixed(1), tp: T.toFixed(2), dc: d.toExponential(1) });
}
const sfx = (name, x, peak = -3) => save('sfx', name, [biquad(x, 'hp', 25)], { peakTarget: peak });   // 25 Hz high-pass: no DC

// ---------------------------------------------------------------- ambience

/** rain on a concrete floodplain: a hiss bed, dense patter, heavier drips, a far city rumble; gusts every 6 s */
function rain() {
  const T = 12, X = 1.5, n = N(T + X), r = rng(7);
  const ch = [0, 1].map((c) => {
    const hiss = biquad(biquad(pink(n, 100 + c), 'hp', 500), 'lp', 7000);
    const gust = (i) => 0.75 + 0.15 * Math.sin(2 * Math.PI * i / N(6) + c) + 0.1 * Math.sin(2 * Math.PI * i / N(4));
    for (let i = 0; i < n; i++) hiss[i] *= gust(i);
    const pat = new Float32Array(n), rr = rng(200 + c);
    for (let i = 0; i < n; i++) if (rr() < 320 / SR) { const a = 0.3 + 0.7 * rr(); for (let k = 0; k < 40 && i + k < n; k++) pat[i + k] += (rr() * 2 - 1) * a * Math.exp(-k / 9); }
    biquad(pat, 'bp', 3200, 0.7);
    const drips = new Float32Array(n);
    for (let i = 0; i < n; i++) if (r() < 2.2 / SR) {
      const f = 900 + 1600 * r(), len = N(0.09), d = osc(len, 'sine', (k) => f * (1 + 0.25 * Math.exp(-k / N(0.01))));
      mul(d, decay(len, 0.025)); add(drips, d, i, 0.25 + 0.3 * r());
    }
    const rumble = biquad(biquad(noise(n, 300 + c), 'lp', 90), 'lp', 140);
    mul(rumble, 6);
    const o = new Float32Array(n);
    add(o, hiss, 0, 1); add(o, pat, 0, 0.55); add(o, drips, 0, 0.6); add(o, rumble, 0, 0.5);
    return o;
  });
  return bakeLoop(ch, T, X);
}

/** the billboard's electrics: a 100 Hz buzz (50 Hz mains) with a little crackle */
function hum() {
  const T = 4, X = 1.5, n = N(T + X), r = rng(11);
  const b = biquad(osc(n, 'saw', 100), 'lp', 1400);
  add(b, osc(n, 'sine', 100), 0, 0.6);
  add(b, osc(n, 'sine', 200), 0, 0.25);
  const flick = new Float32Array(n);
  for (let i = 0; i < n; i++) if (r() < 6 / SR) { const len = N(0.012 + 0.02 * r()); const c = biquad(noise(len, 50 + i), 'hp', 2500); mul(c, decay(len, 0.004)); add(flick, c, i, 0.5 + r() * 0.5); }
  add(b, flick, 0, 0.6);
  return bakeLoop([b], T, X);
}

/** the corporate drone: four rotors beating against each other */
function drone() {
  const T = 4, X = 1.5, n = N(T + X);
  const o = new Float32Array(n);
  [[182, 0.0], [186, 0.3], [191, 0.6], [195, 0.1]].forEach(([f, p]) => add(o, osc(n, 'saw', f, p), 0, 0.25));
  biquad(o, 'bp', 520, 1.2);
  const air = biquad(noise(n, 77), 'bp', 1400, 0.8);
  for (let i = 0; i < n; i++) air[i] *= 0.5 + 0.5 * Math.sin(2 * Math.PI * 32 * i / SR);
  add(o, air, 0, 0.35);
  return bakeLoop([o], T, X);
}

// ---------------------------------------------------------------- sfx

function step(seed) {
  const r = rng(seed), n = N(0.22), o = new Float32Array(n);
  const heel = biquad(noise(n, seed), 'lp', 900 + 700 * r()); mul(heel, decay(n, 0.018 + 0.01 * r(), 0.001));
  const thump = osc(n, 'sine', (i) => (85 + 25 * r()) * (1 + 0.6 * Math.exp(-i / N(0.012)))); mul(thump, decay(n, 0.03));
  const splash = biquad(noise(n, seed + 9), 'hp', 2600 + 1500 * r()); mul(splash, decay(n, 0.04 + 0.03 * r(), 0.004));
  add(o, heel, 0, 1); add(o, thump, 0, 0.7); add(o, splash, N(0.008 + 0.01 * r()), 0.35 + 0.2 * r());
  return o;
}

function whoosh(len, f0, f1, seed, q = 1.4) {
  const n = N(len), x = noise(n, seed);
  biquad(x, 'bp', (i) => f0 * Math.pow(f1 / f0, i / n), q);
  mul(x, env(n, [[0, 0], [len * 0.35, 1], [len, 0]]));
  return x;
}

function jump() {
  const o = whoosh(0.22, 500, 1600, 31, 1.1);
  const scuff = biquad(noise(N(0.06), 32), 'bp', 1800, 0.8); mul(scuff, decay(scuff.length, 0.015));
  add(o, scuff, 0, 0.8);
  return o;
}

function land(heavy) {
  const n = N(heavy ? 0.5 : 0.32), o = new Float32Array(n);
  const body = osc(n, 'sine', (i) => (heavy ? 60 : 75) * (1 + 0.8 * Math.exp(-i / N(0.015)))); mul(body, decay(n, heavy ? 0.09 : 0.06));
  const knock = biquad(noise(n, heavy ? 41 : 42), 'lp', heavy ? 700 : 1100); mul(knock, decay(n, heavy ? 0.05 : 0.03, 0.001));
  const splash = biquad(noise(n, 43), 'hp', 2200); mul(splash, decay(n, heavy ? 0.14 : 0.08, 0.006));
  add(o, body, 0, 1); add(o, knock, 0, 0.9); add(o, splash, N(0.01), heavy ? 0.5 : 0.35);
  return o;
}

function grab() {
  const n = N(0.15), o = new Float32Array(n);
  const slap = biquad(noise(n, 51), 'bp', 1300, 0.9); mul(slap, decay(n, 0.012, 0.0008));
  const knock = osc(n, 'sine', 160); mul(knock, decay(n, 0.03));
  add(o, slap, 0, 1); add(o, knock, 0, 0.6);
  return o;
}

function rustle(seed) {
  const n = N(0.3), x = biquad(biquad(noise(n, seed), 'bp', 2200, 0.6), 'hp', 900);
  mul(x, env(n, [[0, 0], [0.05, 1], [0.1, 0.4], [0.16, 0.8], [0.3, 0]]));
  return x;
}

function mantle() {
  const n = N(0.55), o = new Float32Array(n);
  add(o, rustle(61), 0, 0.8);
  const push = biquad(noise(n, 62), 'lp', 1200); mul(push, env(n, [[0, 0], [0.2, 0.6], [0.4, 0.2], [0.55, 0]]));
  add(o, push, 0, 0.6);
  add(o, step(63), N(0.36), 0.9);
  return o;
}

function blip(notes, each, shape = 'sine', gap = 0) {
  const n = N(notes.length * (each + gap) + 0.15), o = new Float32Array(n);
  notes.forEach((f, k) => {
    const len = N(each + 0.12), t = osc(len, shape, f); add(t, osc(len, 'sine', f * 2), 0, 0.2);
    mul(t, env(len, [[0, 0], [0.003, 1], [each, 0.6], [each + 0.12, 0]]));
    add(o, t, N(k * (each + gap)), 1);
  });
  return o;
}

function press() {
  const o = blip([1760, 2637], 0.045, 'sine', 0.01);
  const click = biquad(noise(N(0.01), 71), 'hp', 3000); mul(click, decay(click.length, 0.002, 0.0003));
  add(o, click, 0, 0.6);
  biquad(o, 'lp', 7000);
  return o;
}

function launch() {
  const o = whoosh(0.45, 300, 2600, 81, 1.6);
  add(o, whoosh(0.3, 900, 3800, 82, 2.5), N(0.05), 0.4);
  return o;
}

/** success: a soft rising bell figure through the reverb (a corporate terminal that approves) */
function win() {
  const notes = ['E5', 'G#5', 'B5', 'E6'].map(hz), n = N(0.9), dry = new Float32Array(n);
  notes.forEach((f, k) => {
    const len = N(0.8), t = osc(len, 'sine', f); add(t, osc(len, 'sine', f * 2.76), 0, 0.12); add(t, osc(len, 'tri', f), 0, 0.2);
    mul(t, decay(len, 0.35, 0.004)); add(dry, t, N(k * 0.09), 0.5);
  });
  const [L, R] = reverb(dry, { room: 0.82, damp: 0.5, extra: 1.6 });
  const o = new Float32Array(L.length);
  add(o, dry, 0, 1); for (let i = 0; i < o.length; i++) o[i] += (L[i] + R[i]) * 0.5 * 0.9;
  return fadeOut(o, 0.3);
}

function fail() {
  const n = N(0.42), o = new Float32Array(n);
  for (const [at, f] of [[0, 220], [0.2, 196]]) {
    const len = N(0.16), t = osc(len, 'square', f); add(t, osc(len, 'square', f * 1.007), 0, 0.6);
    mul(t, env(len, [[0, 0], [0.005, 1], [0.13, 0.8], [0.16, 0]])); add(o, t, N(at), 1);
  }
  return biquad(o, 'lp', 1300);
}

function tick() {
  const n = N(0.03), x = biquad(noise(n, 91), 'bp', 3400, 2.2); mul(x, decay(n, 0.003, 0.0003));
  add(x, (() => { const t = osc(n, 'sine', 2400); mul(t, decay(n, 0.006)); return t; })(), 0, 0.5);
  return x;
}

function click() { const o = blip([1318, 1976], 0.022, 'tri', 0.004); return biquad(o, 'lp', 6000); }

function page() {
  const n = N(0.26), o = osc(n, 'sine', (i) => 700 * Math.pow(1.9, i / n));
  mul(o, env(n, [[0, 0], [0.01, 0.8], [0.18, 0.4], [0.26, 0]]));
  const fz = biquad(noise(n, 95), 'bp', 2500, 1.2); mul(fz, env(n, [[0, 0], [0.04, 0.5], [0.26, 0]]));
  add(o, fz, 0, 0.5);
  return o;
}

/** the barrier sinking into the floor: a low grind and a clunk at the end */
function wall() {
  const n = N(1.6), o = new Float32Array(n);
  const g = biquad(osc(n, 'saw', (i) => 52 + 6 * Math.sin(2 * Math.PI * 7 * i / SR)), 'lp', 380); mul(g, env(n, [[0, 0], [0.15, 0.8], [1.2, 0.7], [1.35, 0]]));
  const grit = biquad(noise(n, 99), 'bp', 900, 1.0);
  for (let i = 0; i < n; i++) grit[i] *= 0.4 + 0.6 * Math.abs(Math.sin(2 * Math.PI * 11 * i / SR));
  mul(grit, env(n, [[0, 0], [0.1, 0.5], [1.2, 0.5], [1.3, 0]]));
  add(o, g, 0, 1); add(o, grit, 0, 0.5);
  const clunk = land(true); add(o, clunk, N(1.25), 0.9);
  return o;
}

// ---------------------------------------------------------------- level ambience and machines (13.12)

/** stereo bed from a per-channel builder (c = 0, 1), baked to a T-second loop with a 1.5 s cross-fade */
function bed(T, build) { const X = 1.5, n = N(T + X); return bakeLoop([0, 1].map((c) => build(n, c)), T, X); }
function clink(o, at, f0, g) { const len = N(0.14); const d = osc(len, 'sine', f0); add(d, osc(len, 'sine', f0 * 2.76), 0, 0.4); mul(d, decay(len, 0.035)); add(o, d, at, g); }

/** wind over a scrapyard: gusting band-passed noise, a low rumble, chains that clink now and then, a crane's creak */
function yardwind() {
  return bed(10, (n, c) => {
    const r = rng(31 + c), o = new Float32Array(n);
    const g = (i) => 0.55 + 0.3 * Math.sin(2 * Math.PI * i / N(5) + c * 1.3) + 0.15 * Math.sin(2 * Math.PI * i / N(2.5) + 0.7);
    const w = biquad(pink(n, 400 + c), 'bp', (i) => 380 + 260 * g(i), 0.9);
    for (let i = 0; i < n; i++) w[i] *= g(i);
    add(o, w, 0, 1);
    const low = biquad(biquad(noise(n, 410 + c), 'lp', 70), 'lp', 110); mul(low, 5); add(o, low, 0, 0.6);
    for (let i = 0; i < n; i++) if (r() < 0.45 / SR) for (let k = 0; k < 3; k++) clink(o, i + N(0.07 * k + 0.03 * r()), 2200 + 1800 * r(), 0.1);
    if (c === 0) { const len = N(1.4); const cr = osc(len, 'saw', (k) => 70 + 25 * Math.sin(k / N(0.35))); biquad(cr, 'bp', 900, 3); mul(cr, env(len, [[0, 0], [0.3, 1], [1.1, 0.6], [1.4, 0]])); add(o, cr, N(3.2), 0.16); }
    return o;
  });
}

/** a sorting hall: belts rumbling, rollers clacking in a steady 0.42 s beat, an air hiss, a far motor whine */
function belts() {
  return bed(8.4, (n, c) => {
    const o = new Float32Array(n), r = rng(51 + c);
    const rum = biquad(noise(n, 520 + c), 'lp', 160); mul(rum, 3); add(o, rum, 0, 0.7);
    const whine = osc(n, 'saw', 220 + 3 * c); biquad(whine, 'bp', 660, 4); add(o, whine, 0, 0.05);
    add(o, osc(n, 'sine', 50), 0, 0.12);
    for (let t = 0.1 + 0.21 * c; t < 8.4 + 1.5; t += 0.42) {        // roller joints: a dull double clack
      for (const dt of [0, 0.045]) { const len = N(0.05); const k = biquad(noise(len, Math.floor(t * 1000) + c), 'bp', 1100 + 300 * r(), 2); mul(k, decay(len, 0.012)); add(o, k, N(t + dt), 0.35 + 0.15 * r()); }
    }
    const hiss = biquad(noise(n, 560 + c), 'hp', 3000); for (let i = 0; i < n; i++) hiss[i] *= 0.4 + 0.6 * Math.max(0, Math.sin(2 * Math.PI * i / N(4.2))); add(o, hiss, 0, 0.08);
    return o;
  });
}

/** a launch shaft: a deep cavern rumble, a vent breathing, metal ticking as it cools, one far clang */
function shaft() {
  return bed(12, (n, c) => {
    const o = new Float32Array(n), r = rng(71 + c);
    const rum = biquad(biquad(pink(n, 700 + c), 'lp', 90), 'lp', 120); mul(rum, 4); add(o, rum, 0, 1);
    const vent = biquad(noise(n, 720 + c), 'bp', 700, 0.7); for (let i = 0; i < n; i++) vent[i] *= 0.25 + 0.2 * Math.sin(2 * Math.PI * i / N(6) + c); add(o, vent, 0, 0.5);
    for (let i = 0; i < n; i++) if (r() < 1.2 / SR) { const len = N(0.03); const t = biquad(noise(len, i), 'bp', 3500, 3); mul(t, decay(len, 0.006)); add(o, t, i, 0.15); }
    if (c === 1) { const len = N(2.5); const cl = osc(len, 'sine', 180); add(cl, osc(len, 'sine', 497), 0, 0.5); add(cl, osc(len, 'sine', 1010), 0, 0.2); mul(cl, decay(len, 0.6)); const w = reverb(cl, { room: 0.92, damp: 0.5 }); add(o, w[0], N(5.5), 0.25); }
    return o;
  });
}

/** a station: life support air, a 60 Hz transformer, soft status chirps, a slow pump */
function station() {
  return bed(9, (n, c) => {
    const o = new Float32Array(n);
    const air = biquad(biquad(pink(n, 900 + c), 'lp', 2200), 'hp', 200); add(o, air, 0, 0.5);
    add(o, osc(n, 'sine', 60), 0, 0.12); add(o, osc(n, 'sine', 120), 0, 0.06);
    const pump = biquad(noise(n, 930 + c), 'lp', 300); for (let i = 0; i < n; i++) pump[i] *= 0.5 + 0.5 * Math.sin(2 * Math.PI * i / N(3)); add(o, pump, 0, 0.5);
    if (c === 0) for (const [t, f] of [[1.2, 1568], [1.32, 2093], [6.1, 1318]]) { const len = N(0.09); const b = osc(len, 'sine', f); mul(b, decay(len, 0.03)); add(o, b, N(t), 0.05); }
    return o;
  });
}

/** loops for machines, mono, peak-normalized; audio.gd loops them and sets their level from the sim */
function engine() {   // a rocket burning: roaring noise, a low throb, crackle
  const T = 3, X = 0.5, n = N(T + X);
  const o = biquad(biquad(pink(n, 1100), 'lp', 900), 'hp', 40); mul(o, 2);
  const th = osc(n, 'saw', 38); biquad(th, 'lp', 160); add(o, th, 0, 0.35);
  const cr = new Float32Array(n), r = rng(1101); for (let i = 0; i < n; i++) if (r() < 60 / SR) { const len = N(0.008); const k = noise(len, i); mul(k, decay(len, 0.002)); add(cr, k, i, 0.5 * r()); }
  biquad(cr, 'hp', 1500); add(o, cr, 0, 0.6);
  return bakeLoop([o], T, X)[0];
}
function slide() {    // a steel crate scraping: gritty band noise with a stick-slip judder
  const T = 2, X = 0.4, n = N(T + X);
  const o = biquad(noise(n, 1200), 'bp', 1400, 1.1);
  add(o, biquad(noise(n, 1201), 'bp', 380, 1.5), 0, 0.8);
  for (let i = 0; i < n; i++) o[i] *= 0.65 + 0.35 * Math.abs(Math.sin(2 * Math.PI * i / N(0.055)));
  return bakeLoop([o], T, X)[0];
}
function roll() {     // a cart on rails: wheel rumble and the rail joints every 0.3 s
  const T = 2.4, X = 0.4, n = N(T + X);
  const o = biquad(noise(n, 1300), 'lp', 240); mul(o, 2.5);
  for (let t = 0; t < T + X; t += 0.3) for (const dt of [0, 0.06]) { const len = N(0.04); const k = biquad(noise(len, Math.floor(t * 100)), 'bp', 900, 2); mul(k, decay(len, 0.01)); add(o, k, N(t + dt), 0.7); }
  return bakeLoop([o], T, X)[0];
}
/** one-shots */
function creak(seed) { // a loaded cable: a slow, rough, pitched groan
  const r = rng(seed), len = 0.7 + 0.3 * r(), n = N(len);
  const o = osc(n, 'saw', (k) => 55 + 20 * r() + 18 * Math.sin(k / N(0.12)));
  biquad(o, 'bp', 700 + 500 * r(), 2.5);
  for (let i = 0; i < n; i++) o[i] *= 0.6 + 0.4 * Math.abs(Math.sin(i / N(0.018)));
  mul(o, env(n, [[0, 0], [0.12, 1], [len * 0.7, 0.7], [len, 0]]));
  return o;
}
function snap() {     // a cable parting: a crack, a whip of steel, a ringing twang
  const o = whoosh(0.5, 4000, 300, 1401, 1.2);
  const crack = biquad(noise(N(0.04), 1402), 'hp', 1500); mul(crack, decay(N(0.04), 0.008)); add(o, crack, 0, 2);
  const tw = osc(N(1.2), 'saw', (k) => 140 * (1 - 0.3 * k / N(1.2))); biquad(tw, 'bp', 700, 3); mul(tw, decay(N(1.2), 0.3)); add(o, tw, N(0.02), 0.5);
  return o;
}
function thruster() { // an orbital burn: a short gas puff with a valve click
  const o = whoosh(0.5, 2200, 500, 1501, 0.9);
  const v = blip([880], 0.02, 'square'); add(o, v, 0, 0.3);
  return o;
}
function clang() {    // a counterweight hitting a lock: a heavy metal impact that rings
  const n = N(1.6), o = new Float32Array(n);
  const hit = biquad(noise(N(0.06), 1601), 'lp', 2500); mul(hit, decay(N(0.06), 0.015)); add(o, hit, 0, 1.5);
  for (const [f, g, t] of [[92, 1, 0.5], [233, 0.6, 0.35], [511, 0.4, 0.25], [1180, 0.25, 0.12]]) { const s = osc(n, 'sine', f); mul(s, decay(n, t)); add(o, s, 0, g); }
  return o;
}

// ---------------------------------------------------------------- music

/** "Overtime": a dark pad bed in D minor, 60 BPM, 8 bars, a sub, a quiet arpeggio of data, a long reverb */
function music() {
  const BPM = 60, beat = 60 / BPM, bars = 8, T = bars * 4 * beat;
  const chords = [['D3', 'F3', 'A3', 'E4'], ['Bb2', 'D3', 'F3', 'A3'], ['G2', 'Bb2', 'D3', 'F3'], ['A2', 'D3', 'E3', 'A3']];   // Dm(add9) Bbmaj7 Gm7 Asus4
  const n = N(T * 3), padL = new Float32Array(n), padR = new Float32Array(n), sub = new Float32Array(n), arp = new Float32Array(n);
  for (let pass = 0; pass < 3; pass++) for (let c = 0; c < 4; c++) {
    const at = pass * T + c * 2 * 4 * beat, len = 2 * 4 * beat + 2.5, L = N(len);
    const e = env(L, [[0, 0], [1.6, 1], [len - 2.6, 0.85], [len, 0]]);
    chords[c].forEach((note, k) => {
      const f = hz(note);
      for (const [det, side] of [[-0.12, 0], [0.11, 1], [0.0, k % 2]]) {
        const v = osc(L, 'saw', f * Math.pow(2, det / 12), (k * 0.17 + det + 0.5) % 1);
        biquad(v, 'lp', (i) => 700 + 350 * Math.sin(2 * Math.PI * (at * SR + i) / (N(T) / 2)), 0.9);
        mul(v, e); add(side ? padR : padL, v, N(at), 0.07);
      }
    });
    const root = hz(chords[c][0]) / 2, s = osc(L, 'sine', root); add(s, osc(L, 'tri', root), 0, 0.15);
    mul(s, env(L, [[0, 0], [0.6, 1], [len - 2.6, 0.9], [len - 1.5, 0]])); add(sub, s, N(at), 0.5);
    const tones = [...chords[c].slice(1), hz(chords[c][1]) * 2].map((x) => typeof x === 'number' ? x : hz(x) * 2);
    const pat = [0, 2, 1, 3, 2, 0, 3, 1, 0, 2, 1, 3, 2, 1, 3, 2];
    for (let s8 = 0; s8 < 16; s8++) {
      if ((s8 === 6 || s8 === 13) && c % 2 === 1) continue;        // a breath in the figure, every other chord
      const f = tones[pat[s8]], pl = N(0.5), p = osc(pl, 'tri', f); add(p, osc(pl, 'sine', f * 2), 0, 0.3);
      biquad(p, 'lp', 2600); mul(p, decay(pl, 0.12, 0.003));
      add(arp, p, N(at + s8 * beat / 2), 0.12 * (s8 % 4 === 0 ? 1 : 0.7));
    }
  }
  const mono = new Float32Array(n); for (let i = 0; i < n; i++) mono[i] = (padL[i] + padR[i]) * 0.5 + arp[i];
  const [wl, wr] = reverb(mono, { room: 0.88, damp: 0.55, extra: 0 });
  const dl = new Float32Array(n); add(dl, arp, N(beat * 0.75), 0.35);    // a dotted-eighth echo on the arpeggio, right
  const L = new Float32Array(n), R = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    L[i] = padL[i] + padR[i] * 0.35 + sub[i] + arp[i] * 0.8 + wl[i] * 0.9;
    R[i] = padR[i] + padL[i] * 0.35 + sub[i] + arp[i] * 0.6 + dl[i] + wr[i] * 0.9;
  }
  for (const x of [L, R]) biquad(x, 'hp', 30);
  const a = N(T), b = N(2 * T);
  return [L.slice(a, b), R.slice(a, b)];
}

// ---------------------------------------------------------------- write

save('amb', 'rain', rain(), { lufsTarget: -28 });   // 4 dB under the first mix: a bed under the music
save('amb', 'hum', hum(), { lufsTarget: -32 });
save('amb', 'drone', drone(), { lufsTarget: -30 });
for (let k = 1; k <= 5; k++) sfx('step_' + k, step(10 + k * 7), -6);
sfx('jump', jump(), -6);
sfx('land', land(false), -4);
sfx('land_hard', land(true), -3);
sfx('grab', grab(), -6);
sfx('climb_1', rustle(55), -9); sfx('climb_2', rustle(56), -9);
sfx('mantle', mantle(), -6);
sfx('press', press(), -8);
sfx('launch', launch(), -6);
sfx('win', win(), -4);
sfx('fail', fail(), -8);
sfx('tick', tick(), -14);
sfx('click', click(), -10);
sfx('page', page(), -10);
sfx('wall', wall(), -4);
save('amb', 'yardwind', yardwind(), { lufsTarget: -28 });
save('amb', 'belts', belts(), { lufsTarget: -29 });
save('amb', 'shaft', shaft(), { lufsTarget: -28 });
save('amb', 'station', station(), { lufsTarget: -30 });
sfx('engine', engine(), -4); sfx('slide', slide(), -6); sfx('roll', roll(), -6);
for (let k = 1; k <= 3; k++) sfx('creak_' + k, creak(1700 + k), -6);
sfx('snap', snap(), -3); sfx('thruster', thruster(), -5); sfx('clang', clang(), -3);
if (!NO_MUSIC) save('music', 'overtime', music(), { lufsTarget: -18 });

console.table(out);
