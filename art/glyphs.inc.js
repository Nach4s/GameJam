// 3x5 capitals and digits, shared by the backdrop pages (copied into each detail.js: a page serves only its own folder)
const GLYPH = /** @type {Record<string, string[]>} */ ({
  A: ['010', '101', '111', '101', '101'], B: ['110', '101', '110', '101', '110'], C: ['111', '100', '100', '100', '111'],
  D: ['110', '101', '101', '101', '110'], E: ['111', '100', '110', '100', '111'], F: ['111', '100', '110', '100', '100'],
  G: ['111', '100', '101', '101', '111'], H: ['101', '101', '111', '101', '101'], I: ['111', '010', '010', '010', '111'],
  J: ['001', '001', '001', '101', '111'], K: ['101', '101', '110', '101', '101'], L: ['100', '100', '100', '100', '111'],
  M: ['101', '111', '111', '101', '101'], N: ['101', '111', '111', '111', '101'], O: ['111', '101', '101', '101', '111'],
  P: ['111', '101', '111', '100', '100'], Q: ['111', '101', '101', '111', '001'], R: ['110', '101', '110', '101', '101'],
  S: ['111', '100', '111', '001', '111'], T: ['111', '010', '010', '010', '010'], U: ['101', '101', '101', '101', '111'],
  V: ['101', '101', '101', '101', '010'], W: ['101', '101', '111', '111', '101'], X: ['101', '101', '010', '101', '101'],
  Y: ['101', '101', '010', '010', '010'], Z: ['111', '001', '010', '100', '111'],
  '0': ['111', '101', '101', '101', '111'], '1': ['010', '110', '010', '010', '111'], '2': ['111', '001', '111', '100', '111'],
  '3': ['111', '001', '111', '001', '111'], '4': ['101', '101', '111', '001', '001'], '5': ['111', '100', '111', '001', '111'],
  '6': ['111', '100', '111', '101', '111'], '7': ['111', '001', '010', '010', '010'], '8': ['111', '101', '111', '101', '111'],
  '9': ['111', '101', '111', '001', '111'], '-': ['000', '000', '111', '000', '000'], ':': ['000', '010', '000', '010', '000'],
  '.': ['000', '000', '000', '000', '010'], ' ': ['000', '000', '000', '000', '000'],
});
/** text at a whole-px scale @param {any} pb */
function text(pb, x, y, str, scale, color) {
  for (const ch of str) {
    const g = GLYPH[ch] || GLYPH[' '];
    for (let r = 0; r < 5; r++) for (let c = 0; c < 3; c++) if (g[r][c] === '1') pb.rect(x + c * scale, y + r * scale, scale, scale, color);
    x += 4 * scale;
  }
  return x;
}
/** a horizontal lattice @param {any} pb */
function trussX(pb, x0, x1, y0, y1, color, step = 8) {
  pb.hline(x0, x1, y0, color); pb.hline(x0, x1, y1, color);
  for (let x = x0, up = true; x < x1; x += step / 2, up = !up) pb.line(Math.round(x), up ? y1 : y0, Math.round(Math.min(x1, x + step / 2)), up ? y0 : y1, color, 1);
}
/** a vertical lattice @param {any} pb */
function trussY(pb, x0, x1, y0, y1, color, step = 10) {
  pb.vline(x0, y0, y1, color); pb.vline(x1, y0, y1, color);
  for (let y = y0, l = true; y < y1; y += step / 2, l = !l) pb.line(l ? x0 : x1, Math.round(y), l ? x1 : x0, Math.round(Math.min(y1, y + step / 2)), color, 1);
}
/** a sagging line @param {any} pb */
function sag(pb, x0, y0, x1, y1, s, color) {
  const n = Math.max(2, Math.ceil(Math.abs(x1 - x0) / 5));
  let px = x0, py = y0;
  for (let i = 1; i <= n; i++) {
    const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t + s * 4 * t * (1 - t);
    pb.line(Math.round(px), Math.round(py), Math.round(x), Math.round(y), color, 1); px = x; py = y;
  }
}
/** seeded 0..1 */
function rng(seed) { let s = seed; return () => ((s = (s * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff); }
