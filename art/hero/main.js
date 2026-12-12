// @ts-check
// The hero's game frames: one side-view kid (40 px) in a grid of 64 px cells, every cell its own rig and its own
// pose, so ONE shot holds every frame: row 0 idle (4), row 1 walk (8), row 2 throw (6). Facing right.
//   default      sky only (depth 0 round the figure): shoot --view final,depth and key the sky out for Godot
//   ?paper=1     the same frames on paper with cell floors, for looking at
import { createApp, setFrame, withUrlEnv, bakeScene, Z, rampFrom, buildPalette, registerPalette,
  createBiped, createStates, sheetEnv, actorBoxFrom, actorBoxes } from './engine/pixelcore.js';

const FRAME = { width: 512, height: 384 };                   // px:size
setFrame(FRAME.width, FRAME.height);
const W = FRAME.width, H = FRAME.height;
const CELL = 64, COLS = 8, FOOT = 8;                         // cell px, columns, feet above the cell's bottom
const FIG_H = 40;
const KEY = /** @type {[number, number]} */ ([-0.25, -0.97]);
const Q = new URLSearchParams(location.search);
const PAPER_ON = Q.get('paper') === '1';
const HAIRS_ON = Q.get('hairs') === '1';           // a sheet of the hair styles side by side, to choose one
const STYLES = ['short', 'messy', 'beanie', 'long'];
let STYLE = Q.get('hair') || 'long';                // the style add() draws; set per cell before build()

const SKIN = rampFrom([0x3a2018, 0x7a4632, 0xb87a5a, 0xe0ac86, 0xf8dcc0], 5);
const COAT = rampFrom([0x0a0e1a, 0x18223a, 0x283a5a, 0x3e5a80, 0x6a88aa, 0x9ab4c8], 6);
const PANTS = rampFrom([0x26221e, 0x46403a, 0x6a625a, 0x928a7e, 0xbab2a4], 5);
const SHOES = rampFrom([0x1a100c, 0x3a2418, 0x5e3c26, 0x84583a], 4);
const HAIR = rampFrom([0x2a120a, 0x5a2a14, 0x8e4a22, 0xc07a3c], 4);
const SCARF = rampFrom([0x3a0c0c, 0x6e1a16, 0xa42e22, 0xd0503a, 0xf08a62], 5);
const BAG = rampFrom([0x2a1a10, 0x4e321e, 0x76502e, 0xa07444, 0xc89c64], 5);
const PAPER = rampFrom([0x3a3c44, 0x6c7078, 0xa4a8ae, 0xd4d6d8], 10);
const KNIT = rampFrom([0x2a2a14, 0x56501e, 0x8a7a2a, 0xbaa23c, 0xe0c868], 5);   // the beanie: mustard wool
const OUT = 0x0d0b12;
registerPalette('hero', buildPalette({ ramps: [SKIN, COAT, PANTS, SHOES, HAIR, SCARF, BAG, KNIT, PAPER] }));
const ENV = withUrlEnv({ palette: 'hero', ...sheetEnv({ key: KEY }) });

/** per-frame swing of the scarf tail and the bag, set before build(): rest px, + = forward / up */
const SW = { tailU: 0, tailV: 0, bagV: 0 };

const parts = {
  scarfTail: { ramp: SCARF, layer: /** @type {'back'} */ ('back'), dim: 1 },
  bag: { ramp: BAG, layer: /** @type {'body'} */ ('body') },
  strap: { ramp: BAG, layer: /** @type {'body'} */ ('body'), dim: 1 },
  scarf: { ramp: SCARF, layer: /** @type {'body'} */ ('body') },
  hairTop: { ramp: HAIR, layer: /** @type {'head'} */ ('head') },
  hairFringe: { ramp: HAIR, layer: /** @type {'head'} */ ('head') },
  hat: { ramp: KNIT, layer: /** @type {'head'} */ ('head') },
  hatCuff: { ramp: KNIT, layer: /** @type {'head'} */ ('head'), dim: 1 },
};

