// @ts-check
// Leo's game frames: one side-view 18-year-old (40 px) in a grid of 64 px cells, every cell its own rig and its own
// pose, so ONE shot holds every frame: row 0 idle (4), row 1 walk (8), row 2 press (6, the clip is still called
// 'throw': hero.gd plays it on E), row 3 jump (6), row 4 climb (6), row 5 mantle (6). Facing right.
// The cell grid, the feet anchor and the clip order are the game's contract (hero.gd): never change them here.
//   default      sky only (depth 0 round the figure): shoot --view final,depth and key the sky out for Godot
//   ?paper=1     the same frames on paper with cell floors, for looking at
//   ?vest=0      without the corporate vest and the wrist terminal: the finale's Leo, the hoodie alone
import { createApp, setFrame, withUrlEnv, bakeScene, Z, rampFrom, buildPalette, registerPalette,
  createBiped, createStates, sheetEnv, actorBoxFrom, actorBoxes } from './engine/pixelcore.js';

const FRAME = { width: 512, height: 384 };                   // px:size
setFrame(FRAME.width, FRAME.height);
const W = FRAME.width, H = FRAME.height;
const CELL = 64, FOOT = 8;                                   // cell px, feet above the cell's bottom
const FIG_H = 40;
const KEY = /** @type {[number, number]} */ ([-0.25, -0.97]);
const Q = new URLSearchParams(location.search);
const PAPER_ON = Q.get('paper') === '1' || Q.get('paper') === 'dark';
const DARK_ON = Q.get('paper') === 'dark';              // the game's field colour, to judge contrast
const VEST_ON = Q.get('vest') !== '0';
const STYLE = Q.get('hair') || 'leo';

// The concept is charcoal, black and black on a game field of 161a24: copied literally he would be a floating vest.
// So the hoodie is a mid grey with a clearly lighter lit side, the trousers a cooler, lighter navy, the hair has a
// blue-grey top step. The vest is the one loud colour; the terminal the one cold glow.
const SKIN = rampFrom([0x3a2018, 0x7a4632, 0xb87a5a, 0xe0ac86, 0xf8dcc0], 5);
const HOODIE = rampFrom([0x1e2028, 0x2e313a, 0x434752, 0x5c616d, 0x7a808c, 0x9ca2ad], 6);
const PANTS = rampFrom([0x141826, 0x222838, 0x323a4e, 0x465068, 0x5c6884], 5);
const SHOES = rampFrom([0x4e4a44, 0x7e786c, 0xaaa496, 0xd4cfc2], 4);
const HAIR = rampFrom([0x101016, 0x1e1e28, 0x30303e, 0x4a4c5e], 4);
const VEST = rampFrom([0x5e2c06, 0xa04e08, 0xdc7a0c, 0xffa21e, 0xffc65c], 5);
const STRIPE = rampFrom([0x60646c, 0x9a9ea6, 0xcfd2d6, 0xf2f3f4], 4);
const SLATE = rampFrom([0x06303a, 0x06788e, 0x00c4e0, 0x5ef0ff, 0xc8fbff], 5);
const PAPER = rampFrom([0x3a3c44, 0x6c7078, 0xa4a8ae, 0xd4d6d8], 10);
const FIELD = rampFrom([0x0e1118, 0x161a24, 0x222736], 3);
const OUT = 0x0d0b12;
registerPalette('hero', buildPalette({ ramps: [SKIN, HOODIE, PANTS, SHOES, HAIR, VEST, STRIPE, SLATE, PAPER, FIELD] }));
const ENV = withUrlEnv({ palette: 'hero', ...sheetEnv({ key: KEY }) });

const parts = {
  vest: { ramp: VEST, layer: /** @type {'body'} */ ('body') },
  stripe: { ramp: STRIPE, layer: /** @type {'body'} */ ('body') },
  tag: { ramp: STRIPE, layer: /** @type {'body'} */ ('body') },
  hood: { ramp: HOODIE, layer: /** @type {'body'} */ ('body') },
  hairTop: { ramp: HAIR, layer: /** @type {'head'} */ ('head') },
  hairFringe: { ramp: HAIR, layer: /** @type {'head'} */ ('head') },
  slate: { ramp: SLATE, layer: /** @type {'front'} */ ('front') },
};

const US = [0, 0, 0, 0], VS = [0, 0, 0, 0];

