// @ts-check
// Story engine: scenes, choices, flags/variables, branch-and-merge, endings. Pure logic: no DOM, no audio,
// no pixelcore, so it runs in Node (tools/validate-story.mjs) and in the page alike.
//
// Story data (story/story.js) — everything a writer touches:
//   {
//     start: 'intro',                      // first scene id
//     vars:  { warmth: 0, lied: false },   // initial state: numbers are counters, booleans are flags
//     endings: { good: { title, text } },  // ending id -> card
//     scenes: {
//       intro: {
//         bg: 'room',                      // backdrop id (pixelcore plan) — or { image: 'img/x.png' }
//         tension: 0.6,                    // 0..1: how tense the sound gets while the choices are on screen
//         text: ['line', { if: 'opened', text: 'only if opened' }, ...],
//         choices: [
//           { text: 'Open it', set: { opened: true, warmth: '+1' }, goto: 'opened' },
//           { text: 'Locked one', if: 'trust >= 2', locked: 'Needs trust', goto: 'x' },  // shown disabled when false
//           { text: 'Hidden one', show: 'met_her', goto: 'y' },                         // not shown at all when false
//           { text: 'Branch by state', goto: [{ if: 'warmth > 0', goto: 'a' }, { goto: 'b' }] },
//         ],
//         next: 'scene_id' | [{ if, goto }],   // instead of choices: a "Continue" button
//         ending: 'good' | [{ if, ending }],   // instead of choices: the run ends here
//         onEnter: { set: { visited_x: true } },
//       },
//     },
//   }
//
// Conditions are small expressions: names, numbers, true/false, ! && || ( ) and == != < <= > >=.
// No eval: they are parsed here, so a typo is a validator error, not a crash at the end of a run.
// Effects (`set`): `true`/`false`/number = assign; '+1' / '-2' = add to a counter.

/** @typedef {string | { if?: string, text: string }} Line */
/** @typedef {{ if?: string, goto?: string, ending?: string }} Branch */
/** @typedef {{ text: string, set?: Record<string, any>, goto?: string | Branch[], if?: string, show?: string, locked?: string, id?: string }} Choice */
/** @typedef {{ bg?: any, tension?: number, text?: Line[], choices?: Choice[], next?: string | Branch[], ending?: string | Branch[], onEnter?: { set?: Record<string, any> }, title?: string, mood?: any, sfx?: string[] }} Scene */
/** @typedef {{ start: string, vars?: Record<string, any>, endings: Record<string, { title: string, text: string }>, scenes: Record<string, Scene> }} Story */
/** @typedef {{ scene: string, vars: Record<string, any>, history: { scene: string, choice?: number, to?: string }[], ending: string | null }} State */

// ---------------------------------------------------------------------------------------------- expressions

const TOKEN = /\s*(\d+(?:\.\d+)?|[A-Za-z_][A-Za-z0-9_]*|&&|\|\||==|!=|<=|>=|[<>!()])/y;

/** @param {string} src */
function tokenize(src) {
  /** @type {string[]} */ const out = [];
  TOKEN.lastIndex = 0;
  let i = 0;
  while (i < src.length) {
    if (/^\s*$/.test(src.slice(i))) break;
    TOKEN.lastIndex = i;
    const m = TOKEN.exec(src);
    if (!m) throw new Error(`condition "${src}": unexpected "${src.slice(i).trim()[0]}"`);
    out.push(m[1]);
    i = TOKEN.lastIndex;
  }
  return out;
}

/**
 * Parse a condition into a tree once. Grammar: or := and ('||' and)* ; and := cmp ('&&' cmp)* ;
 * cmp := unary (op unary)? ; unary := '!' unary | atom ; atom := number | name | '(' or ')'.
 * @param {string} src
 */
