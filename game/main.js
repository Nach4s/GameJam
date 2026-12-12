// @ts-check
// Wiring: story engine (logic) + backdrops (pixelcore light) + sound director (Web Audio) + DOM text UI.
// The text is DOM, not the pixel font: pixelcore's font has no Cyrillic. Everything else is the engine's.
import story from './story/story.js';
import { createStory } from './src/story-engine.js';
import { createImageStage, W, H } from './src/stage.js';
import { createSoundDirector } from './src/sound-director.js';
import { pathMapSvg } from './src/pathmap.js';
import { createApp, createAudio } from './engine/pixelcore.js';

const KEY = 'nisjam.v1';
const $ = (/** @type {string} */ id) => /** @type {HTMLElement} */ (document.getElementById(id));

// ---- persistence (itch runs the page in an iframe: storage can throw, so every access is guarded)
const store = {
  get(/** @type {string} */ k, /** @type {any} */ dflt) { try { const v = localStorage.getItem(`${KEY}.${k}`); return v ? JSON.parse(v) : dflt; } catch { return dflt; } },
  set(/** @type {string} */ k, /** @type {any} */ v) { try { localStorage.setItem(`${KEY}.${k}`, JSON.stringify(v)); } catch { /* private mode */ } },
  del(/** @type {string} */ k) { try { localStorage.removeItem(`${KEY}.${k}`); } catch { /* */ } },
};
/** @type {{ scenes: string[], edges: string[], endings: string[] }} */
const seen = store.get('seen', { scenes: [], edges: [], endings: [] });
function remember() {
  const s = runner.state;
  for (const h of s.history) {
    if (!seen.scenes.includes(h.scene)) seen.scenes.push(h.scene);
    if (h.to && !seen.edges.includes(`${h.scene}>${h.to}`)) seen.edges.push(`${h.scene}>${h.to}`);
  }
  if (s.ending) {
    if (!seen.endings.includes(s.ending)) seen.endings.push(s.ending);
    const last = s.history[s.history.length - 1];
    if (last && !seen.edges.includes(`${last.scene}>ending:${s.ending}`)) seen.edges.push(`${last.scene}>ending:${s.ending}`);
  }
  store.set('seen', seen);
}

// ---- engine pieces
const runner = createStory(/** @type {any} */ (story));
const mood = { warmth: 0, tension: 0 };
const params = new URLSearchParams(location.search);
const BAKE = params.get('bake');                       // tools/bake.sh: a fixed mood, no UI, the live renderer
const firstBg = params.get('bd') || (typeof story.scenes[story.start].bg === 'string' ? story.scenes[story.start].bg : 'room');
const AUDIO = { manifestUrl: 'audio/manifest.json', storageKey: `${KEY}.audio` };  // the pack goes through this manifest

/** @type {any} */ let director = null;
/** @type {any} */ let stage = null;
/** @type {any} */ let audio = null;
/** @type {any} */ let app = null;
const tick = () => { if (!director || BAKE !== null) return; director.update(1 / 60); mood.warmth = director.mood.warmth; mood.tension = director.mood.tension; };