/** @param {any} fig @param {any} J @param {string} layer */
function add(fig, J, layer) {
  const P = fig.part, h = FIG_H;
  if (layer === 'head') {
    // messy near-black hair: a crown, tufts up and back, a heavy fringe down to the brow, a lock over the ear
    const u = J.headU, v = J.headV, rr = J.headR;
    const C = (/** @type {number[]} */ a, /** @type {number} */ part) => fig.capsule(u + rr * a[0], v + rr * a[1], u + rr * a[2], v + rr * a[3], rr * a[4], rr * a[5], part);
    if (STYLE === 'leo') {
      C([-0.6, 0.62, 0.35, 0.92, 0.44, 0.4], P.hairTop);
      C([-0.5, 0.85, -0.82, 1.1, 0.24, 0.1], P.hairTop); C([-0.05, 1.0, -0.12, 1.24, 0.22, 0.1], P.hairTop);
      C([0.38, 0.9, 0.6, 1.12, 0.2, 0.08], P.hairTop); C([-0.95, 0.4, -1.16, 0.2, 0.2, 0.09], P.hairTop);
      C([-0.62, 0.45, -0.68, -0.4, 0.32, 0.22], P.hairTop);
      C([0.05, 0.9, 0.86, 0.45, 0.32, 0.18], P.hairFringe); C([0.5, 0.62, 0.8, 0.28, 0.14, 0.07], P.hairFringe);
    } else {                                // 'messy': the earlier tousled try, lighter fringe
      C([-0.6, 0.62, 0.35, 0.9, 0.4, 0.36], P.hairTop);
      C([-0.55, 0.85, -0.95, 1.25, 0.24, 0.08], P.hairTop); C([-0.05, 1.0, -0.2, 1.42, 0.22, 0.08], P.hairTop);
      C([0.4, 0.9, 0.62, 1.28, 0.2, 0.07], P.hairTop); C([-0.95, 0.4, -1.3, 0.15, 0.2, 0.07], P.hairTop);
      C([0.2, 0.85, 0.85, 0.5, 0.26, 0.1], P.hairFringe); C([0.0, 0.4, 0.05, -0.15, 0.15, 0.1], P.hairFringe);
    }
  } else if (layer === 'body') {
    // the torso axis, hip → chest (both current here; the neck is not set yet), and its forward normal
    const du = J.chestU - J.hipU, dv = J.chestV - J.hipV, dl = Math.hypot(du, dv) || 1;
    const au = du / dl, av = dv / dl, nu = av, nv = -au;
    const at = (/** @type {number} */ t, /** @type {number} */ s) => [J.hipU + du * t + nu * s, J.hipV + dv * t + nv * s];
    const quad = (/** @type {number} */ t0, /** @type {number} */ t1, /** @type {number} */ b0, /** @type {number} */ f0, /** @type {number} */ b1, /** @type {number} */ f1, /** @type {number} */ part) => {
      const p = [at(t0, -b0), at(t0, f0), at(t1, f1), at(t1, -b1)];
      for (let k = 0; k < 4; k++) { US[k] = p[k][0]; VS[k] = p[k][1]; }
      fig.poly(US, VS, 4, part);
    };
    if (VEST_ON) {
      // the hi-vis vest wraps the torso from the shoulders to the belly; the hoodie shows below it and at the arms
      quad(0.2, 1.18, 0.11 * h, 0.12 * h, 0.09 * h, 0.09 * h, P.vest);
      quad(0.42, 0.56, 0.118 * h, 0.128 * h, 0.115 * h, 0.125 * h, P.stripe);     // one reflective band round it
      const [tu, tv] = at(0.86, 0.085 * h);
      fig.capsule(tu, tv, tu, tv - 0.03 * h, 0.022 * h, 0.022 * h, P.tag);        // the ID tag on the chest
    }
    // the hood, bunched on the upper back behind the neck
    const [hu, hv] = at(1.2, -0.075 * h);
    fig.capsule(hu - 0.01 * h, hv - 0.01 * h, hu + 0.03 * h, hv + 0.045 * h, 0.06 * h, 0.05 * h, P.hood);
  } else if (layer === 'front' && VEST_ON) {
    // the Metric Slate on the near wrist: a short cyan block three quarters down the forearm
    const eu = J.elU[0], ev = J.elV[0], wu = J.handU[0], wv = J.handV[0];
    const su = eu + (wu - eu) * 0.42, sv = ev + (wv - ev) * 0.42, tu = eu + (wu - eu) * 0.6, tv = ev + (wv - ev) * 0.6;
    fig.capsule(su, sv, tu, tv, 0.028 * h, 0.026 * h, P.slate);
  }
}

