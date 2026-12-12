// @ts-check
// The props of the desk world, side view, 32 px = 1 m (the hero's scale), lit by the hero's key in the sheet light.
// Every prop sits on sky (depth 0 round it), so shoot --view final,depth and cut out with godot/tools/cutout.gd.
//   default      sky only, for the cut-out
//   ?paper=1     the same props on a grey card, for looking at
// The rects each prop occupies are in RECTS (the cut-out takes them as name@x,y,w,h).
import { createApp, setFrame, withUrlEnv, bakeScene, Z, rampFrom, buildPalette, registerPalette, sheetEnv,
  shapeRect, shapeEllipse, shapeBlob, shapeOp, shapeCurve, paintSurface, formRound, formBevel, formFlat, formFacet,
  patternOf, patternSum, PAT } from './engine/pixelcore.js';

const FRAME = { width: 640, height: 256 };   // 640: the wide desk under the full-screen field
setFrame(FRAME.width, FRAME.height);
const W = FRAME.width, H = FRAME.height;
const KEY = /** @type {[number, number]} */ ([-0.25, -0.97]);
const PAPER_ON = new URLSearchParams(location.search).get('paper') === '1';

// ---------------------------------------------------------------- ramps (dark → light, unlit mid-tones)
const WOOD = rampFrom([0x1e120c, 0x3e2616, 0x643e22, 0x8a5a32, 0xb07c48, 0xd0a068], 7);    // the desk: walnut
const BLOND = rampFrom([0x3a2a14, 0x6e5428, 0xa4844a, 0xd0b272, 0xeedaa0], 7);              // the ruler: beech
const GREEN = rampFrom([0x0c1a14, 0x1a3a2a, 0x2c5a40, 0x4a805a, 0x78aa80], 6);
const MAROON = rampFrom([0x1e0a0e, 0x40141c, 0x66222a, 0x8c3a3c, 0xb46058], 6);
const SLATE = rampFrom([0x10141e, 0x222c40, 0x3a4a66, 0x5a6e8c, 0x8aa0b8], 6);
const MUSTARD = rampFrom([0x241a08, 0x4c3a12, 0x7a601e, 0xa8862e, 0xd2b050], 6);
const TEAL = rampFrom([0x081a1c, 0x143a3c, 0x225a5a, 0x3c807a, 0x6aaaa0], 6);
const GREY = rampFrom([0x18181c, 0x34343a, 0x55555c, 0x7c7c82, 0xa8a8ac], 6);
const PAGES = rampFrom([0x5a5040, 0x948a70, 0xc8bc9c, 0xe8dec2, 0xfaf4e2], 6);
const GLAZE = rampFrom([0x0e2226, 0x1e4246, 0x346a6a, 0x58948c, 0x8cbcb0, 0xc0e0d4], 7);   // the cup: teal glaze
const PENCIL = rampFrom([0x3a2a06, 0x7a5a0a, 0xc0901a, 0xe8c040, 0xfae488], 6);
const GRAPH = rampFrom([0x101014, 0x2a2a30, 0x4a4a52], 3);
const PAPERB = rampFrom([0x5a5c64, 0x8c8e94, 0xbcbcbe, 0xdedcd6, 0xf6f4ee], 7);           // the paper ball
const CARD = rampFrom([0x3a3c44, 0x6c7078, 0xa4a8ae, 0xd4d6d8], 6);
registerPalette('props', buildPalette({ ramps: [WOOD, BLOND, GREEN, MAROON, SLATE, MUSTARD, TEAL, GREY, PAGES, GLAZE,
  PENCIL, GRAPH, PAPERB, CARD] }));
const ENV = withUrlEnv({ palette: 'props', ...sheetEnv({ key: KEY }) });

// ---------------------------------------------------------------- where each prop is on the sheet
const BOOK_X = 0, BOOK_Y0 = 64, BOOK_GAP = 2;
/** the books, top of the stack first: [length px, thickness px, cover ramp, page block shown?] */
const BOOKS = /** @type {const} */ ([
  [70, 8, GREEN, false], [68, 7, MAROON, false], [72, 10, SLATE, true], [66, 6, MUSTARD, false],
  [71, 9, TEAL, false], [69, 8, GREY, true], [72, 7, MAROON, false], [67, 9, GREEN, false],
]);
const CUP = { x: 90, y: 64, w: 30, h: 38 };          // the cell; the body is 26 × 19 at its bottom middle
const BALL = { x: 140, y: 64, cell: 16, sizes: [9, 11, 13], frames: 4 };
/** name: [x, y, w, h] on the sheet */
const RECTS = /** @type {Record<string, number[]>} */ ({ desk: [0, 0, 410, 52], deskw: [0, 200, 640, 52], ruler: [420, 0, 10, 168], cup: [CUP.x, CUP.y, CUP.w, CUP.h] });
{
  let y = BOOK_Y0;
  BOOKS.forEach((b, i) => { RECTS['book' + i] = [BOOK_X, y, b[0], b[1]]; y += b[1] + BOOK_GAP; });
  BALL.sizes.forEach((d, s) => { RECTS['ball' + d] = [BALL.x, BALL.y + s * BALL.cell, BALL.cell * BALL.frames, BALL.cell]; });
}

