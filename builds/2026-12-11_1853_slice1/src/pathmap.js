// @ts-check
// "Map of the path walked": the story graph laid out by depth, this run's route lit, earlier runs' routes dim,
// never-seen scenes and endings as "?". Its job is to make the player want another run.
import { storyEdges } from './story-engine.js';

/**
 * @param {import('./story-engine.js').Story} story
 * @param {{ history: { scene: string, to?: string }[], ending: string | null }} run
 * @param {{ scenes: string[], edges: string[], endings: string[] }} seen   across all runs
 * @returns {string} SVG markup
 */
export function pathMapSvg(story, run, seen) {
  const edges = storyEdges(story);
  // depth = longest-first BFS distance from start (endings one column after their scene)
  /** @type {Map<string, number>} */ const depth = new Map([[story.start, 0]]);
  const queue = [story.start];
  while (queue.length) {
    const id = /** @type {string} */ (queue.shift());
    for (const e of edges) if (e.from === id && !depth.has(e.to)) { depth.set(e.to, /** @type {number} */ (depth.get(id)) + 1); if (!e.to.startsWith('ending:')) queue.push(e.to); }
  }
  for (const id of Object.keys(story.scenes)) if (!depth.has(id)) depth.set(id, 0);
  for (const e of Object.keys(story.endings)) if (!depth.has(`ending:${e}`)) depth.set(`ending:${e}`, Math.max(...depth.values()) + 1);
  const maxD = Math.max(...depth.values());
  // endings all in the last column
  for (const k of depth.keys()) if (k.startsWith('ending:')) depth.set(k, maxD);

  /** @type {string[][]} */ const cols = [];
  for (const [id, d] of depth) (cols[d] ||= []).push(id);
  const colW = 150, rowH = 52, padX = 70, padY = 34;
  const H = Math.max(...cols.map((c) => c.length)) * rowH + padY * 2;
  const Wd = (cols.length - 1) * colW + padX * 2;
  /** @type {Map<string, [number, number]>} */ const pos = new Map();
  cols.forEach((c, d) => c.forEach((id, i) => pos.set(id, [padX + d * colW, padY + (H - padY * 2) * ((i + 0.5) / c.length)])));

  const runScenes = new Set(run.history.map((h) => h.scene));
  if (run.ending) runScenes.add(`ending:${run.ending}`);
  const runEdges = new Set(run.history.filter((h) => h.to).map((h) => `${h.scene}>${h.to}`));
  const last = run.history[run.history.length - 1];
  if (run.ending && last) runEdges.add(`${last.scene}>ending:${run.ending}`);
  const seenScenes = new Set(seen.scenes), seenEdges = new Set(seen.edges), seenEnd = new Set(seen.endings);

  const esc = (/** @type {string} */ s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c] || c));
  const label = (/** @type {string} */ id) => {
    if (id.startsWith('ending:')) { const e = id.slice(7); return seenEnd.has(e) || runScenes.has(id) ? story.endings[e].title : '???'; }
    if (!runScenes.has(id) && !seenScenes.has(id)) return '?';
    const sc = story.scenes[id];
    if (sc.title) return sc.title;
    const first = (sc.text || []).find((l) => typeof l === 'string');
    return typeof first === 'string' ? (first.length > 18 ? first.slice(0, 17) + '…' : first) : id;
  };

  let out = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${Wd} ${H}" class="pathmap" role="img" aria-label="Карта пройденного пути">`;
  const drawn = new Set();
  for (const e of edges) {
    const k = `${e.from}>${e.to}`;
    if (drawn.has(k)) continue;
    drawn.add(k);
    const a = pos.get(e.from), b = pos.get(e.to);
    if (!a || !b) continue;
    const cls = runEdges.has(k) ? 'e-run' : seenEdges.has(k) ? 'e-seen' : 'e-unseen';
    const mx = (a[0] + b[0]) / 2;
    out += `<path class="${cls}" d="M${a[0]},${a[1]} C${mx},${a[1]} ${mx},${b[1]} ${b[0]},${b[1]}"/>`;
  }
  for (const [id, [x, y]] of pos) {
    const end = id.startsWith('ending:');
    const cls = runScenes.has(id) ? 'n-run' : (end ? seenEnd.has(id.slice(7)) : seenScenes.has(id)) ? 'n-seen' : 'n-unseen';
    out += `<g class="${cls}${end ? ' n-end' : ''}">`;
    out += end ? `<rect x="${x - 9}" y="${y - 9}" width="18" height="18" transform="rotate(45 ${x} ${y})"/>` : `<circle cx="${x}" cy="${y}" r="8"/>`;
    out += `<text x="${x}" y="${y + 24}">${esc(label(id))}</text></g>`;
  }
  return out + '</svg>';
}
