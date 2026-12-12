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
if (!NO_MUSIC) save('music', 'overtime', music(), { lufsTarget: -18 });

console.table(out);