/** @param {any} fig @param {any} J @param {string} layer */
function add(fig, J, layer) {
  const P = fig.part, h = FIG_H;
  if (layer === 'back') {
    // the tail: from the back of the neck, down and back; SW streams it
    const u0 = J.neckU - h * 0.05, v0 = J.neckV - h * 0.01;
    fig.capsule(u0, v0, u0 - h * 0.17 + SW.tailU, v0 - h * 0.2 + SW.tailV, h * 0.05, h * 0.04, P.scarfTail);
  } else if (layer === 'head') {
    // hair with volume: a crown over the skull, a fringe down the forehead to the brow, a lock at the temple
    // and a tuft at the back, so the face starts at the brow and not at the crown
    const u = J.headU, v = J.headV, rr = J.headR;
    const C = (/** @type {number[]} */ a, /** @type {number} */ part) => fig.capsule(u + rr * a[0], v + rr * a[1], u + rr * a[2], v + rr * a[3], rr * a[4], rr * a[5], part);
    if (STYLE === 'fringe') {               // the second try: crown, fringe to the brow, temple lock, back tuft
      C([-0.6, 0.62, 0.35, 0.92, 0.42, 0.38], P.hairTop); C([-0.95, 0.35, -0.98, -0.25, 0.26, 0.18], P.hairTop);
      C([0.05, 0.85, 0.72, 0.42, 0.3, 0.2], P.hairFringe); C([0.02, 0.45, 0.06, -0.1, 0.16, 0.12], P.hairFringe);
    } else if (STYLE === 'short') {         // a short neat cut, parted, swept forward over the brow
      C([-0.75, 0.55, 0.3, 0.9, 0.36, 0.32], P.hairTop); C([-0.92, 0.2, -0.9, -0.3, 0.2, 0.14], P.hairTop);
      C([0.2, 0.92, 0.82, 0.6, 0.22, 0.13], P.hairFringe); C([0.0, 0.35, 0.02, -0.05, 0.12, 0.1], P.hairFringe);
    } else if (STYLE === 'messy') {         // tousled: tufts sticking up and back, a ragged fringe
      C([-0.6, 0.62, 0.35, 0.9, 0.4, 0.36], P.hairTop);
      C([-0.55, 0.85, -0.95, 1.25, 0.24, 0.08], P.hairTop); C([-0.05, 1.0, -0.2, 1.42, 0.22, 0.08], P.hairTop);
      C([0.4, 0.9, 0.62, 1.28, 0.2, 0.07], P.hairTop); C([-0.95, 0.4, -1.3, 0.15, 0.2, 0.07], P.hairTop);
      C([0.2, 0.85, 0.85, 0.5, 0.26, 0.1], P.hairFringe); C([0.0, 0.4, 0.05, -0.15, 0.15, 0.1], P.hairFringe);
    } else if (STYLE === 'beanie') {        // a knitted hat down to the brow, hair out under it at the back
      C([-0.95, 0.1, -1.0, -0.4, 0.24, 0.16], P.hairTop); C([0.5, 0.45, 0.8, 0.3, 0.16, 0.1], P.hairFringe);
      C([-0.7, 0.62, 0.45, 0.72, 0.58, 0.52], P.hat);
      C([-0.95, 0.38, 0.85, 0.42, 0.2, 0.2], P.hatCuff);
      C([-0.2, 1.38, -0.2, 1.38, 0.22, 0.22], P.hat);
    } else if (STYLE === 'long') {          // grown out: covers the ear, down to the jaw at the back, a heavy fringe
      C([-0.6, 0.62, 0.35, 0.92, 0.44, 0.4], P.hairTop);
      C([-0.7, 0.5, -0.75, -0.75, 0.38, 0.3], P.hairTop); C([-0.15, 0.4, -0.2, -0.45, 0.24, 0.18], P.hairTop);
      C([0.05, 0.9, 0.85, 0.38, 0.34, 0.22], P.hairFringe);
    }
  } else if (layer === 'body') {
    // satchel at the rear hip, on a strap from the near shoulder
    const bu = J.hipU - h * 0.17, bv = J.hipV + h * 0.07 + SW.bagV;
    fig.capsule(J.shU[0] + h * 0.02, J.shV[0], bu + h * 0.03, bv + h * 0.06, h * 0.018, h * 0.018, P.strap);
    fig.capsule(bu - h * 0.03, bv, bu + h * 0.03, bv, h * 0.065, h * 0.06, P.bag);
    // the scarf round the neck, over the collar
    fig.capsule(J.neckU - h * 0.07, J.neckV, J.neckU + h * 0.06, J.neckV - h * 0.02, h * 0.065, h * 0.06, P.scarf);
  }
}

