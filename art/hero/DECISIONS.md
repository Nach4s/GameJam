# Decisions — the hero

- **Deliverable:** character — game sprite frames for Godot: idle (4), walk (8), throw (6), side view facing right
  (Godot mirrors it for left). Files: `out/frames.png` (final), its depth view, then cut-outs with alpha → `godot/art/hero/`.
  A preview sheet on paper (`?paper=1`) for the user.
- **Budget:** 90 min (user: "сначала героя"; no number given).
- **Frame:** 512×192 = a grid of 8 × 3 cells of 64×64 px; the hero H = 40 px (1.25 m at the game's 32 px/m: a kid),
  feet 8 px above each cell's bottom, centred. Shown in game ×2 (80 screen px). Output scale 1.
- **Input:** words only (ART.md): a person who walks, a world inside a physics textbook, detailed ×2 pixel art; the
  user's two style references (layered lit pixel scenes) set the bar for richness, not the subject.
  The subject: a kid who does not remember why he walks, a scarf and a school satchel.
- **Palette:** skin warm (5); jacket deep navy (6, the darks 2 steps under the trousers); trousers warm grey (5);
  shoes dark brown (4); hair chestnut-ginger (4); scarf brick red (5): the accent, the only saturated colour on him;
  satchel leather brown (5). Outline 0x0d0b12. About 30 colours.
- **Light:** sheetEnv with the key from near the top, a little left: KEY [-0.25, -0.97], so a mirrored sprite still
  reads lit from above. No cast shadow: Godot draws a contact shadow under him.
- **Views:** side only (the sim is side-on). It must show: profile face (eye, white, mouth), both legs split by tone,
  the far arm two steps darker, the scarf tail behind the neck, the satchel at the back hip.
- **Cells:** row 0 idle 1–4 (cols 0–3), row 1 walk 1–8, row 2 throw 1–6 (cols 0–5). Empty cells stay sky.
- **Parts:** hair: style 'long' (user's pick of 4, 12.12): grown out over the ear, to the jaw at the back, a heavy fringe. createBiped (head 0.32, face, hairLen 0.02, hem 0.4 short jacket, build 0.9) + scarf (a band round the
  neck, 'body') + scarf tail (behind, 'back', streams with the stride, whips on the throw) + satchel (an ellipse at the
  rear hip) on a strap from the near shoulder.
- **Loops:** idle 4 frames at 6 fps: breath out-in-in-out (1 px), a blink on frame 3, the scarf tail sways 1 px.
  Walk 8 frames at 12 fps: one stride cycle (stride = i/8), the tail streams 2–3 px back and lifts 1 px on the pass.
  Throw 6 frames at 12 fps (one-shot): wind-up (hand back and low, 1 px crouch) → cocked (hand behind the head) →
  release (hand forward and up, lean in) → follow-through (hand down in front) → recover → settle (arms hang).
- **Out of scope:** front, three-quarter and back views; run, jump, climb; a carried lamp.
