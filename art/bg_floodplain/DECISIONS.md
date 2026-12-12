# Decisions — background, level 1 "Origin Point" (the rusty floodplain)

- **Deliverable:** loop — a game background, 640×360, T = 4 s, baked to a PNG sequence at 12 fps (48 frames) for
  Godot; `?rain=0` gives the plate without rain (fallback: static plate + rain drawn in Godot).
- **Budget:** 90 min (the user: "detailed, with life", like the pixelcore gallery).
- **Frame:** 640×360 = the game's field (SubViewport, shown ×2). Locked camera: levels are one screen. Smallest thing
  that must read: a valley window, 2×1 px. Output scale 1.
- **Game contract:** the ground's top is y = 308 (the walking line), flat across the whole width. Covered by the game:
  the level card ≈ x 8–288, y 7–94; the slider tray below y ≈ 310. The play box x 128–512, y 84–308 stays calm and
  dark (Leo's hoodie is mid grey, the trajectory and his terminal are cyan): bright accents at the edges and in the sky.
- **Input:** words only (the plan in README): Act I, a rusty floodplain at night, an abandoned transport barrier where
  Leo wakes, the home valley far below, the orbital resort The Apogee as a ring in the sky. Palette from the plan:
  slate 12161F, rust 3B3F4C, vest amber FFB703, corporate cyan 00E5FF, alarm red E63946, valley gold F4D35E.
- **Planes:** sky (clouds, the ring) · valley (ridges, rooftops, warm windows, the tether up to the ring) · far (slag
  heaps) · mid (broken rail viaduct with piers, the corporate billboard, the barrier with its boom and red lamp) ·
  play (the ground) · fore (a standpipe at the left edge, a fence post with a torn sign at the right).
  Kept against the plan check, on purpose: the near plane is ~4 % (the play box must stay clear); the ground in
  section is ~15 % (the game fixes its line and the tray covers it); the valley spans more value than the far plane
  (its windows are lights).
- **Light:** a weak cold key from the upper right (moonlight through cloud), fill .32/.42, slate-blue haze; lamps: the
  billboard (cyan, wide, on the mid plane), the barrier's red warning lamp; the ring and the tether glow faintly.
- **Motion (T = 4 s):** rain at two depths (dim, sparse); the clouds flow; the torn sign sways; the red lamp blinks
  (2 per loop); valley windows go out and on one by one (rolling); the billboard flickers its face (a stepped glitch,
  1 per loop); the tether pulses upward (energy going UP to the Apogee: the story's point).
- **Anchor:** none (style reference: the gallery's rain-at-night street for rain and wet light).
- **Regions:** billboard, ridge, heaps, barrier, clouds.
- **Out of scope:** the level's own props (the teammate's); a figure (Leo is drawn by the game).
