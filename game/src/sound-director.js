// @ts-check
// Reactive sound: one module turns the story's state into the mix. It sits on pixelcore's audio engine
// (buses master / music / ambience / sfx / ui, synth fallbacks for every id, the pack via audio/manifest.json).
//
//   mood.warmth  -1 (cold, bad path) .. +1 (warm, good path)   from the story's `warmth` counter
//   mood.tension  0 .. 1                                         from the scene's `tension`, rising while choices wait
//
// What each one moves:
//   warm  → fire + room-tone beds up, warm pad / arpeggio layers in, low-pass open
//   cold  → wind + rain up, warm layers out, sparse bell, low-pass closes (muffled, distant), everything quieter
//   tension (before a choice) → heartbeat that speeds up, low bowed drone, arpeggio drops out, rain swells
//
// Ids are named for what they are so the sound pack drops in through audio/manifest.json without code changes:
//   beds  amb_rain amb_wind amb_room amb_fire           (synth: rain / wind / hum / fire)
//   spots whatever a scene lists in `sfx` (thunder_far, creak_floor, ...)
//   ui    ui_move ui_select ui_locked
import { createSequencer, registerSynthAlias } from '../engine/pixelcore.js';

// Synth stand-ins until the pack covers an id (a file in audio/manifest.json always wins over these).
for (const [id, recipe, pitch] of /** @type {[string, string, number][]} */ ([
  ['thunder_far', 'explosion', 0.45], ['paper_rustle', 'whoosh', 1.5], ['fire_crackle', 'ignite', 1.4],
  ['creak_floor', 'growl', 0.6], ['ui_locked', 'error', 1],
])) registerSynthAlias(id, recipe, pitch);

const clamp01 = (/** @type {number} */ v) => Math.max(0, Math.min(1, v));
const lerp = (/** @type {number} */ a, /** @type {number} */ b, /** @type {number} */ k) => a + (b - a) * k;
/** glide `cur` toward `to` at `rate` per second @param {number} cur @param {number} to @param {number} rate @param {number} dt */
const glide = (cur, to, rate, dt) => (Math.abs(to - cur) <= rate * dt ? to : cur + Math.sign(to - cur) * rate * dt);

