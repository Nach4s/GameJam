// @ts-check
// A loop or a film (`new-project --kind loop` or film copies this file as main.js): the still page plus a loop
// length T and the plan's motion rows as movers under ONE life manager.
//   turn             the shape's px turn on their centre: whole turns per loop, each step held whole frames at 60,
//                    30 and 25 fps where the turn allows (never 3, 3, 4). A flat face is ONE tone at every step:
//                    a shape that is not a plane or round turns as a BAR in three facets
//   warp, flow, move its rows shift in the scene's ONE wind, the foot pinned (pin: 'top' for a thing that hangs;
//                    thin cloth pinned on a pole is createWaveCloth, not a warp)
//   cycle, flicker   yours to write: inspect().todo names them
// Every period divides T: `record.mjs … --seconds <T> --check` says so. A film lists its beats; a mover on a
// plane under 8 % of the frame is not worth one.
import plan from './plan.json' with { type: 'json' };
import { createApp, setFrame, withUrlEnv, STEP, bakeScene, blockoutScene, buildPalette, registerPalette, hexToLinear,
  createWind, createLife, createField, createPart, createWarp, liftArt, planShapeBox,
  shapeOf, formOf, materialOf, paintSurface, rampFrom, createParticles, createWeather, cycle, wave } from './engine/pixelcore.js';
import { DETAIL_COLORS, detailStage, createLive, RAIN } from './detail.js';
const RAIN_ON = new URLSearchParams(globalThis.location?.search ?? '').get('rain') !== '0';
// ?fast=0: no rain, drone, tether pulses or scan bar: the game draws those at 60 fps over the 12 fps loop
const FAST_ON = new URLSearchParams(globalThis.location?.search ?? '').get('fast') !== '0';

const T = 4;  // THE LOOP, seconds (48 frames at 12 fps for Godot)
const [W, H] = plan.size, S = setFrame(W, H);
const SHAPES = /** @type {any[]} */ (plan.shapes), TURNS = (plan.motion ?? []).map((/** @type {any} */ m) => m.op === 'turn' && m.shape);
const B = blockoutScene({ ...plan, shapes: SHAPES.map((s) => {
  const b = planShapeBox(s.shape);
  return !b || !TURNS.includes(s.id) || /plane|round/.test(s.form?.kind) ? s : { ...s, form: { kind: 'round', of: b[2] * W < b[3] * H ? 'cylinder' : 'cylinderX', bands: 3 } };
}) }, { view: [W, H], paint: { shapeOf, formOf, materialOf, paintSurface } });
registerPalette('plan', buildPalette({ colors: [...B.colors, ...DETAIL_COLORS] }));
// loop: T: the engine's own drifts repeat too. Lamp bodies at emissive 90–130, no bloom halo.
const ENV = withUrlEnv(B.stack.apply({ ...B.env, palette: 'plan', loop: T, bloom: { halo: 0 }, lights: { dither: 0.02 } }));
/** The plan's lamps. One on a pane or opening that lies on a wall is SOFT at .3: plain, its pool is hard rings (ref.mjs light 7). */
const LIGHTS = B.lamps.map((l, i) => {
  const [w, h] = B.layerBox[l.layer], on = [0, 0];
  for (const s of SHAPES) {
    const b = B.layerOf[s.plane] === l.layer && !s.figure && planShapeBox(s.shape), u = b && l.x / w - b[0], v = b && l.y / h - b[1];
    if (b && u >= 0 && u <= b[2] && v >= 0 && v <= b[3]) on[/light|opening/.test(s.role) ? 0 : 1]++;
  }
  return { name: `lamp${i + 1}`, ...l, color: hexToLinear(l.color), kind: 'point', ...(on[0] && on[1] ? { soft: true, intensity: 0.3 } : {}) };
});

/** Steps in a turn: the count nearest 24 whose hold is a multiple of 12 ticks (whole frames at 60, 30 and 25 fps),
 *  else of 2, else of one. @param {number} frames ticks per turn */
function turnSteps(frames) {
  for (const unit of [12, 2, 1]) {
    let best = 0;
    for (let n = 12; n <= 40; n++) if (frames % (n * unit) === 0 && Math.abs(n - 24) < Math.abs(best - 24)) best = n;
    if (best) return best;
  }
  return 24;
}

