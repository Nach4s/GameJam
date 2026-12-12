// Small DSP kit for the game's sounds: seeded noise, oscillators, RBJ biquads, envelopes, a plate-ish reverb,
// WAV writing, and loudness (ITU-R BS.1770-4 K-weighting with gating, at 48 kHz) and true-peak meters.
// Everything is deterministic: the same seed gives the same bytes. No dependencies.
import { writeFileSync } from 'node:fs';

export const SR = 48000;

export function rng(seed) {
  let a = seed >>> 0;
  return () => { a = (a + 0x6d2b79f5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

export const buf = (sec) => new Float32Array(Math.max(1, Math.round(sec * SR)));

export function noise(n, seed) { const r = rng(seed), o = new Float32Array(n); for (let i = 0; i < n; i++) o[i] = r() * 2 - 1; return o; }

/** pink-ish noise (Paul Kellet's economy filter) */
export function pink(n, seed) {
  const w = noise(n, seed), o = new Float32Array(n); let b0 = 0, b1 = 0, b2 = 0;
  for (let i = 0; i < n; i++) { b0 = 0.99765 * b0 + w[i] * 0.099046; b1 = 0.963 * b1 + w[i] * 0.2965164; b2 = 0.57 * b2 + w[i] * 1.0526913; o[i] = (b0 + b1 + b2 + w[i] * 0.1848) * 0.25; }
  return o;
}

/** RBJ biquad, freq may be a number or a function of the sample index; processes in place, returns x */
export function biquad(x, type, freq, q = 0.707, gainDb = 0) {
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0, b0, b1, b2, a1, a2, last = -1;
  const coef = (f) => {
    const w = 2 * Math.PI * Math.min(f, SR * 0.45) / SR, cs = Math.cos(w), sn = Math.sin(w), al = sn / (2 * q), A = Math.pow(10, gainDb / 40);
    let B0, B1, B2, A0, A1, A2;
    if (type === 'lp') { B0 = (1 - cs) / 2; B1 = 1 - cs; B2 = B0; A0 = 1 + al; A1 = -2 * cs; A2 = 1 - al; }
    else if (type === 'hp') { B0 = (1 + cs) / 2; B1 = -(1 + cs); B2 = B0; A0 = 1 + al; A1 = -2 * cs; A2 = 1 - al; }
    else if (type === 'bp') { B0 = al; B1 = 0; B2 = -al; A0 = 1 + al; A1 = -2 * cs; A2 = 1 - al; }
    else { B0 = 1 + al * A; B1 = -2 * cs; B2 = 1 - al * A; A0 = 1 + al / A; A1 = -2 * cs; A2 = 1 - al / A; }   // peak
    b0 = B0 / A0; b1 = B1 / A0; b2 = B2 / A0; a1 = A1 / A0; a2 = A2 / A0;
  };
  const dyn = typeof freq === 'function';
  if (!dyn) coef(freq);
  for (let i = 0; i < x.length; i++) {
    if (dyn && (i & 31) === 0) { const f = freq(i); if (f !== last) { coef(f); last = f; } }
    const y = b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
    x2 = x1; x1 = x[i]; y2 = y1; y1 = y; x[i] = y;
  }
  return x;
}

/** oscillator: shape sine | tri | saw | square; freq number or fn(i) */
export function osc(n, shape, freq, phase0 = 0) {
  const o = new Float32Array(n); let ph = phase0;
  for (let i = 0; i < n; i++) {
    const f = typeof freq === 'function' ? freq(i) : freq, dt = f / SR;
    let v;
    if (shape === 'sine') v = Math.sin(2 * Math.PI * ph);
    else if (shape === 'tri') v = 1 - 4 * Math.abs(((ph + 0.25) % 1) - 0.5);
    else if (shape === 'square') v = ph < 0.5 ? 1 : -1;
    else { v = 2 * ph - 1; if (ph < dt) { const t = ph / dt; v -= t + t - t * t - 1; } else if (ph > 1 - dt) { const t = (ph - 1) / dt; v -= t * t + t + t + 1; } }   // polyBLEP saw
    o[i] = v; ph += dt; ph -= Math.floor(ph);
  }
  return o;
}

/** envelope from points [[t, v], ...] (seconds), linear, or exponential decay with {exp:true} */
export function env(n, pts) {
  const o = new Float32Array(n); let k = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    while (k < pts.length - 2 && t > pts[k + 1][0]) k++;
    const [t0, v0] = pts[k], [t1, v1] = pts[Math.min(k + 1, pts.length - 1)];
    o[i] = t <= t0 ? v0 : t >= t1 ? v1 : v0 + (v1 - v0) * (t - t0) / (t1 - t0);
  }
  return o;
}
export const decay = (n, tau, attack = 0.002) => { const o = new Float32Array(n); for (let i = 0; i < n; i++) { const t = i / SR; o[i] = Math.min(1, t / attack) * Math.exp(-t / tau); } return o; };

export const mul = (a, b) => { for (let i = 0; i < a.length; i++) a[i] *= typeof b === 'number' ? b : b[i]; return a; };
export const add = (a, b, at = 0, g = 1) => { for (let i = 0; i < b.length && i + at < a.length; i++) if (i + at >= 0) a[i + at] += b[i] * g; return a; };
export const fadeOut = (a, sec) => { const n = Math.round(sec * SR); for (let i = 0; i < n && i < a.length; i++) a[a.length - 1 - i] *= i / n; return a; };

/** a small Freeverb-style reverb, mono in → [L, R] wet */
export function reverb(x, { room = 0.8, damp = 0.4, extra = 2 } = {}) {
  const n = x.length + Math.round(extra * SR), L = new Float32Array(n), R = new Float32Array(n);
  const combs = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617].map((d) => Math.round(d * SR / 44100));
  const aps = [556, 441, 341, 225].map((d) => Math.round(d * SR / 44100));
  for (const [out, spread] of [[L, 0], [R, 23]]) {
    for (const d0 of combs) {
      const d = d0 + spread, line = new Float32Array(d); let p = 0, f = 0;
      for (let i = 0; i < n; i++) { const y = line[p]; f = y * (1 - damp) + f * damp; line[p] = (i < x.length ? x[i] : 0) * 0.015 + f * room; p = (p + 1) % d; out[i] += y; }
    }
    for (const d0 of aps) {
      const d = d0 + spread, line = new Float32Array(d); let p = 0;
      for (let i = 0; i < n; i++) { const b = line[p], y = -out[i] + b; line[p] = out[i] + b * 0.5; p = (p + 1) % d; out[i] = y; }
    }
  }
  return [L, R];
}

/** bake a seamless loop: render N + X seconds, blend the tail into the head with equal-power fades → N seconds */
export function bakeLoop(ch, loopSec, xfadeSec) {
  const N = Math.round(loopSec * SR), X = Math.round(xfadeSec * SR);
  return ch.map((a) => {
    const o = a.slice(0, N);
    for (let i = 0; i < X; i++) { const t = i / X, fi = Math.sin(t * Math.PI / 2), fo = Math.cos(t * Math.PI / 2); o[i] = a[i] * fi + a[N + i] * fo; }
    return o;
  });
}

// ---------------------------------------------------------------- meters

/** BS.1770-4 integrated loudness (LUFS) of 1 or 2 channels at 48 kHz, with the -70 LUFS and -10 LU gates */
export function lufs(ch, sr = SR) {
  // the two K-weighting stages for this rate (at 48 kHz they reproduce the published BS.1770 coefficients)
  const shelf = (() => { const f0 = 1681.974450955533, G = 3.999843853973347, Q = 0.7071752369554196, K = Math.tan(Math.PI * f0 / sr), Vh = Math.pow(10, G / 20), Vb = Math.pow(Vh, 0.4996667741545416), a0 = 1 + K / Q + K * K;
    return [(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]; })();
  const hpf = (() => { const f0 = 38.13547087602444, Q = 0.5003270373238773, K = Math.tan(Math.PI * f0 / sr), a0 = 1 + K / Q + K * K;
    return [1, -2, 1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]; })();
  const kw = (x) => {
    const y = new Float64Array(x.length);
    let [b0, b1, b2, a1, a2] = shelf;
    let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
    for (let i = 0; i < x.length; i++) { const v = b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v; }
    [b0, b1, b2, a1, a2] = hpf;
    x1 = x2 = y1 = y2 = 0;
    for (let i = 0; i < y.length; i++) { const u = y[i], v = b0 * u + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = u; y2 = y1; y1 = v; y[i] = v; }
    return y;
  };
  const z = ch.map(kw), n = z[0].length, blk = Math.round(0.4 * sr), hop = Math.round(0.1 * sr), ms = [];
  if (n < blk) {    // shorter than one block: the whole sound is one block (a one-shot)
    let s = 0; for (const y of z) { let m = 0; for (let i = 0; i < n; i++) m += y[i] * y[i]; s += m / n; }
    return -0.691 + 10 * Math.log10(s);
  }
  for (let st = 0; st + blk <= n; st += hop) { let s = 0; for (const y of z) { let m = 0; for (let i = st; i < st + blk; i++) m += y[i] * y[i]; s += m / blk; } ms.push(s); }
  const L = (s) => -0.691 + 10 * Math.log10(s);
  const g1 = ms.filter((s) => L(s) > -70);
  if (!g1.length) return -Infinity;
  const rel = L(g1.reduce((a, b) => a + b, 0) / g1.length) - 10;
  const g2 = g1.filter((s) => L(s) > rel);
  return L(g2.reduce((a, b) => a + b, 0) / g2.length);
}

/** true peak (dBTP) by 4x oversampling with a windowed-sinc interpolator */
export function truePeak(ch) {
  const taps = 12, os = 4; let pk = 0;
  const h = []; for (let p = 0; p < os; p++) { const row = []; for (let k = -taps; k <= taps; k++) { const t = k - p / os; const s = t === 0 ? 1 : Math.sin(Math.PI * t) / (Math.PI * t); const w = 0.5 + 0.5 * Math.cos(Math.PI * t / (taps + 1)); row.push(s * w); } h.push(row); }
  for (const x of ch) for (let i = 0; i < x.length; i++) {
    pk = Math.max(pk, Math.abs(x[i]));
    for (let p = 1; p < os; p++) { let v = 0; for (let k = -taps; k <= taps; k++) { const j = i + k; if (j >= 0 && j < x.length) v += x[j] * h[p][k + taps]; } pk = Math.max(pk, Math.abs(v)); }
  }
  return 20 * Math.log10(pk || 1e-9);
}
export const peakDb = (ch) => { let p = 0; for (const x of ch) for (const v of x) p = Math.max(p, Math.abs(v)); return 20 * Math.log10(p || 1e-9); };
export const dc = (ch) => ch.map((x) => x.reduce((a, b) => a + b, 0) / x.length);

export const gainDb = (ch, db) => { const g = Math.pow(10, db / 20); ch.forEach((x) => mul(x, g)); return ch; };

/** normalize: to a loudness target (LUFS), then pull down if the true peak is over the ceiling */
export function normalize(ch, { lufsTarget = null, peakTarget = null, ceiling = -1.0 }) {
  if (lufsTarget !== null) gainDb(ch, lufsTarget - lufs(ch));
  else if (peakTarget !== null) gainDb(ch, peakTarget - peakDb(ch));
  const tp = truePeak(ch);
  if (tp > ceiling) gainDb(ch, ceiling - tp - 0.05);
  return ch;
}

/** 16-bit PCM WAV, 1 or 2 channels */
export function writeWav(path, ch) {
  const n = ch[0].length, c = ch.length, data = Buffer.alloc(n * c * 2);
  for (let i = 0; i < n; i++) for (let k = 0; k < c; k++) data.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(ch[k][i] * 32767))), (i * c + k) * 2);
  const h = Buffer.alloc(44);
  h.write('RIFF', 0); h.writeUInt32LE(36 + data.length, 4); h.write('WAVE', 8); h.write('fmt ', 12); h.writeUInt32LE(16, 16);
  h.writeUInt16LE(1, 20); h.writeUInt16LE(c, 22); h.writeUInt32LE(SR, 24); h.writeUInt32LE(SR * c * 2, 28); h.writeUInt16LE(c * 2, 32); h.writeUInt16LE(16, 34);
  h.write('data', 36); h.writeUInt32LE(data.length, 40);
  writeFileSync(path, Buffer.concat([h, data]));
}