const makeRig = () => createBiped({ H: FIG_H, head: 0.32, build: 0.9, hem: 0.4, hairLen: 0.02, folds: 2,
  skin: SKIN, top: COAT, legs: PANTS, shoes: SHOES, hair: HAIR, outline: OUT, face: true, brow: HAIR[0],
  light: KEY, z: Z.ACTOR, shadow: false, parts, add });

/** the clips: per row, the frames and what each sets on the pose */
const NaN4 = [NaN, NaN, NaN, NaN];
const CLIPS = [
  { name: 'idle', frames: 4 }, { name: 'walk', frames: 8 }, { name: 'throw', frames: 6 },
  { name: 'jump', frames: 6 }, { name: 'climb', frames: 6 }, { name: 'mantle', frames: 2 },
];
// throw keys: near hand [u, v] as shares of H, bow, crouch px, lean, scarf tail [u, v] px
const THROW = [
  { hand: [-0.30, 0.42], bow: -0.05, crouch: 1, lean: 0, tail: [1, 0] },     // wind-up: back and low
  { hand: [-0.26, 0.80], bow: -0.12, crouch: 1, lean: 0, tail: [2, 1] },     // cocked: behind the head
  { hand: [0.40, 0.86], bow: 0.12, crouch: 0, lean: 0.06, tail: [-2, 1] },   // release: forward and up
  { hand: [0.42, 0.50], bow: 0.24, crouch: 0, lean: 0.04, tail: [-3, 2] },   // follow-through: down in front
  { hand: [0.22, 0.40], bow: 0.10, crouch: 0, lean: 0, tail: [-1, 1] },      // recover
  { hand: [NaN, NaN], bow: 0, crouch: 0, lean: 0, tail: [0, 0] },            // settle
];

const CLIMB_FACE = 9;                                        // px: the wall face in front of the feet anchor while climbing
const WALLS = new URLSearchParams(location.search).has('walls');

// jump: the engine's pose and its phase k, per frame
const JUMP = [['anticipate', 0], ['rise', 0], ['apex', 0], ['fall', 0], ['land', 0], ['land', 0.6]];

/** every cell: { row, col, rig, name } */
const CELLS = [];
if (HAIRS_ON) {
  const PICK = [['idle', 0], ['walk', 2], ['throw', 2]];
  STYLES.forEach((st, k) => PICK.forEach(([clip, f], row) => CELLS.push({ row, col: k * 2, frame: f, clip, style: st, rig: makeRig(), name: `figure:${st}-${clip}` })));
} else {
  CLIPS.forEach((c, row) => { for (let col = 0; col < c.frames; col++) CELLS.push({ row, col, frame: col, clip: c.name, style: STYLE, rig: makeRig(), name: `figure:${c.name}-${col + 1}` }); });
}

