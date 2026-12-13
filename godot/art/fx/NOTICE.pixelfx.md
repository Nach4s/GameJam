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

## The launch shaft (level 5)

`cargo-rocket`, `weld-sparks` and `warning-beacon` are our own, written for THE CONSTANT with the pixelfx method and
toolkit (sources in `art/fx_src/`, rendered from `pixelfx/src/fx/shaft/`). They loop behind the level:
`scripts/ambience.gd` plays them on the backdrop (`_prop`).

## The tether and the station (levels 6 and 7)

`gravity-field`, `climber-pod`, `shuttle`, `energy-beam` and `cleaning-drone` are our own as well, written with the
same method (sources in `art/fx_src/`, rendered from `pixelfx/src/fx/space/`) and played by `_prop` in
`scripts/ambience.gd`.

## Whole backdrops and the shaft crew

The backdrops of all seven locations (the floodplain, the freight yard, the scrapyard, the sorting plant, the launch shaft, the tether and the station) (`art/bg/<name>/f_000.png`) are painted by our own
pixelfx effects too (`art/fx_src/bg/`), as are `shaft-worker`, `lift-cage` and the freight yard's `stack-smoke`.
