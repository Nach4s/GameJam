// @ts-check
// The picture behind the text. Two ways to show a backdrop, one interface:
//
//   image stage (default)  pixelcore frames baked offline (tools/bake.sh → img/bd/<id>_{cold,neutral,warm}.png),
//                          stacked and cross-faded by mood.warmth; flicker is a stepped brightness dip. Works on any
//                          browser, no WebGL — pixelcore's live renderer fails on default Chrome/Windows (D3D11).
//   live stage (?live=1)   the pixelcore app itself, re-lit every frame (src/backdrop.js).
//
// Both take a backdrop id (a plan in backdrops/) or { image: 'img/....png' } for a picture made elsewhere (Flow).

export const W = 320, H = 180;
const VARIANTS = /** @type {const} */ (['neutral', 'cold', 'warm']);
const clamp01 = (/** @type {number} */ v) => Math.max(0, Math.min(1, v));
const hash = (/** @type {number} */ n) => { let x = (n | 0) * 374761393; x = (x ^ (x >>> 13)) * 1274126177; return ((x ^ (x >>> 16)) >>> 0) / 4294967296; };

/** @param {HTMLElement} host */
export function createImageStage(host) {
  const frame = document.createElement('div');
  frame.style.cssText = 'position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);overflow:hidden;background:#000';
  host.appendChild(frame);
  /** @type {Record<string, HTMLImageElement>} */
  const layers = {};
  for (const v of VARIANTS) {
    const img = document.createElement('img');
    img.alt = ''; img.draggable = false;
    img.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;image-rendering:pixelated;image-rendering:crisp-edges;opacity:0;transition:opacity .25s linear';
    frame.appendChild(img); layers[v] = img;
  }
  let id = '', single = false;

  // a whole-number scale of 320×180 (one art px = k screen px), letterboxed; falls back to fractional on tiny windows
  function fit() {
    const k = Math.max(1, Math.floor(Math.min(innerWidth / W, innerHeight / H))) || 1;
    const f = innerWidth < W || innerHeight < H ? Math.min(innerWidth / W, innerHeight / H) : k;
    frame.style.width = `${W * f}px`; frame.style.height = `${H * f}px`;
  }
  addEventListener('resize', fit); fit();

  return {
    kind: 'image',
    /** @param {any} bg */
    async setBackdrop(bg) {
      const key = typeof bg === 'string' ? bg : bg?.image || '';
      if (!key || key === id) return;
      id = key; single = typeof bg !== 'string';
      const srcs = single ? { neutral: bg.image } : Object.fromEntries(VARIANTS.map((v) => [v, `img/bd/${bg}_${v}.png`]));
      await Promise.all(VARIANTS.map((v) => new Promise((res) => {
        const img = layers[v], src = /** @type {any} */ (srcs)[v];
        if (!src) { img.removeAttribute('src'); img.style.display = 'none'; return res(undefined); }
        img.style.display = ''; img.onload = img.onerror = () => res(undefined); img.src = src;
      })));
      layers.neutral.style.opacity = '1';
    },
    /** every frame @param {{ warmth: number, tension: number }} mood @param {number} t seconds */
    update(mood, t) {
      if (!single) {
        layers.cold.style.opacity = String(clamp01(-mood.warmth).toFixed(3));
        layers.warm.style.opacity = String(clamp01(mood.warmth).toFixed(3));
      }
      // flicker in held steps (8 per second), only when tense: the lamp is the player's nerve
      const step = Math.floor(t * 8), te = mood.tension;
      const dip = te > 0.35 && hash(step) < (te - 0.35) * 0.5 ? 0.62 + 0.25 * hash(step + 7) : 1;
      frame.style.filter = dip < 1 ? `brightness(${dip.toFixed(2)})` : '';
    },
  };
}