if (params.has('live') || BAKE !== null) {
  // live pixelcore light. If WebGL fails (default Chrome on Windows does, see stage.js), fall back to the images.
  try {
    const { backdropScenes } = await import('./src/backdrop.js');
    const { scenes, depth } = backdropScenes(mood);
    if (BAKE !== null) { mood.warmth = Number(BAKE) || 0; mood.tension = 0; }
    app = await createApp({ canvas: /** @type {HTMLCanvasElement} */ ($('view')), width: W, height: H,
      scenes, initial: firstBg, rendererOptions: { depth }, audio: AUDIO, onTick: tick });
    audio = app.audio;
    let current = firstBg;
    stage = { kind: 'live', async setBackdrop(/** @type {any} */ bg) { if (typeof bg === 'string' && scenes[bg] && bg !== current) { current = bg; await app.switchTo(bg); } }, update() {} };
    app.start();
  } catch (e) {
    console.warn('[stage] live renderer failed, using baked frames:', /** @type {Error} */ (e).message);
    $('err').textContent = '';
    app = null;
  }
}
if (!stage) {
  $('view').style.display = 'none';
  stage = createImageStage($('stage'));
  audio = createAudio(AUDIO);
  // fixed 60 Hz tick from rAF (the director's glides and the sequencer are written per tick)
  let acc = 0, last = performance.now(), t0 = last;
  const frame = (/** @type {number} */ now) => {
    acc += Math.min(0.25, (now - last) / 1000); last = now;
    while (acc >= 1 / 60) { tick(); acc -= 1 / 60; }
    stage.update(mood, (now - t0) / 1000);
    requestAnimationFrame(frame);
  };
  requestAnimationFrame(frame);
}
director = createSoundDirector(audio, { seed: 11, warmthScale: /** @type {any} */ (story).warmthScale || 2 });
audio.setVolume('music', 0.55);    // synth music sits under the room; tune by ear / LUFS once files exist

// ---- screens
const show = (/** @type {string} */ id) => { for (const s of document.querySelectorAll('.screen')) s.classList.toggle('on', s.id === id); };
const fade = (/** @type {number} */ to) => new Promise((res) => { $('fade').style.opacity = String(to); setTimeout(res, 820); });
const setBackdrop = (/** @type {any} */ bg) => stage.setBackdrop(bg ?? firstBg);
await setBackdrop(firstBg);

function titleScreen() {
  director.title();
  const save = store.get('save', null);
  /** @type {HTMLButtonElement} */ ($('btn-continue')).style.display = save && !save.ending ? '' : 'none';
  const total = Object.keys(story.endings).length;
  $('title-meta').textContent = seen.endings.length ? `Концовок найдено: ${seen.endings.length} из ${total}` : '';
  show('title');
}

// ---- the story box
let typing = /** @type {null | (() => void)} */ (null);
async function playScene() {
  const sc = runner.scene;
  await setBackdrop(sc.bg);
  director.enterScene(sc, runner.state.vars);
  document.body.classList.toggle('cold', (Number(runner.state.vars.warmth) || 0) < 0);
  show('play');
  const lines = $('lines'), choices = $('choices');
  lines.innerHTML = ''; choices.innerHTML = ''; $('hint').textContent = '';
  for (const text of runner.lines()) await typeLine(lines, text);
  if (runner.state.ending) { await waitAdvance('нажми, чтобы продолжить'); return endScreen(); }
  showChoices();
}

/** typewriter: the full text is laid out first (no jumping words), then revealed; a click completes it */
function typeLine(/** @type {HTMLElement} */ host, /** @type {string} */ text) {
  return new Promise((done) => {
    const p = document.createElement('p'); host.appendChild(p);
    const vis = document.createElement('span'), rest = document.createElement('span');
    rest.style.visibility = 'hidden'; rest.textContent = text; p.append(vis, rest);
    let i = 0;
    const timer = setInterval(() => {
      i++; vis.textContent = text.slice(0, i); rest.textContent = text.slice(i);
      if (i >= text.length) finish();
    }, 26);
    function finish() { clearInterval(timer); vis.textContent = text; rest.textContent = ''; typing = null; setTimeout(done, 180); }
    typing = finish;
  });
}

function waitAdvance(/** @type {string} */ hint) {
  $('hint').textContent = hint;
  return new Promise((res) => { advanceWait = () => { advanceWait = null; $('hint').textContent = ''; res(undefined); }; });
}
let advanceWait = /** @type {null | (() => void)} */ (null);