/** The plan's motion rows as kits. @param {any} baked @param {any} events */
function createMovers(baked, events) {
  const wind = createWind({ x: S.len(10), gust: S.len(16), seed: B.seed, loop: T });
  const ps = createParticles({ capacity: 512, seed: 5 });
  const life = createLife({ wind, particles: ps, events, view: [W, H], seed: B.seed, loop: T, layers: B.stack });
  // rain at two depths, dim and sparse: the play band must stay readable; no splashes (they would break the seam)
  if (RAIN_ON && FAST_ON) life.add(createWeather(ps, { kind: 'rain', density: 0.6, splash: false, colors: [RAIN[1], RAIN[2]],
    sheets: [{ parallax: 1, share: 0.45 }, { parallax: 0.6, share: 0.55 }] }));
  const air = life.add(createField('wind', { amp: S.len(3) }));
  /** @type {any[]} */ const turns = [], todo = [];
  for (const m of B.motion) {
    const layer = baked.buffers[m.layer], plane = B.stack.planes.find((p) => p.name === m.layer), [x, y, w, h] = m.box;
    if (!layer) continue;
    const on = { layer, name: m.layer, ...(plane ? { plane } : {}) };
    if (m.op === 'turn') {
      const frames = Math.round((T * 60) / Math.max(1, Math.round(T / (m.period ?? T)))), n = turnSteps(frames);
      turns.push({ n, hold: frames / n, part: life.add(createPart({ ...on, art: liftArt(layer, x, y, w, h), x: x + (w >> 1), y: y + (h >> 1), pivot: [w >> 1, h >> 1], angles: n })) });
    } else if (m.op === 'cycle' || m.op === 'flicker') todo.push(m.shape);
    else life.add(createWarp({ ...on, x, y, w, h, field: air, pin: 'bottom', amp: m.amp }));
  }
  return { life, turns, todo };
}

/** @type {ReturnType<typeof createMovers>} */ let M;
const LIVE = createLive(plan, W, H, T, FAST_ON);
/** @param {any} app */
const scene = (app) => {
  let tick = 0;
  /** dt 0 places the movers: frame 0 */
  const step = (/** @type {number} */ dt) => {
    if (dt > 0) tick++;
    for (const t of M.turns) t.part.turnTo((Math.floor(tick / t.hold) % t.n) * (360 / t.n));
    M.life.update(dt, scene.camera);
  };
  const scene = {
    camera: { x: B.first[0], y: B.first[1] },
    enter() {
      const baked = bakeScene({ layers: B.stack.layers, stages: [...B.stages, detailStage(B, W, H)], view: [W, H], size: B.size, seed: B.seed });
      app.renderer.setEnvironment(ENV);
      app.renderer.preloadPalette('plan');
      app.setLayers(baked);
      M = createMovers(baked, app.events);
      step(0);
    },
    update() { step(STEP); },
    /** @param {number} t */
    time(t) { M.life.reset(); tick = 0; for (let i = 0, n = Math.round(t / STEP); i < n; i++) step(STEP); step(0); },
    /** @param {any} r */
    render(r) {
      M.life.draw(r.batch, 0, r.camera);
      M.life.draw(r.batch, 1);
      M.life.drawFx(r.fx);
      M.life.lights(r);
      for (const l of LIGHTS) r.addLight(l);
    },
    inspect: () => ({ warnings: [...B.warnings, ...M.life.warnings], lamps: LIGHTS.length, motion: B.motion.length, todo: M.todo, regions: B.regions.length, loop: T, life: { ...M.life.stats } }),
    boxes: () => B.figures.map((f) => ({ name: f.id, x: f.box[0], y: f.box[1], w: f.box[2], h: f.box[3] })),
  };
  return scene;
};

const app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')), width: W, height: H,
  seed: B.seed, rendererOptions: { depth: B.stack.depth }, scenes: { main: scene }, initial: 'main' });
const px = /** @type {any} */ (globalThis).__px;
if (px) { px.life = () => (M ? M.life.stats : null); px.lights = () => LIGHTS; }
app.start();