const makeRig = () => createBiped({ H: FIG_H, head: 0.32, build: 0.95, hem: 0.37, hairLen: 0, folds: 2,
  skin: SKIN, top: HOODIE, legs: PANTS, shoes: SHOES, hair: HAIR, outline: OUT, face: true, brow: HAIR[0],
  light: KEY, z: Z.ACTOR, shadow: false, parts, add });

/** the clips: per row, the frames (the game's contract: names, counts and order) */
const NaN4 = [NaN, NaN, NaN, NaN];
const CLIPS = [
  { name: 'idle', frames: 4 }, { name: 'walk', frames: 8 }, { name: 'throw', frames: 6 },
  { name: 'jump', frames: 6 }, { name: 'climb', frames: 6 }, { name: 'mantle', frames: 6 },
];
// press keys (row 'throw'; hero.gd fires the experiment on frame 2): near hand [u, v] as shares of H, bow, crouch px, lean
const PRESS = [
  { hand: [0.16, 0.46], bow: 0.02, crouch: 0, lean: 0 },       // the hand comes out of the pocket
  { hand: [0.32, 0.6], bow: 0.06, crouch: 0, lean: 0.02 },     // raised toward the panel
  { hand: [0.44, 0.62], bow: 0.12, crouch: 1, lean: 0.05 },    // press
  { hand: [0.45, 0.61], bow: 0.12, crouch: 1, lean: 0.05 },    // hold
  { hand: [0.28, 0.54], bow: 0.05, crouch: 0, lean: 0.02 },    // back
  { hand: [NaN, NaN], bow: 0, crouch: 0, lean: 0 },            // settle
];

const CLIMB_FACE = 9;                                        // px: the wall face in front of the feet anchor while climbing
// the mantle's frames against the ledge, the contract with hero.gd (MANTLE_D, MANTLE_OVER): d = the ledge's top above
// his feet (m), q = how far over it he has come (0: feet CLIMB_FACE before the face, 1: 0.3 m past the edge)
const MANTLE_AT = [[0.8, 0], [0.55, 0], [0.3, 0], [0.1, 0.67], [0, 1], [0, 1]];
const PXM = 32;                                              // px per m in the game
const ledgeAt = (/** @type {number} */ i) => ({ u: CLIMB_FACE - MANTLE_AT[i][1] * (CLIMB_FACE + 0.3 * PXM), v: MANTLE_AT[i][0] * PXM });
// per frame: bow, crouch (px), feet [u0, v0, u1, v1], hands [u0, v0, u1, v1], in px from the feet anchor (u ahead, v up)
const MANTLE_POSE = [
  { bow: 0.4, crouch: 2.4, feet: [8, 12, 2, 2.4], hands: [10.4, 25.6, 8.8, 24.8] },     // hands on the edge, a knee up the face
  { bow: 0.5, crouch: 1.2, feet: [8, 7, 3, 0], hands: [9.6, 18, 8.6, 17.6] },           // pulling up: elbows in, chest to the edge
  { bow: 0.55, crouch: 1.6, feet: [11, 9.6, 4, 1], hands: [9, 10, 8.4, 9.6] },          // pressing down on the edge, a foot up on top
  { bow: 0.4, crouch: 4, feet: [4, 3.2, -7, -3], hands: [-1, 3.6, -2.2, 3.2] },         // over: weight on the front foot, the back leg trails
  { bow: 0.3, crouch: 5.6, feet: [3.2, 0, -2.8, 0], hands: [6.4, 12.8, 4, 12] },        // crouched on the top
  { bow: 0.15, crouch: 2.4, feet: [3, 0, -3, 0], hands: [5, 16, 3.5, 15] },             // rising
];
const WALLS = Q.has('walls');

// jump: the engine's pose and its phase k, per frame
const JUMP = [['anticipate', 0], ['rise', 0], ['apex', 0], ['fall', 0], ['land', 0], ['land', 0.6]];

/** every cell: { row, col, rig, name } */
const CELLS = [];
CLIPS.forEach((c, row) => { for (let col = 0; col < c.frames; col++) CELLS.push({ row, col, frame: col, clip: c.name, rig: makeRig(), name: `figure:${c.name}-${col + 1}` }); });

