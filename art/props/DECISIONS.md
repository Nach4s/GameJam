# Props of level 1: a school desk world, side view, for Godot

Deliverable: still (a props sheet: each prop shot on sky, cut out by godot/tools/cutout.gd into PNGs with alpha)
Anchor: none (judged against the hero sheet: same pixel size, same key, same sheet light)

FRAME      512×256 sheet at 1×, 32 px = 1 m as in the game (the hero is 40 px). Side view, eye level. The smallest
           thing that must read: a pencil tip, 2×3 px; a paper ball, 9 px across.
INPUT      words only: the user picked "props in pixelcore" (stack of books, ruler wall, pencil-cup basket, paper ball,
           desk ground). The game's geometry is the authority for every size (godot/levels/01_throw.json).
VIEWS      one: side view, facing the viewer; the hero's key KEY [-0.25, -0.97] in sheetEnv (no cast shadows, so a
           prop cuts out clean).
CELLS      desk 410×52 at (0,0) · ruler 10×168 at (420,0) · books b0..b7 72 px long, 6–10 px thick, at (0,64…) one
           above another with 2 px gaps · cup 30×38 at (90,64) · balls 3 sizes (9, 11, 13 px) × 4 tumble frames in
           16 px cells at (140,64).
PARTS      desk: the top board seen in section (12 px, rounded lip, grain along u), under it the apron set back
             (40 px, boards along v, one drawer front with a knob).
           ruler: blonde wood, bevelled long edges, ticks on the left (hero) edge every 3 px, long every 16 px,
             a round-cornered top end with a hanging hole.
           books: 8, lying flat, longer than the ledge so a stack reaches past the page edge. 6 show the spine
             (rounded: cylinderX bands; head and tail bands, a label patch), 2 the page block (cream, thin streaks
             between two boards). Covers: bottle green, maroon, slate blue, mustard, teal, grey.
           cup: a ceramic cylinder, dusty teal glaze with a darker rim band and foot; two pencils (yellow, a tan cone
             and a graphite tip) and a ruler-wood stick lean out of it at the back, so the open top stays open.
           paper ball: an off-white crumpled ball, a sphere broken into facets; each tumble frame a new crumple seed.
LOOPS      none: still. The game moves the props (the stack eases, the ball flies); the ball cycles its 4 frames by
           distance flown.
PALETTE    ramps WOOD (desk), BLOND (ruler, stick), 6 cover ramps, PAGES (cream), GLAZE (teal), PENCIL (yellow),
           GRAPH (graphite), PAPERB (ball): about 100 colours. No accent: the hero's scarf stays the only red-orange.
FORMAT     props.png + one PNG per prop in godot/art/props · BANNED: outlines on props (the hero has one, props are
           world art), painted light, a texture pasted from anywhere · QA: book spines read as round at 4×; the
           ruler reads as a ruler at 1×; the cup reads open at the top; the ball reads as paper, not a stone.
