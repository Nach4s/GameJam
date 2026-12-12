// @ts-check
// The field's backdrop: the left page of an open textbook standing behind the desk at night, a desk lamp on the
// left lighting the page and the desk top. 640×360 = the game's field (32 px = 1 m), the desk top at y = 308.
// Shoot --view final at 1× straight into godot/art/page.png: Godot draws it under every level.
// Nothing here depends on a level: the stack, the ruler, the cup and their shadows are drawn by the game.
import { createApp, setFrame, withUrlEnv, bakeScene, rampFrom, buildPalette, registerPalette, hexToLinear, mixRamps,
  shapeRect, shapeEllipse, shapePoly, shapeCurve, shapeOp, paintSurface, formRound, formBevel, formFlat,
  patternOf, patternSum } from './engine/pixelcore.js';

const W = 640, H = 360, GY = 308;
setFrame(W, H);

// ---------------------------------------------------------------- ramps (dark → light, unlit mid-tones)
const PAPER = rampFrom([0x16141a, 0x2a2628, 0x423c38, 0x5c5448, 0x786c58, 0x968868, 0xb4a47e], 9);  // the page at night
const EDGE = rampFrom([0x100e12, 0x2a2624, 0x4a443c, 0x6e6656, 0x968a70], 6);                      // page edges in the block
const ROOM = rampFrom([0x08090e, 0x10131c, 0x1a1e2a, 0x262c3c], 4);                                 // the dark room
const WOOD = rampFrom([0x1e120c, 0x3e2616, 0x643e22, 0x8a5a32, 0xb07c48, 0xd0a068], 7);              // the desk (as props)
const MUSTARD = rampFrom([0x241a08, 0x4c3a12, 0x7a601e, 0xa8862e, 0xd2b050], 6);
const ENAMEL = rampFrom([0x0a1410, 0x16261e, 0x24402e, 0x386046, 0x56866a], 6);                     // the lamp: green enamel
const BRASS = rampFrom([0x2a1e0c, 0x5a4218, 0x8c6c2c, 0xbc9c4c, 0xe6cc80], 6);
const BULB = rampFrom([0x8a6a3a, 0xd8b070, 0xfff0c8, 0xfffaea], 4);

const LAMP_RGB = [1.0, 0.74, 0.44];
const LAMP = { name: 'lamp', kind: 'point', x: 74, y: 212, radius: 520, intensity: 1.7, color: LAMP_RGB, soft: true };
const KEYED = mixRamps([PAPER, WOOD, EDGE], [LAMP_RGB, [0.5, 0.56, 0.75]], { litClamp: 0.72, steps: 8 });
registerPalette('page', buildPalette({ ramps: [PAPER, EDGE, ROOM, WOOD, MUSTARD, ENAMEL, BRASS, BULB, ...KEYED] }));

const ENV = withUrlEnv({
  palette: 'page',
  sky: { top: [0.01, 0.012, 0.02], bottom: [0.01, 0.012, 0.02] },
  ambient: { near: [0.13, 0.14, 0.19], far: [0.13, 0.14, 0.19] },       // a cool night fill from the room
  sun: { dir: [0.25, 0.97], color: [0.55, 0.62, 0.85], intensity: 0.32,   // moonlight from above: the props' key
    cast: { floor: 0, floorFar: 0 }, shadowStrength: 0, cookie: { contrast: 0, speed: 0 } },
  gi: { sky: [0, 0, 0], skyBelow: 0, emissiveGain: 1 },
  bloom: { threshold: 0.92, intensity: 0.35, radius: 3, halo: 0 },
  lights: { dither: 0.02 },
  frame: [0.02, 0.02, 0.025], litClamp: 0.72, toe: [0.02, 0.02, 0.03],
});
const LIGHTS = [{ ...LAMP, color: LAMP_RGB }];

// ---------------------------------------------------------------- the page
/** @param {any} pb */
function paintPage(pb) {
  // the room beyond the book, seen only past the gutter's dark
  paintSurface(pb, shapeRect(0, 0, W, H), formFlat(), { ramp: ROOM, body: 1, occ: 0 }, { z: 0.9 });
  // the left page: flat to x 560, then curving down into the gutter at the right edge (its face turns away from the lamp)
  const flat = shapeRect(0, 0, 560, GY);
  const paper = patternSum(patternOf('grain', { align: 'none', seed: 11 }), patternOf('streaks', { along: 'v', amount: 0.25, seed: 4 }));
  paintSurface(pb, flat, formFlat({ origin: [0, 0] }), { ramp: PAPER, body: 4, pattern: paper, occ: 0 }, { z: 0.7 });
  const curl = shapeRect(560, 0, 76, GY);
  paintSurface(pb, curl, formRound({ of: 'cylinder', box: [484, 0, 156, GY], bands: 5 }), { ramp: PAPER, body: 4, pattern: paper, occ: 0 }, { z: 0.72 });
  // the gutter: the page block's edges showing as thin layers where the pages meet the spine
  for (let i = 0; i < 4; i++) {
    const g = shapeRect(636 + i, 0, 1, GY);
    paintSurface(pb, g, formFlat(), { ramp: EDGE, body: i % 2 ? 0 : 1, occ: 0 }, { z: 0.76 });
  }
  // a printed rule under the running head and a figure frame, quiet ink (no text: it would not read at this size)
  for (const [x, y, w, h] of [[24, 14, 520, 1], [24, 300, 520, 1]]) {
    paintSurface(pb, shapeRect(x, y, w, h), formFlat(), { ramp: PAPER, body: 2, occ: 0 }, { z: 0.69 });
  }
}