/** @param {any} cell */
function pose(cell) {
  const R = cell.rig, p = R.pose, i = cell.frame;
  p.yaw = NaN; p.turn = 1; p.bow = 0; p.lean = 0; p.crouch = 0; p.blink = 0; p.breath = 0; p.look = 0;
  for (let k = 0; k < 4; k++) p.hands[k] = NaN4[k];
  if (cell.clip === 'idle') {
    // tired: hands in the hoodie pocket, a slight slouch
    p.legs = 'stand'; p.stride = 0; p.bow = 0.05;
    p.breath = [0, 1, 1, 0][i];
    p.blink = i === 2 ? 1 : 0;
    p.hands[0] = 0.12 * FIG_H; p.hands[1] = 0.42 * FIG_H;
    p.hands[2] = 0.06 * FIG_H; p.hands[3] = 0.42 * FIG_H;
  } else if (cell.clip === 'walk') {
    p.legs = 'walk'; p.stride = i / 8; p.lean = 0.03;
  } else if (cell.clip === 'jump') {
    // the engine's jump poses (createStates): crouch, take-off, apex, fall, land, recover
    const S = cell.S || (cell.S = createStates(R));
    const [name, k] = JUMP[i];
    S.pose(name, k, 1);
  } else if (cell.clip === 'climb') {
    // side view, face to the wall in front (u +): hand over hand, feet stepping up its face, the body leaning in
    const sn = Math.sin(2 * Math.PI * (i / 6)), hv = 0.62 * FIG_H;
    p.legs = 'free'; p.bow = 0.14; p.crouch = 0.04 * FIG_H; p.toe = 0;
    // hands and toes on ONE vertical face, CLIMB_FACE in front of the feet anchor (hero.gd places him by it)
    p.feet[0] = 0.15 * FIG_H; p.feet[1] = (0.17 + 0.1 * sn) * FIG_H;
    p.feet[2] = 0.15 * FIG_H; p.feet[3] = (0.17 - 0.1 * sn) * FIG_H;
    p.hands[0] = 0.22 * FIG_H; p.hands[1] = hv + (0.16 + 0.12 * sn) * FIG_H;
    p.hands[2] = 0.22 * FIG_H; p.hands[3] = hv + (0.16 - 0.12 * sn) * FIG_H;
  } else if (cell.clip === 'mantle') {
    // over the top, in six: hands on the edge, pull, press, a foot up and over, crouched on top, rising.
    // Each frame is drawn against the ledge where hero.gd has it at that moment (MANTLE_AT: its top and edge
    // relative to the feet anchor), so the hands stay on the edge while the body moves up and over it.
    const k = MANTLE_POSE[i];
    p.legs = 'free'; p.toe = 0; p.bow = k.bow; p.crouch = k.crouch;
    [p.feet[0], p.feet[1], p.feet[2], p.feet[3]] = k.feet;
    [p.hands[0], p.hands[1], p.hands[2], p.hands[3]] = k.hands;
  } else {
    const k = PRESS[i];
    p.legs = 'stand'; p.stride = 0; p.bow = k.bow; p.crouch = k.crouch; p.lean = k.lean;
    p.hands[0] = k.hand[0] * FIG_H; p.hands[1] = k.hand[1] * FIG_H;
  }
}

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({ seed: 1, view: [W, H], size: [W, H], layers: [{ name: 'surface', z: Z.SURFACE, parallax: 1 }],
      stages: [{ name: 'paper', paint(/** @type {any} */ ctx) {
        if (!PAPER_ON) return;                               // sky only: the cut-out keys on depth 0
        const P = ctx.layers.surface;
        P.brush({ z: Z.WALL, occ: 0 }); P.rect(0, 0, W, H, DARK_ON ? FIELD[1] : PAPER[7]);
        P.brush({ z: Z.SURFACE, occ: 0 });
        for (let row = 0; row < CLIPS.length; row++) P.rect(0, row * CELL + CELL - FOOT, W, FOOT, DARK_ON ? FIELD[2] : PAPER[5]);
        if (WALLS) for (let c = 0; c < 6; c++) P.rect(c * CELL + 30 + CLIMB_FACE, 4 * CELL, 10, CELL, PAPER[5]);
        if (WALLS) for (let c = 0; c < 6; c++) {                // the ledge each mantle frame is drawn against
          const L = ledgeAt(c), top = Math.round(5 * CELL + CELL - FOOT - L.v), x0 = c * CELL + 30 + Math.round(L.u);
          P.rect(x0, top, (c + 1) * CELL - x0, 6 * CELL - top, PAPER[5]);
        }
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