/** a small integer hash, for per-unit variation */
const hash = (/** @type {number} */ a, /** @type {number} */ b, /** @type {number} */ s) => {
  let h = (a * 374761393 + b * 668265263 + s * 2147483647) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
};

// ---------------------------------------------------------------- painters
/** @param {any} pb */
function paintDesk(pb, name = 'desk', drawers = [236]) {
  const [x, y, w] = RECTS[name];
  // the top board in section: a rounded lip, grain running along it
  const top = shapeRect(x, y, w, 12);
  paintSurface(pb, top, formBevel(top, { width: 3, profile: 'round' }),
    { ramp: WOOD, body: 4, pattern: patternOf('streaks', { along: 'u', seed: 3 }), wear: 0.15, occ: 0 },
    { z: 0.5 });
  // the apron under it, set back and in its shade: boards standing up, one drawer with a knob
  const apron = shapeRect(x, y + 12, w, 40);
  paintSurface(pb, apron, formFlat({ origin: [x, y + 12] }),
    { ramp: WOOD, body: 2, pattern: patternOf('boards', { along: 'v', cell: 44, seed: 7 }), occ: 0 },
    { z: 0.56 });
  for (const dx of drawers) {
    const drawer = shapeRect(x + dx, y + 16, 104, 26);
    paintSurface(pb, drawer, formBevel(drawer, { width: 2, profile: 'bevel' }),
      { ramp: WOOD, body: 3, occ: 0 }, { z: 0.54 });
    const knob = shapeEllipse(x + dx + 52, y + 29, 3, 3);
    paintSurface(pb, knob, formRound({ of: 'sphere', box: [x + dx + 49, y + 26, 7, 7] }), { ramp: MUSTARD, body: 3, occ: 0, light: { gloss: 0.5 } }, { z: 0.52 });
  }
}

/** @param {any} pb */
function paintRuler(pb) {
  const [x, y, w, h] = RECTS.ruler;
  // a long board, round-cornered at the top end; the bottom end is under the desk in the game
  let s = shapeRect(x, y, w, h);
  s = shapeOp(s, shapeRect(x, y, 1, 1), 'sub');
  s = shapeOp(s, shapeRect(x + w - 1, y, 1, 1), 'sub');
  const hx = x + w / 2 - 0.5, hy = y + 7;
  /** @type {any} */
  const ticks = (/** @type {any} */ F) => {
    PAT.dz = 0;
    const dx = F.x - x, dy = F.y - y;
    if (Math.hypot(F.x - hx, F.y - hy) < 1.6) { PAT.dz = -4; return -4; }       // the hanging hole
    if (dy < 14) return 0;
    const k = dy - 14;
    if (k % 16 === 0 && dx < 5) return -3;          // a long tick every half metre
    if (k % 4 === 0 && dx >= 1 && dx < 3) return -2; // short ticks
    return 0;
  };
  paintSurface(pb, s, formBevel(s, { width: 2, profile: 'bevel' }),
    { ramp: BLOND, body: 4, pattern: patternSum(ticks, patternOf('streaks', { along: 'v', seed: 5 })), wear: 0.15, occ: 0 },
    { z: 0.5 });
}

/** @param {any} pb */
function paintBooks(pb) {
  BOOKS.forEach(([L, t, ramp, pages], i) => {
    const [x, y] = RECTS['book' + i];
    let s = shapeRect(x, y, L, t);
    for (const [cx, cy] of [[x, y], [x + L - 1, y], [x, y + t - 1], [x + L - 1, y + t - 1]]) s = shapeOp(s, shapeRect(cx, cy, 1, 1), 'sub');
    if (pages) {
      // the fore-edge: two boards round a cream page block
      paintSurface(pb, s, formBevel(s, { width: 1, profile: 'bevel' }), { ramp, body: 2, occ: 0 }, { z: 0.5 });
      const blk = shapeRect(x + 2, y + 2, L - 3, t - 4);
      /** @type {any} */
      const leaves = (/** @type {any} */ F) => ((F.y - y) % 2 === 0 ? -1 : 0) + (hash(F.x >> 3, F.y, i) < 0.15 ? -1 : 0);
      paintSurface(pb, blk, formRound({ of: 'cylinderX', box: [x + 2, y + 2, L - 3, t - 4], bands: 3, tilt: [0.5, -0.3] }),
        { ramp: PAGES, body: 3, pattern: leaves, occ: 0 }, { z: 0.49 });
      return;
    }
    // the spine: round from top to bottom, bands at the head and the tail, a pale label in the middle
    const lab0 = Math.round(L * (0.36 + 0.08 * hash(i, 1, 3))), lab1 = lab0 + Math.round(L * 0.2);
    /** @type {any} */
    const spine = (/** @type {any} */ F) => {
      const dx = F.x - x, dy = F.y - y;
      if (dx === 3 || dx === 5 || dx === L - 4 || dx === L - 6) return 2;
      if (dx >= lab0 && dx < lab1 && dy >= 2 && dy < t - 2) return dx === lab0 || dx === lab1 - 1 ? 0 : 1;
      return 0;
    };
    paintSurface(pb, s, formRound({ of: 'cylinderX', box: [x, y, L, t], bands: 3, tilt: [0.7, -0.45] }),
      { ramp, body: 2, pattern: spine, wear: 0.2, occ: 0 }, { z: 0.5 });
  });
}