function showChoices() {
  const host = $('choices');
  host.innerHTML = '';
  const list = runner.choices();
  list.forEach((c, n) => {
    const b = document.createElement('button');
    b.innerHTML = `<span class="k">${n + 1}</span>`;
    b.append(c.text);
    if (!c.enabled) {
      b.disabled = true;
      if (c.locked) { const w = document.createElement('span'); w.className = 'why'; w.textContent = `— ${c.locked}`; b.append(w); }
    }
    b.addEventListener('mouseenter', () => { if (!b.disabled) director.ui('hover'); });
    b.addEventListener('click', () => pick(c.index));
    host.appendChild(b);
  });
  $('hint').textContent = 'цифры 1–9 или мышь';
  director.choicesShown();
  choiceReady = true;
}

let busy = false, choiceReady = false;   // a pick only counts once the choices are on screen (no blind key-repeat picks)
async function pick(/** @type {number} */ index) {
  if (busy || !choiceReady) return;
  const c = runner.choices().find((x) => x.index === index);
  if (!c || !c.enabled) { director.ui('locked'); return; }
  busy = true; choiceReady = false;
  director.chose();
  runner.choose(index);
  store.set('save', runner.state);
  remember();
  $('choices').innerHTML = '';
  await fade(1); $('fade').style.transition = 'opacity .8s ease';
  const p = playScene();
  setTimeout(() => fade(0), 60);
  busy = false;
  await p;
}

function endScreen() {
  const e = runner.state.ending, card = story.endings[e] || { title: e, text: '' };
  const warm = card.tone ? card.tone === 'warm' : (Number(runner.state.vars.warmth) || 0) > 0;
  director.ending(warm ? 'warm' : 'cold');
  remember();
  store.del('save');
  $('end-title').textContent = card.title;
  $('end-title').style.color = warm ? 'var(--warm)' : 'var(--cold)';
  $('end-text').textContent = card.text;
  const total = Object.keys(story.endings).length;
  $('end-count').textContent = `Концовок найдено: ${seen.endings.length} из ${total}` + (seen.endings.length < total ? ' — другие пути ещё закрыты знаком «?»' : ' — все!');
  $('mapwrap').innerHTML = pathMapSvg(/** @type {any} */ (story), runner.state, seen);
  show('end');
}

async function newRun() {
  runner.restart();
  store.set('save', runner.state);
  remember();
  await fade(1);
  const p = playScene();
  setTimeout(() => fade(0), 60);
  await p;
}

// ---- input
$('btn-new').addEventListener('click', () => { director.ui('select'); newRun(); });
$('btn-continue').addEventListener('click', async () => { director.ui('select'); runner.load(store.get('save', null)); await fade(1); const p = playScene(); setTimeout(() => fade(0), 60); await p; });
$('btn-again').addEventListener('click', () => { director.ui('select'); newRun(); });
$('btn-menu').addEventListener('click', () => { director.ui('select'); titleScreen(); });
$('btn-credits').addEventListener('click', async () => {
  director.ui('select');
  try { const r = await fetch('audio/CREDITS.md'); if (r.ok) $('credits-text').textContent = await r.text(); } catch { /* keep the default text */ }
  show('credits');
});
$('btn-credits-back').addEventListener('click', () => { director.ui('select'); titleScreen(); });
for (const b of document.querySelectorAll('#title button, #end button, #credits button')) b.addEventListener('mouseenter', () => director.ui('hover'));

// clicking the box or Space/Enter completes the line / advances
$('box').addEventListener('click', (ev) => {
  if (/** @type {HTMLElement} */ (ev.target).closest('button')) return;
  if (typing) typing(); else if (advanceWait) advanceWait();
});
addEventListener('keydown', (ev) => {
  if (!$('play').classList.contains('on') || ev.repeat) return;
  if (ev.key === ' ' || ev.key === 'Enter') { ev.preventDefault(); if (typing) typing(); else if (advanceWait) advanceWait(); return; }
  const n = Number(ev.key);
  if (n >= 1 && n <= 9 && !typing) {
    const c = runner.choices()[n - 1];
    if (c) pick(c.index);
  }
});

// what the checks read (and handy in the console)
Object.assign(/** @type {any} */ (globalThis), { game: { runner, director, app, audio, stage, seen, mood } });

titleScreen();
await fade(0);