export function parseCond(src) {
  const t = tokenize(String(src));
  let p = 0;
  const peek = () => t[p], next = () => t[p++];
  /** @returns {any} */
  const or = () => { let a = and(); while (peek() === '||') { next(); a = ['||', a, and()]; } return a; };
  const and = () => { let a = cmp(); while (peek() === '&&') { next(); a = ['&&', a, cmp()]; } return a; };
  const cmp = () => {
    const a = unary();
    if (['==', '!=', '<', '<=', '>', '>='].includes(peek())) { const op = next(); return [op, a, unary()]; }
    return a;
  };
  /** @returns {any} */
  const unary = () => (peek() === '!' ? (next(), ['!', unary()]) : atom());
  const atom = () => {
    const k = next();
    if (k === undefined) throw new Error(`condition "${src}": ends too early`);
    if (k === '(') { const e = or(); if (next() !== ')') throw new Error(`condition "${src}": missing )`); return e; }
    if (/^\d/.test(k)) return ['num', Number(k)];
    if (k === 'true' || k === 'false') return ['num', k === 'true' ? 1 : 0];
    if (/^[A-Za-z_]/.test(k)) return ['var', k];
    throw new Error(`condition "${src}": unexpected "${k}"`);
  };
  const tree = or();
  if (p < t.length) throw new Error(`condition "${src}": unexpected "${t[p]}"`);
  return tree;
}

/** names a condition reads @param {any} tree @param {Set<string>} [out] */
export function condVars(tree, out = new Set()) {
  if (tree[0] === 'var') out.add(tree[1]);
  else if (tree[0] !== 'num') for (const k of tree.slice(1)) condVars(k, out);
  return out;
}

/** @type {Map<string, any>} */
const cache = new Map();
/** @param {any} tree @param {Record<string, any>} vars @returns {any} */
function evalTree(tree, vars) {
  switch (tree[0]) {
    case 'num': return tree[1];
    case 'var': { const v = vars[tree[1]]; return v === true ? 1 : v === false || v === undefined || v === null ? 0 : v; }
    case '!': return evalTree(tree[1], vars) ? 0 : 1;
    case '&&': return evalTree(tree[1], vars) && evalTree(tree[2], vars) ? 1 : 0;
    case '||': return evalTree(tree[1], vars) || evalTree(tree[2], vars) ? 1 : 0;
    default: {
      const a = evalTree(tree[1], vars), b = evalTree(tree[2], vars);
      switch (tree[0]) {
        case '==': return a == b ? 1 : 0; case '!=': return a != b ? 1 : 0;
        case '<': return a < b ? 1 : 0; case '<=': return a <= b ? 1 : 0;
        case '>': return a > b ? 1 : 0; case '>=': return a >= b ? 1 : 0;
      }
    }
  }
  throw new Error('bad condition tree');
}

/** True when the condition holds (no condition = true). @param {string|undefined} src @param {Record<string, any>} vars */
export function test(src, vars) {
  if (src === undefined || src === null || src === '') return true;
  let tree = cache.get(src);
  if (!tree) { tree = parseCond(src); cache.set(src, tree); }
  return !!evalTree(tree, vars);
}

/** Apply a `set` block to a copy of vars. @param {Record<string, any>} vars @param {Record<string, any>|undefined} set */
export function applySet(vars, set) {
  const out = { ...vars };
  if (!set) return out;
  for (const [k, v] of Object.entries(set)) {
    if (typeof v === 'string' && /^[+-]\d+(\.\d+)?$/.test(v)) out[k] = (Number(out[k]) || 0) + Number(v);
    else out[k] = v;
  }
  return out;
}

/** First branch whose `if` holds. @param {string | Branch[] | undefined} target @param {Record<string, any>} vars @param {'goto'|'ending'} key */
export function resolveTarget(target, vars, key = 'goto') {
  if (target === undefined) return undefined;
  if (typeof target === 'string') return target;
  for (const b of target) if (test(b.if, vars)) return /** @type {any} */ (b)[key];
  return undefined;
}

// ---------------------------------------------------------------------------------------------- the runner

/**
 * @param {Story} story
 * @param {{ onChange?: (s: State) => void }} [o]
 */