/** @param {any} pb */
function paintCup(pb) {
  const bx = CUP.x + 2, by = CUP.y + CUP.h - 19, bw = 26, bh = 19;
  // two pencils and a wooden stick leaning out of it at the back (behind the body)
  const sticks = [
    { from: [bx + 6, by + 10], to: [bx + 3, CUP.y + 3], w: 3, ramp: PENCIL, tip: true },
    { from: [bx + 16, by + 10], to: [bx + 21, CUP.y + 6], w: 3, ramp: PENCIL, tip: true },
    { from: [bx + 11, by + 10], to: [bx + 12, CUP.y + 9], w: 2, ramp: BLOND, tip: false },
  ];
  sticks.forEach((k, i) => {
    const body = shapeCurve([k.from, k.to], { width: k.w });
    paintSurface(pb, body, formRound({ of: 'cylinder', box: [body.x, body.y, body.w, body.h], bands: 3 }),
      { ramp: k.ramp, body: 3, occ: 0 }, { z: 0.58 + i * 0.01 });
    if (!k.tip) return;
    // the sharpened end: bare wood, then the graphite point
    const wood = shapeOp(body, shapeRect(body.x - 1, k.to[1] - 1, body.w + 2, 5), 'and');
    paintSurface(pb, wood, formFlat(), { ramp: BLOND, body: 4, occ: 0 }, { z: 0.575 + i * 0.01 });
    const lead = shapeOp(body, shapeRect(body.x - 1, k.to[1] - 1, body.w + 2, 2), 'and');
    paintSurface(pb, lead, formFlat(), { ramp: GRAPH, body: 1, occ: 0, light: { gloss: 0.4 } }, { z: 0.57 + i * 0.01 });
  });
  // the glazed body: a cylinder, a lit rim and a darker foot
  const s = shapeRect(bx, by, bw, bh);
  /** @type {any} */
  const bands = (/** @type {any} */ F) => {
    const dy = F.y - by;
    if (dy === 0) return 2;
    if (dy === 1) return -1;
    if (dy >= bh - 2) return -1;
    if (dy === 6 || dy === 7) return 1;
    return 0;
  };
  paintSurface(pb, s, formRound({ of: 'cylinder', box: [bx, by, bw, bh], bands: 4, tilt: [0.75, -0.5] }),
    { ramp: GLAZE, body: 3, pattern: bands, occ: 0, light: { gloss: 0.45 } }, { z: 0.5 });
}

/** @param {any} pb */
function paintBalls(pb) {
  BALL.sizes.forEach((d, si) => {
    for (let f = 0; f < BALL.frames; f++) {
      const cx = BALL.x + f * BALL.cell + BALL.cell / 2, cy = BALL.y + si * BALL.cell + BALL.cell / 2, r = d / 2;
      const seed = 11 + si * 7 + f * 3;
      const s = shapeBlob(cx - 0.5, cy - 0.5, r, r * 0.92, { amp: 0.2, lobes: 7, seed });
      const base = formRound({ of: 'sphere', box: [s.x, s.y, s.w, s.h], bands: 3, tilt: [0.7, -0.4] });
      /** @type {any} */
      // creases: a few dark folds running across the ball, a new set per frame (it tumbles)
      const a = hash(f, si, 5) * Math.PI, ca = Math.cos(a), sa = Math.sin(a);
      const creases = (/** @type {any} */ F) => { const q = (F.x - cx) * ca + (F.y - cy) * sa, w = (F.x - cx) * -sa + (F.y - cy) * ca; return Math.abs(q - w * 0.4) < 0.5 ? -1 : 0; };
      paintSurface(pb, s, formFacet(base, { cell: [4, 4], seed, tilt: 2, shear: 0.7 }),
        { ramp: PAPERB, body: 3, pattern: creases, occ: 0 }, { z: 0.5 });
    }
  });
}

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({ seed: 1, view: [W, H], size: [W, H], layers: [{ name: 'surface', z: Z.SURFACE, parallax: 1 }],
      stages: [{ name: 'props', paint(/** @type {any} */ ctx) {
        const P = ctx.layers.surface;
        if (PAPER_ON) { P.brush({ z: 0.9, occ: 0 }); P.rect(0, 0, W, H, CARD[4]); }
        paintDesk(P); paintDesk(P, 'deskw', [88, 448]); paintRuler(P); paintBooks(P); paintCup(P); paintBalls(P);
      } }] });
    app.renderer.setEnvironment(ENV);
    app.renderer.preloadPalette('props');
    app.setLayers(baked);
  },
  render() {},
  time() {},
  inspect: () => ({ warnings: [], rects: RECTS }),
  boxes: () => [],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), ...FRAME, seed: 1,
  scenes: { main: scene }, initial: 'main' });
app.start();