// ---------------------------------------------------------------- the desk (as props/deskw, now under the lamp)
/** @param {any} pb */
function paintDesk(pb) {
  const top = shapeRect(0, GY, W, 12);
  paintSurface(pb, top, formBevel(top, { width: 3, profile: 'round' }),
    { ramp: WOOD, body: 4, pattern: patternOf('streaks', { along: 'u', seed: 3 }), wear: 0.15, occ: 0 }, { z: 0.5 });
  const apron = shapeRect(0, GY + 12, W, H - GY - 12);
  paintSurface(pb, apron, formFlat({ origin: [0, GY + 12] }),
    { ramp: WOOD, body: 2, pattern: patternOf('boards', { along: 'v', cell: 44, seed: 7 }), occ: 0 }, { z: 0.56 });
  for (const dx of [88, 448]) {
    const drawer = shapeRect(dx, GY + 16, 104, 26);
    paintSurface(pb, drawer, formBevel(drawer, { width: 2, profile: 'bevel' }), { ramp: WOOD, body: 3, occ: 0 }, { z: 0.54 });
    const knob = shapeEllipse(dx + 52, GY + 29, 3, 3);
    paintSurface(pb, knob, formRound({ of: 'sphere', box: [dx + 49, GY + 26, 7, 7] }), { ramp: MUSTARD, body: 3, occ: 0, light: { gloss: 0.5 } }, { z: 0.52 });
  }
}

// ---------------------------------------------------------------- the desk lamp, left of the play area (x < 90)
/** @param {any} pb */
function paintLamp(pb) {
  // a domed base on the desk top
  const base = shapeOp(shapeEllipse(30, GY, 20, 7), shapeRect(0, GY, 64, 10), 'sub');
  paintSurface(pb, base, formRound({ of: 'dome', box: [10, GY - 7, 41, 8] }), { ramp: ENAMEL, body: 3, occ: 0, light: { gloss: 0.6 } }, { z: 0.46 });
  // two arm segments with a brass joint: up from the base, then forward to the head
  const arm1 = shapeCurve([[30, GY - 6], [24, 256]], { width: 3 });
  const arm2 = shapeCurve([[24, 256], [52, 196]], { width: 3 });
  for (const a of [arm1, arm2]) paintSurface(pb, a, formFlat(), { ramp: BRASS, body: 3, occ: 0, light: { gloss: 0.5 } }, { z: 0.45 });
  paintSurface(pb, shapeEllipse(24, 256, 3, 3), formRound({ of: 'sphere', box: [21, 253, 7, 7] }), { ramp: BRASS, body: 3, occ: 0, light: { gloss: 0.6 } }, { z: 0.44 });
  // the shade: a cone tipped down and right, its mouth toward the page's middle
  const shade = shapePoly([[46, 186], [58, 178], [92, 206], [74, 224]]);
  paintSurface(pb, shade, formBevel(shade, { width: 3, profile: 'round' }), { ramp: ENAMEL, body: 3, occ: 0, light: { gloss: 0.6 } }, { z: 0.43 });
  // the bulb in the mouth, a real light (emissive) with the point light at its place
  const bulb = shapeEllipse(84, 216, 4, 3);
  paintSurface(pb, bulb, formRound({ of: 'sphere', box: [80, 213, 9, 7] }), { ramp: BULB, body: 2, occ: 0, emis: 120 }, { z: 0.42 });
}

const scene = (/** @type {any} */ app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({ seed: 3, view: [W, H], size: [W, H], layers: [{ name: 'surface', z: 0.5, parallax: 1 }],
      stages: [{ name: 'page', paint(/** @type {any} */ ctx) {
        const P = ctx.layers.surface;
        paintPage(P); paintDesk(P); paintLamp(P);
      } }] });
    app.renderer.setEnvironment(ENV);
    app.renderer.preloadPalette('page');
    app.setLayers(baked);
  },
  /** @param {any} r */
  render(r) { for (const l of LIGHTS) r.addLight(l); },
  time() {},
  inspect: () => ({ warnings: [], lamps: LIGHTS.length }),
  boxes: () => [{ name: 'lamp', x: 8, y: 176, w: 90, h: 134 }, { name: 'gutter', x: 560, y: 0, w: 80, h: 308 }],
});

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: W, height: H,
  seed: 3, scenes: { main: scene }, initial: 'main' });
const px = /** @type {any} */ (globalThis).__px;
if (px) px.lights = () => LIGHTS;
app.start();