export function createStory(story, o = {}) {
  /** @type {State} */
  let state = fresh();

  function fresh() {
    /** @type {State} */
    const s = { scene: story.start, vars: { ...(story.vars || {}) }, history: [], ending: null };
    return enter(s, story.start);
  }

  /** @param {State} s @param {string} id */
  function enter(s, id) {
    const sc = story.scenes[id];
    if (!sc) throw new Error(`story: no scene "${id}"`);
    s = { ...s, scene: id, vars: applySet(s.vars, sc.onEnter?.set), history: [...s.history, { scene: id }] };
    if (sc.ending !== undefined) s.ending = resolveTarget(sc.ending, s.vars, 'ending') ?? null;
    return s;
  }

  const api = {
    get state() { return state; },
    get scene() { return story.scenes[state.scene]; },
    story,
    /** visible lines of the current scene */
    lines() { return (api.scene.text || []).filter((l) => typeof l === 'string' || test(l.if, state.vars)).map((l) => (typeof l === 'string' ? l : l.text)); },
    /** choices to show: { index, text, enabled, locked } — hidden ones (`show` false) left out */
    choices() {
      const sc = api.scene;
      if (sc.choices) {
        return sc.choices.map((c, index) => ({ index, text: c.text, enabled: test(c.if, state.vars), locked: c.locked || '' }))
          .filter((c) => test(sc.choices?.[c.index].show, state.vars));
      }
      if (sc.next !== undefined) return [{ index: -1, text: 'Дальше', enabled: true, locked: '' }];
      return [];
    },
    /** pick a choice by its index in scene.choices (-1 = the `next` button) */
    choose(/** @type {number} */ index) {
      if (state.ending) return state;
      const sc = api.scene;
      let to, set;
      if (index === -1) to = resolveTarget(sc.next, state.vars);
      else {
        const c = sc.choices?.[index];
        if (!c || !test(c.if, state.vars) || !test(c.show, state.vars)) return state;
        set = c.set;
        to = resolveTarget(c.goto, applySet(state.vars, set));
      }
      if (!to) throw new Error(`story: scene "${state.scene}" choice ${index} leads nowhere`);
      const hist = state.history.slice();
      hist[hist.length - 1] = { ...hist[hist.length - 1], choice: index, to };
      state = enter({ ...state, vars: applySet(state.vars, set), history: hist }, to);
      o.onChange?.(state);
      return state;
    },
    restart() { state = fresh(); o.onChange?.(state); return state; },
    /** restore a saved state (validated: unknown scene = fresh start) */
    load(/** @type {State} */ s) {
      if (s && story.scenes[s.scene]) state = { ...s, vars: { ...(story.vars || {}), ...s.vars } };
      else state = fresh();
      o.onChange?.(state);
      return state;
    },
  };
  return api;
}

// ---------------------------------------------------------------------------------------------- graph + validation

/** Every edge a scene can take: { from, to, choice, kind } — used by the path map and the validator. @param {Story} story */
export function storyEdges(story) {
  /** @type {{ from: string, to: string, choice: number, kind: 'goto'|'next'|'ending' }[]} */
  const edges = [];
  for (const [id, sc] of Object.entries(story.scenes)) {
    const targets = (/** @type {any} */ t, /** @type {number} */ choice, /** @type {'goto'|'next'} */ kind) => {
      if (typeof t === 'string') edges.push({ from: id, to: t, choice, kind });
      else if (Array.isArray(t)) for (const b of t) if (b.goto) edges.push({ from: id, to: b.goto, choice, kind });
    };
    (sc.choices || []).forEach((c, i) => targets(c.goto, i, 'goto'));
    if (sc.next !== undefined) targets(sc.next, -1, 'next');
    if (typeof sc.ending === 'string') edges.push({ from: id, to: `ending:${sc.ending}`, choice: -1, kind: 'ending' });
    else if (Array.isArray(sc.ending)) for (const b of sc.ending) if (b.ending) edges.push({ from: id, to: `ending:${b.ending}`, choice: -1, kind: 'ending' });
  }
  return edges;
}

/**
 * Static checks plus an exhaustive walk over reachable states (capped). Returns errors (must fix) and warnings.
 * @param {Story} story @param {{ maxStates?: number }} [o]
 */