/** @param {any} cell */
function pose(cell) {
  const R = cell.rig, p = R.pose, i = cell.frame;
STYLE = cell.style;
  p.yaw = NaN; p.turn = 1; p.bow = 0; p.lean = 0; p.crouch = 0; p.blink = 0; p.breath = 0; p.look = 0;
  for (let k = 0; k < 4; k++) p.hands[k] = NaN4[k];
  SW.tailU = 0; SW.tailV = 0; SW.bagV = 0;
  if (cell.clip === 'idle') {
    p.legs = 'stand'; p.stride = 0;
    p.breath = [0, 1, 1, 0][i];
    p.blink = i === 2 ? 1 : 0;
    SW.tailU = [0, -1, -1, 0][i];
  } else if (cell.clip === 'walk') {
    p.legs = 'walk'; p.stride = i / 8; p.lean = 0.03;
    SW.tailU = -2 - (i % 4 === 1 || i % 4 === 2 ? 1 : 0);   // streams back, a little more on the push
    SW.tailV = i % 4 === 0 ? 1 : 0;                          // lifts on the pass
    SW.bagV = i % 4 === 0 ? 1 : 0;                           // the bag lags the bob
  } else if (cell.clip === 'jump') {
    // the engine's jump poses (createStates): crouch, take-off, apex, fall, land, recover
    const S = cell.S || (cell.S = createStates(R));
    const [name, k] = JUMP[i];
    S.pose(name, k, 1);
    SW.tailU = [0, -1, -2, -1, 1, 0][i]; SW.tailV = [0, -3, 0, 3, 1, 0][i]; SW.bagV = [0, -1, 0, 1, 0, 0][i];
  } else if (cell.clip === 'climb') {
    // side view, face to the wall in front (u +): hand over hand, feet stepping up its face, the body leaning in
    const sn = Math.sin(2 * Math.PI * (i / 6)), hv = 0.62 * FIG_H;
    p.legs = 'free'; p.bow = 0.14; p.crouch = 0.04 * FIG_H; p.toe = 0;
    // hands and toes on ONE vertical face, CLIMB_FACE in front of the feet anchor (hero.gd places him by it)
    p.feet[0] = 0.15 * FIG_H; p.feet[1] = (0.17 + 0.1 * sn) * FIG_H;
    p.feet[2] = 0.15 * FIG_H; p.feet[3] = (0.17 - 0.1 * sn) * FIG_H;
    p.hands[0] = 0.22 * FIG_H; p.hands[1] = hv + (0.16 + 0.12 * sn) * FIG_H;
    p.hands[2] = 0.22 * FIG_H; p.hands[3] = hv + (0.16 - 0.12 * sn) * FIG_H;
    SW.tailU = -1; SW.tailV = -2; SW.bagV = -1;
  } else if (cell.clip === 'mantle') {
    // over the top: hands on the edge and a knee up, then crouched on top before standing
    const hv = 0.62 * FIG_H;
    p.legs = 'free'; p.toe = 0;
    if (i === 0) {
      p.bow = 0.4; p.crouch = 0.06 * FIG_H;
      p.feet[0] = 0.2 * FIG_H; p.feet[1] = 0.3 * FIG_H; p.feet[2] = 0.05 * FIG_H; p.feet[3] = 0.06 * FIG_H;
      p.hands[0] = 0.26 * FIG_H; p.hands[1] = hv + 0.02 * FIG_H; p.hands[2] = 0.22 * FIG_H; p.hands[3] = hv + 0.0 * FIG_H;
    } else {
      p.bow = 0.3; p.crouch = 0.14 * FIG_H;
      p.feet[0] = 0.08 * FIG_H; p.feet[1] = 0; p.feet[2] = -0.07 * FIG_H; p.feet[3] = 0;
      p.hands[0] = 0.16 * FIG_H; p.hands[1] = 0.32 * FIG_H; p.hands[2] = 0.1 * FIG_H; p.hands[3] = 0.3 * FIG_H;
    }
    SW.tailU = -1; SW.tailV = 0;
  } else {
    const k = THROW[i];
    p.legs = 'stand'; p.stride = 0; p.bow = k.bow; p.crouch = k.crouch; p.lean = k.lean;
    p.hands[0] = k.hand[0] * FIG_H; p.hands[1] = k.hand[1] * FIG_H;
    SW.tailU = k.tail[0]; SW.tailV = k.tail[1];
  }
}

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({ seed: 1, view: [W, H], size: [W, H], layers: [{ name: 'surface', z: Z.SURFACE, parallax: 1 }],
      stages: [{ name: 'paper', paint(/** @type {any} */ ctx) {
        if (!PAPER_ON) return;                               // sky only: the cut-out keys on depth 0
        const P = ctx.layers.surface;
        P.brush({ z: Z.WALL, occ: 0 }); P.rect(0, 0, W, H, PAPER[7]);
        P.brush({ z: Z.SURFACE, occ: 0 });
        for (let row = 0; row < CLIPS.length; row++) P.rect(0, row * CELL + CELL - FOOT, W, FOOT, PAPER[5]);
        if (WALLS) for (let c = 0; c < 6; c++) P.rect(c * CELL + 30 + CLIMB_FACE, 4 * CELL, 10, CELL, PAPER[5]);
      } }] });
    app.renderer.setEnvironment(ENV);
    app.renderer.preloadPalette('hero');
    app.setLayers(baked);
  },
  render(/** @type {any} */ r) {
    for (const cell of CELLS) {
      pose(cell);
      cell.rig.build();
      const x = cell.col * CELL + CELL / 2 - 2, y = cell.row * CELL + CELL - FOOT;
      cell.rig.draw(r, x, y);
      actorBoxFrom(cell.name, cell.rig.fig, x, y, r.time);
    }
  },
  time() {},
  inspect: () => ({ warnings: [], cells: CELLS.length, figure: FIG_H }),
  boxes: () => actorBoxes(),
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), ...FRAME, seed: 1,
  scenes: { main: scene }, initial: 'main' });
app.start();
