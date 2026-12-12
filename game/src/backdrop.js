// @ts-check
// Backdrops: one pixelcore scene per backdrop id, built from a plan (backdrops/<id>.plan.json, made by
// `refkit.mjs plan --brief backdrops/<id>.brief.json`). Story scenes only NAME a backdrop; several scenes share one
// and are told apart by light: the mood re-lights the frame every frame (lamps, flicker, ambient), so a choice
// is seen as well as heard. Add a backdrop: write its brief, build its plan, add one line to PLANS below.
import room from '../backdrops/room.plan.json' with { type: 'json' };
import { setFrame, withUrlEnv, bakeScene, blockoutScene, buildPalette, registerPalette, hexToLinear } from '../engine/pixelcore.js';

export const W = 320, H = 180;
/** @type {Record<string, any>} */
export const PLANS = { room };

const clamp01 = (/** @type {number} */ v) => Math.max(0, Math.min(1, v));
/** cheap hash → 0..1, for held-step flicker (deterministic, no Math.random) @param {number} n */
const hash = (n) => { let x = (n | 0) * 374761393; x = (x ^ (x >>> 13)) * 1274126177; return ((x ^ (x >>> 16)) >>> 0) / 4294967296; };

setFrame(W, H);

/**
 * Build the scene factories for createApp. `mood` is read every frame ({ warmth -1..1, tension 0..1 }).
 * @param {{ warmth: number, tension: number }} mood
 */
export function backdropScenes(mood) {
  /** @type {Record<string, (app: any) => any>} */
  const scenes = {};
  /** @type {any} */ let depth = null;   // the renderer takes ONE depth model: every backdrop must share the plane layout
  for (const [id, plan] of Object.entries(PLANS)) {
    const B = blockoutScene(plan, { view: [W, H] });
    depth ||= B.stack.depth;
    registerPalette(`bd_${id}`, buildPalette({ colors: B.colors }));
    const ENV = withUrlEnv(B.stack.apply({ ...B.env, palette: `bd_${id}`, bloom: { halo: 0 }, lights: { dither: 0.02 } }));
    const base = { near: ENV.ambient?.near?.slice(), far: ENV.ambient?.far?.slice(), sun: ENV.sun?.intensity ?? 0 };
    // a lamp with a body (emis) is the warm source; a lamp without one is cold spill (a window, the moon)
    const LIGHTS = B.lamps.map((l, i) => ({ name: `lamp${i + 1}`, ...l, color: hexToLinear(l.color), kind: 'point',
      warm: !!l.emis, base: l.intensity ?? 1, ...(l.emis ? {} : { soft: true, intensity: 0.4 }) }));
    for (const l of LIGHTS) if (l.soft) l.base = l.intensity;

    scenes[id] = (app) => ({
      camera: { x: B.first[0], y: B.first[1] },
      enter() {
        const baked = bakeScene({ layers: B.stack.layers, stages: B.stages, view: [W, H], size: B.size, seed: B.seed });
        app.renderer.setEnvironment(ENV);
        app.renderer.preloadPalette(`bd_${id}`);
        app.setLayers(baked);
      },
      /** @param {any} r */
      render(r) {
        const warm = clamp01(mood.warmth), cold = clamp01(-mood.warmth), t = mood.tension;
        // flicker in held steps (8 per second), only when tense: the lamp is the player's nerve
        const step = Math.floor(r.time * 8);
        const flick = t > 0.35 && hash(step) < (t - 0.35) * 0.5 ? 0.55 + 0.3 * hash(step + 7) : 1;
        for (const l of LIGHTS) {
          const k = l.warm ? (0.75 + 1.5 * warm - 0.55 * cold) * flick : 0.7 + 1.8 * cold - 0.4 * warm;
          r.addLight({ ...l, intensity: l.base * Math.max(0.05, k), radius: l.radius * (l.warm ? 1 + 0.6 * warm - 0.25 * cold : 1 + 0.5 * cold) });
        }
        // the room's shade follows the path: colder and darker on the bad one
        if (base.near && ENV.ambient) {
          const a = 1 - 0.3 * cold + 0.7 * warm;
          for (let i = 0; i < 3; i++) { ENV.ambient.near[i] = base.near[i] * a; ENV.ambient.far[i] = base.far[i] * a; }
          ENV.ambient.near[2] = base.near[2] * (a + 0.6 * cold); ENV.ambient.far[2] = base.far[2] * (a + 0.6 * cold);
          ENV.ambient.near[0] = base.near[0] * (a + 0.5 * warm);
        }
        if (ENV.sun) ENV.sun.intensity = base.sun * (1 + 0.5 * cold);
      },
      inspect: () => ({ backdrop: id, warnings: B.warnings, lamps: LIGHTS.length }),
    });
  }
  return { scenes, depth };
}
