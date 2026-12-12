# Notices

**Hugo Duprez.** `src/core/sim.js` and the effects that say so at the top of their file adapt Sprite Fusion's
open-source pixel art VFX (https://www.spritefusion.com/pixel-art-vfx), Copyright (c) 2026 Hugo Duprez, MIT License.

**Hollow Crown.** `src/core/act.js` adapts how Hollow Crown plays its skills (poses on 12 fps steps, hit-stops, the springy
straw target), from
https://github.com/rehan-remade/hollow-crown, Copyright (c) 2026 rehan-remade, MIT License.

**Patch Pixel.** The font in `gallery/fonts` is Patch's own and is not covered by this repository's MIT license. See
`gallery/fonts/NOTICE.md`.

## Our own effects (made with the pixelfx library and method)

`step-splash`, `terminal-pulse` and `soft-landing` were written for this game (Leo is 42 px tall, the stock pixelfx
character 24 px, so the stock ones did not fit him) and rendered with pixelfx's core and tools. Their sources are in
`art/fx_src/*.js`; drop them into a pixelfx checkout as `src/fx/leo/` and run `node tools/render.mjs leo --sheet`.