export function validateStory(story, o = {}) {
  /** @type {string[]} */ const errors = [], warnings = [];
  const ids = new Set(Object.keys(story.scenes));
  if (!ids.has(story.start)) errors.push(`start scene "${story.start}" does not exist`);
  /** @type {Set<string>} */ const written = new Set(Object.keys(story.vars || {})), read = new Set();
  const cond = (/** @type {string|undefined} */ c, /** @type {string} */ where) => {
    if (c === undefined) return;
    try { condVars(parseCond(c), read); } catch (e) { errors.push(`${where}: ${/** @type {Error} */ (e).message}`); }
  };
  const target = (/** @type {any} */ t, /** @type {string} */ where, /** @type {'goto'|'ending'} */ key) => {
    const list = typeof t === 'string' ? [{ [key]: t }] : Array.isArray(t) ? t : [];
    if (Array.isArray(t) && t.length && t[t.length - 1].if !== undefined) warnings.push(`${where}: branch list has no fallback (last entry has an "if")`);
    for (const b of list) {
      cond(b.if, where);
      const to = b[key];
      if (key === 'goto' && !ids.has(to)) errors.push(`${where}: goes to missing scene "${to}"`);
      if (key === 'ending' && !story.endings?.[to]) errors.push(`${where}: missing ending "${to}"`);
    }
  };
  for (const [id, sc] of Object.entries(story.scenes)) {
    const n = (sc.choices ? 1 : 0) + (sc.next !== undefined ? 1 : 0) + (sc.ending !== undefined ? 1 : 0);
    if (n === 0) errors.push(`scene "${id}": dead end (no choices, next or ending)`);
    if (n > 1) errors.push(`scene "${id}": has more than one of choices / next / ending`);
    for (const k of Object.keys(sc.onEnter?.set || {})) written.add(k);
    (sc.text || []).forEach((l, i) => { if (typeof l !== 'string') cond(l.if, `scene "${id}" line ${i}`); });
    (sc.choices || []).forEach((c, i) => {
      const w = `scene "${id}" choice ${i}`;
      cond(c.if, w); cond(c.show, w);
      for (const k of Object.keys(c.set || {})) written.add(k);
      target(c.goto, w, 'goto');
    });
    if (sc.choices && !sc.choices.some((c) => c.if === undefined && c.show === undefined)) warnings.push(`scene "${id}": every choice is conditional — check it can never lock the player`);
    if (sc.next !== undefined) target(sc.next, `scene "${id}" next`, 'goto');
    if (sc.ending !== undefined) target(sc.ending, `scene "${id}" ending`, 'ending');
  }
  for (const v of read) if (!written.has(v)) errors.push(`condition reads "${v}", which nothing sets and vars does not declare`);
  if (errors.length) return { errors, warnings, reached: new Set(), endings: new Set(), states: 0 };

  // exhaustive walk over (scene, vars) states
  const max = o.maxStates ?? 50000;
  /** @type {Set<string>} */ const seen = new Set(), reached = new Set(), endings = new Set();
  const runner = createStory(story);
  /** @type {State[]} */ const queue = [runner.state];
  let softlocks = 0;
  while (queue.length && seen.size < max) {
    const s = /** @type {State} */ (queue.shift());
    const key = s.scene + '|' + JSON.stringify(s.vars) + '|' + s.ending;
    if (seen.has(key)) continue;
    seen.add(key);
    reached.add(s.scene);
    if (s.ending) { endings.add(s.ending); continue; }
    runner.load(s);
    const ch = runner.choices().filter((c) => c.enabled);
    if (!ch.length) { if (softlocks++ < 5) errors.push(`soft-lock: scene "${s.scene}" with ${JSON.stringify(s.vars)} has no enabled choice`); continue; }
    for (const c of ch) {
      runner.load(s);
      try { queue.push({ ...runner.choose(c.index), history: [] }); } catch (e) { errors.push(String(/** @type {Error} */ (e).message)); }
    }
  }
  if (seen.size >= max) warnings.push(`walk stopped at ${max} states: not every path was checked`);
  for (const id of ids) if (!reached.has(id)) warnings.push(`scene "${id}" is never reached`);
  for (const e of Object.keys(story.endings || {})) if (!endings.has(e)) errors.push(`ending "${e}" can never be reached`);
  return { errors, warnings, reached, endings, states: seen.size };
}
