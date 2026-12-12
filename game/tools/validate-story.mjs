#!/usr/bin/env node
// Проверка сюжета: битые ссылки, тупики, soft-lock, недостижимые сцены и концовки.
//   node tools/validate-story.mjs            (exit 1 при ошибках)
import story from '../story/story.js';
import { validateStory, storyEdges } from '../src/story-engine.js';

const r = validateStory(story);
const scenes = Object.keys(story.scenes).length;
const choices = Object.values(story.scenes).reduce((n, s) => n + (s.choices && s.choices.length > 1 ? 1 : 0), 0);
console.log(`story: ${scenes} сцен, ${choices} развилок, ${storyEdges(story).length} переходов, ${Object.keys(story.endings).length} концовок`);
console.log(`walk: ${r.states} состояний, достигнуто сцен ${r.reached.size}/${scenes}, концовки: ${[...r.endings].join(', ') || '—'}`);
for (const w of r.warnings) console.log('WARN  ' + w);
for (const e of r.errors) console.log('ERROR ' + e);
console.log(r.errors.length ? `FAIL (${r.errors.length})` : 'OK');
process.exit(r.errors.length ? 1 : 0);
