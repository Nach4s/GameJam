# Decisions — Leo

- **Deliverable:** Leo's game frames for Godot, a reskin of `art/hero` (same rig and poses). Side view, facing right.
  Out: `out/frames.png` (+ depth) → `godot/art/leo/`; `?vest=0` → `out/plain.png` → `godot/art/leo_plain/` (the
  finale: hoodie only, no vest, no terminal; baked, not wired into the game yet).
- **Contract with hero.gd (do not change):** cells 64 px, feet 8 px above the cell bottom, figure 40 px, x offset −2,
  CLIMB_FACE 9; rows idle 4, walk 8, throw 6 (posed as a press on the console; hero.gd fires on frame 2), jump 6,
  climb 6, mantle 2.
- **Input:** the user's concept sheet (`ref/concept.jpg`, made with Nano Banana): the authority for outfit, colours and
  attitude (tired, hands in the pocket). Proportions follow our rig, not the sheet.
- **Palette:** hoodie mid grey (6, lifted from the concept's charcoal so he reads on the field 161a24), trousers cool
  navy (5), sneakers off-white (4), hair near-black with a blue-grey top (4), vest amber (5) with one silver reflective
  band and an ID tag, the Metric Slate cyan (5) on the near (left) forearm. Outline 0x0d0b12.
- **Parts:** vest = a quad round the torso along the hip→chest axis (the rig's `over` is front-only); the hood a lump
  on the upper back; the terminal in the 'front' layer, 42–60 % down the forearm from the elbow, so the hand shows.
- **Idle:** hands in the hoodie pocket, slight slouch. **Press:** the hand leaves the pocket, reaches to chest height,
  presses, holds, returns.
- **Bake:** `CHROME=… shot.mjs index.html --out out/frames.png --view final,depth --t 0 --gpu swiftshader` (hardware GL
  fails on this machine), then `tools/cutout.gd … 64 idle:4,walk:8,throw:6,jump:6,climb:6,mantle:2`.
  `?paper=dark` shows the sheet on the game's field colour, to judge contrast.