/** small seeded rng (never Math.random: the same run sounds the same) @param {number} seed */
function rng(seed) {
  let a = seed >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

// Music written as data: A minor, 72 bpm, 16th steps. Layers come in and out with mute, never re-trigger.
const BPM = 72;
const TRACKS = {
  pad:    { voice: 'pad',    steps: 'x...............', notes: ['A3', 'F3', 'C4', 'G3'], len: 16, gain: 0.45 },
  pad2:   { voice: 'pad',    steps: 'x...............', notes: ['E4', 'C4', 'G4', 'D4'], len: 16, gain: 0.32 },
  bass:   { voice: 'bass',   steps: 'x.......x.......', notes: ['A1', 'A1', 'F1', 'F1', 'C2', 'C2', 'G1', 'G1'], len: 6, gain: 0.5 },
  pluck:  { voice: 'pluck',  steps: 'x..x..x.x..x..x.', notes: ['A3', 'C4', 'E4', 'C4', 'A3', 'C4', 'E4', 'G4', 'F3', 'A3', 'C4', 'A3', 'F3', 'A3', 'C4', 'E4', 'C4', 'E4', 'G4', 'E4', 'C4', 'E4', 'G4', 'C5', 'G3', 'B3', 'D4', 'B3', 'G3', 'B3', 'D4', 'G4'], gain: 0.28 },
  bell:   { voice: 'bell',   steps: '........x.......' + '................' + '....x...........' + '................', notes: ['E5', 'C5', 'B4', 'A4'], gain: 0.22 },
  drone:  { voice: 'bowed',  steps: 'x...............................', notes: ['A2', 'A2', 'F2', 'E2'], len: 32, gain: 0.34 },
};
const ORDER = /** @type {(keyof typeof TRACKS)[]} */ (Object.keys(TRACKS));

/**
 * @param {any} audio pixelcore audio instance (app.audio)
 * @param {{ seed?: number, warmthScale?: number }} [o]   warmthScale: the story counter value that means fully warm / cold
 */
export function createSoundDirector(audio, o = {}) {
  const rand = rng(o.seed ?? 7);
  const seq = createSequencer({ bpm: BPM, stepsPerBeat: 4, tracks: ORDER.map((k) => ({ ...TRACKS[k], mute: true })) });
  /** @type {Record<string, boolean>} */ const muted = Object.fromEntries(ORDER.map((k) => [k, true]));
  const setLayer = (/** @type {keyof typeof TRACKS} */ k, /** @type {boolean} */ on) => {
    if (muted[k] === !on) return;
    muted[k] = !on; seq.mute(ORDER.indexOf(k), !on);
  };

  /** @type {Record<string, any>} */ const beds = {};
  const BED_IDS = ['amb_rain', 'amb_wind', 'amb_room', 'amb_fire'];
  const bed = (/** @type {string} */ id) => (beds[id] ||= audio.loop(id, { gain: 0.001, fadeIn: 1.5 }));

  // the smoothed mood the picture reads too
  const mood = { warmth: 0, tension: 0 };
  const target = { warmth: 0, tension: 0 };
  let sceneTension = 0, choicesUp = false, choicesSince = 0;
  let mode = /** @type {'title'|'play'|'end'} */ ('title');
  let clock = 0, nextBeat = 0, nextSpot = 4, lastLp = -1, lastBedUpdate = -1;
  /** @type {string[]} */ let spots = [];

  function applyBeds() {
    const w = mood.warmth, warm = clamp01(w), cold = clamp01(-w), t = mood.tension;
    const title = mode === 'title';
    const g = {
      // cold is quieter overall: the rain thins and goes far away, only a thin wind is left
      amb_rain: title ? 0.55 : (0.42 + 0.2 * t - 0.12 * warm) * (1 - 0.45 * cold),
      amb_wind: title ? 0.05 : 0.04 + 0.22 * cold + 0.1 * t,
      amb_room: title ? 0.1 : (0.22 + 0.15 * warm) * (1 - 0.6 * cold),
      amb_fire: title ? 0 : 0.45 * warm,
    };
    // a glide of 2–4 s: the room changes around the player instead of cutting
    for (const id of BED_IDS) bed(id).setGain(Math.max(0.001, /** @type {any} */ (g)[id]), 2.5);
  }

  function applyLayers() {
    const w = mood.warmth, t = mood.tension;
    if (mode === 'title') { setLayer('pad', true); setLayer('bell', true); for (const k of ['pad2', 'bass', 'pluck', 'drone']) setLayer(/** @type {any} */ (k), false); return; }
    if (mode === 'end') { for (const k of ORDER) setLayer(k, k === 'pad' || (k === 'pad2' && w > 0) || (k === 'bell' && w <= 0)); return; }
    setLayer('pad', w > -0.6);
    setLayer('pad2', w > 0.3 && t < 0.6);
    setLayer('bass', w > -0.3);
    setLayer('pluck', w > 0.3 && t < 0.45);
    setLayer('bell', w <= 0.3);
    setLayer('drone', t > 0.45);
  }

  function applyFilter() {
    // cold path: the world goes muffled and far away; tension narrows it a little more
    // log-frequency glide: half cold is already ~4.7 kHz (a linear Hz glide is inaudible until the very end)
    const hz = Math.round(20000 * Math.pow(1100 / 20000, clamp01(-mood.warmth)) * lerp(1, 0.6, clamp01(mood.tension - 0.4)));
    if (Math.abs(hz - lastLp) / Math.max(1, lastLp) > 0.04) { audio.setLowpass(hz, 1.2); lastLp = hz; }
  }

  const api = {
    mood,
    get mode() { return mode; },
    /** title screen: rain, a lone pad and bell */
    title() { mode = 'title'; target.warmth = 0; target.tension = 0; sceneTension = 0; spots = []; applyLayers(); applyBeds(); },
    /**
     * A scene starts. @param {{ tension?: number, sfx?: string[] }} scene @param {Record<string, any>} vars
     */
    enterScene(scene, vars) {
      mode = 'play';
      target.warmth = Math.max(-1, Math.min(1, (Number(vars.warmth) || 0) / (o.warmthScale || 2)));
      sceneTension = clamp01(scene.tension ?? 0.2);
      target.tension = sceneTension * 0.35;          // the text is read calmer; the fork builds it up
      spots = scene.sfx || [];
      nextSpot = clock + 3 + rand() * 5;
      choicesUp = false;
    },
    /** the choices are on screen: tension builds toward the scene's value */
    choicesShown() { choicesUp = true; choicesSince = clock; },
    /** a choice was made: release */
    chose() { choicesUp = false; target.tension = sceneTension * 0.15; audio.play('ui_select'); },
    /** the run ended @param {'warm'|'cold'} kind */
    ending(kind) {
      mode = 'end'; target.tension = 0; spots = [];
      const notes = kind === 'warm' ? ['A4', 'C5', 'E5', 'A5'] : ['E4', 'C4', 'A3'];
      notes.forEach((n, i) => audio.note('bell', n, { gain: kind === 'warm' ? 0.5 : 0.35, delay: i * 0.32 }));
      if (kind === 'cold') audio.note('bowed', 'A2', { len: 3.5, gain: 0.4 });
      applyLayers();
    },
    /** interface sounds, never varied @param {'hover'|'select'|'locked'} kind */
    ui(kind) { audio.play(kind === 'hover' ? 'ui_move' : kind === 'locked' ? 'ui_locked' : 'ui_select'); },
    /** call every fixed tick @param {number} dt */
    update(dt) {
      clock += dt;
      if (choicesUp) target.tension = sceneTension * clamp01(0.35 + (clock - choicesSince) / 7);  // ~7 s to full
      mood.warmth = glide(mood.warmth, target.warmth, 0.35, dt);
      mood.tension = glide(mood.tension, target.tension, choicesUp ? 0.12 : 0.3, dt);

      seq.update(clock, audio);
      applyLayers();
      applyFilter();
      if (clock - lastBedUpdate > 0.5) {
        applyBeds(); lastBedUpdate = clock;
        // cold: the music sits further back too (re-armed while cold; releases by itself when warmth returns)
        const cold = clamp01(-mood.warmth);
        if (cold > 0.05 && mode === 'play') audio.duck(1 - 0.5 * cold, 0.8, 0.4, 1.5);
      }

      // heartbeat: lub-dub, faster and louder with tension
      const te = mood.tension;
      if (te > 0.2 && clock >= nextBeat) {
        const g = 0.25 + 0.55 * te;
        audio.note('kick', 0, { gain: g });
        audio.note('kick', 0, { gain: g * 0.6, delay: 0.17 });
        nextBeat = clock + lerp(1.25, 0.55, clamp01((te - 0.2) / 0.8));
      } else if (te <= 0.2) nextBeat = Math.max(nextBeat, clock);

      // spot sounds: rare, panned, never twice in a row
      if (spots.length && clock >= nextSpot) {
        const id = spots[Math.floor(rand() * spots.length)];
        audio.play(id, { pan: (rand() * 2 - 1) * 0.6, gain: 0.35 + rand() * 0.3 });
        nextSpot = clock + 7 + rand() * 9;
      }
    },
    /** what the checks read */
    stats() { return { mode, mood: { ...mood }, target: { ...target }, layers: ORDER.filter((k) => !muted[k]), lowpass: lastLp, spots }; },
  };
  return api;
}
