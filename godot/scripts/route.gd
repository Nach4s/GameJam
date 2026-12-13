extends RefCounted
## A level's route: the floor, its gaps, steps, decks and ladders laid along a wide level, any sim. Pure data from
## level["world"]["route"] (format in levels/README.md, "Широкий уровень"); main.gd adds solids() to the hero's
## and gives him pits(); world_view.gd draws it over the sim with draw().
##
##   "route": {
##     "floor":     [[x0, x1], …],                     the ground at y = 0 is only here (left out: everywhere)
##     "gaps":      [[x0, x1], …],                     holes cut in the ground: he falls in and comes back
##     "blocks":    [{ "x0", "x1", "top", "climb" }],  solid from the ground up: a step, crates, a wall to climb
##     "platforms": [{ "x0", "x1", "y" }],             a thin deck: walk under it, jump up through it, S drops through
##     "ladders":   [{ "x", "top", "bottom" }]         Up climbs it (from bottom, default 0) to a deck at top; S climbs down
##   }

const FAR := 1000.0              # m: the ground's ends when "floor" lists segments
const HAZ_Y := Color("e0b030")
const HAZ_K := Color("15161b")
const PIT_INK := Color("07090d")
const PIT_LIP := Color("2a3140")
const BLOCK := Color("2b3342")
const BLOCK_EDGE := Color("0c0f16")
const BLOCK_TOP := Color("5a6a80")
const CAP_HI := Color("9aaabf")
const PLATE := Color("273040")
const PLATE_HI := Color("313c4e")
const PLATE_LO := Color("1b212d")
const PLATE_LIT := Color("45536a")
const RIVET := Color("7d8ca2")
const RUST := Color("5c3524")
const DECK := Color("3d4859")
const RAIL := Color("6b758a")
const RUNG := Color("8a96aa")


static func _route(world: Dictionary) -> Dictionary:
	var r: Variant = world.get("route", {})
	return r if r is Dictionary else {}


## the hero's extra solids: [{ id, x0, x1, top, climb, oneway?, ladder?, bottom? }]
static func solids(world: Dictionary) -> Array:
	var r := _route(world)
	var out: Array = []
	var i := 0
	for b in r.get("blocks", []):
		out.append({ id = "route_block_%d" % i, x0 = float(b.x0), x1 = float(b.x1), top = float(b.top),
			climb = bool(b.get("climb", false)) })
		i += 1
	i = 0
	for p in r.get("platforms", []):
		out.append({ id = "route_deck_%d" % i, x0 = float(p.x0), x1 = float(p.x1), top = float(p.y),
			climb = false, oneway = true })
		i += 1
	i = 0
	for l in r.get("ladders", []):
		out.append({ id = "route_ladder_%d" % i, x0 = float(l.x), x1 = float(l.x), top = float(l.top),
			bottom = float(l.get("bottom", 0.0)), climb = true, ladder = true })
		i += 1
	return out


## where the ground at y = 0 is missing: the gaps, and everything outside "floor" when it is given
static func pits(world: Dictionary) -> Array:
	var r := _route(world)
	var out: Array = []
	if r.has("floor"):
		var segs: Array = []
		for s in r.floor:
			segs.append([float(s[0]), float(s[1])])
		segs.sort_custom(func(a, b): return a[0] < b[0])
		var x := -FAR
		for s in segs:
			if s[0] > x:
				out.append([x, s[0]])
			x = maxf(x, s[1])
		out.append([x, FAR])
	for g in r.get("gaps", []):
		out.append([float(g[0]), float(g[1])])
	return out


## over the sim's own drawing: pits cut in its floor, then blocks, decks and ladders
static func draw(view, world: Dictionary) -> void:
	var r := _route(world)
	if r.is_empty():
		return
	var area: Rect2 = view.area
	var ground: float = view.m2p(Vector2.ZERO).y
	for p in pits(world):
		var a: float = maxf(view.m2p(Vector2(p[0], 0)).x, area.position.x)
		var b: float = minf(view.m2p(Vector2(p[1], 0)).x, area.end.x)
		if b <= a:
			continue
		_pit(view, floorf(a), floorf(b), floorf(ground), area.end.y, a > area.position.x, b < area.end.x)
	for b in r.get("blocks", []):
		var tl: Vector2 = view.m2p(Vector2(float(b.x0), float(b.top))).floor()
		var br: Vector2 = view.m2p(Vector2(float(b.x1), 0)).floor()
		_block(view, Rect2(tl, br - tl), bool(b.get("climb", false)))
	for l in r.get("ladders", []):
		var top: Vector2 = view.m2p(Vector2(float(l.x), float(l.top))).floor()
		var bot: Vector2 = view.m2p(Vector2(float(l.x), float(l.get("bottom", 0.0)))).floor()
		_ladder(view, top, bot)
	for p in r.get("platforms", []):
		var a: Vector2 = view.m2p(Vector2(float(p.x0), float(p.y)))
		var b: Vector2 = view.m2p(Vector2(float(p.x1), float(p.y)))
		# two hangers up out of the frame, then the deck
		for hx in [a.x + 6, b.x - 7]:
			view.draw_rect(Rect2(hx, area.position.y, 1, a.y - area.position.y), BLOCK_EDGE)
		if view.has_sheet("catwalk"):
			view.tile_x("catwalk", a.x, b.x, a.y)
		else:
			view.draw_rect(Rect2(a.x, a.y, b.x - a.x, 4), DECK)
			view.draw_rect(Rect2(a.x, a.y, b.x - a.x, 1), RAIL)


## a hole in the deck: a shaft going down into the dark. The deck's cut ends are torn plate with rebar
## sticking out and a hazard band on the lip; the side walls are plated, the core darkens in steps (checker
## where two steps meet), a cable sags across a little way down.
static func _pit(view, a: float, b: float, ground: float, bottom: float, lip_l: bool, lip_r: bool) -> void:
	var w := b - a
	var top := ground - 2.0
	var depth := bottom - top
	var steps := [Color("1a2130"), Color("121822"), Color("0c1018"), Color("07090d")]
	var band := ceilf(depth / 4.0)
	for k in 4:
		view.draw_rect(Rect2(a, top + k * band, w, band + 1), steps[k])
		if k > 0:
			for x in range(int(a), int(b), 2):
				view.draw_rect(Rect2(x + (k % 2), top + k * band - 1, 1, 1), steps[k])
				view.draw_rect(Rect2(x + 1 - (k % 2), top + k * band, 1, 1), steps[k - 1])
	# the side walls: plates with seams every 10 px, lit at the top, swallowed by the dark below
	for side in [0, 1]:
		var x0 := a if side == 0 else b - 4.0
		for y in range(int(top) + 6, int(bottom), 10):
			var fade := clampf(1.0 - (y - top) / 40.0, 0.0, 1.0)
			if fade <= 0.0:
				break
			view.draw_rect(Rect2(x0, y, 4, 9), Color(PLATE_LO, fade))
			view.draw_rect(Rect2(x0, y + 9, 4, 1), Color(0, 0, 0, 0.5 * fade))
			view.draw_rect(Rect2(x0 + (3 if side == 0 else 0), y, 1, 9), Color(PLATE, fade))
	# a cable sagging across the shaft
	if w > 14:
		var prev := Vector2(a + 4, top + 12)
		for i in range(1, 9):
			var t := i / 8.0
			var pt := Vector2(floorf(lerpf(a + 4, b - 4, t)), floorf(top + 12 + sin(t * PI) * minf(w * 0.2, 10.0)))
			view.draw_line(prev, pt, Color("2b2f38"), 1.0)
			prev = pt
	# the cut ends of the deck: a torn steel edge, rebar stubs, a hazard band on the lip
	for side in [0, 1]:
		if (side == 0 and not lip_l) or (side == 1 and not lip_r):
			continue
		var e := a if side == 0 else b - 2.0
		var dir := 1.0 if side == 0 else -1.0
		view.draw_rect(Rect2(e, top, 2, 9), PLATE_HI)
		view.draw_rect(Rect2(e + (1.0 if side == 0 else 0.0), top + 9, 1, 2), PLATE)
		view.draw_rect(Rect2(e, top + 4, 2, 1), PLATE_LO)
		for r in [3.0, 7.0]:
			view.draw_rect(Rect2(e + (2.0 if side == 0 else -3.0), top + r, 3, 1), RUST)
		var hz := a - 8.0 if side == 0 else b
		for i in 4:
			view.draw_rect(Rect2(hz + i * 2, top, 2, 2), HAZ_Y if (i % 2 == 0) == (side == 0) else HAZ_K)
		view.draw_rect(Rect2(e - dir * 0.0, top - 1, 2, 1), CAP_HI)

## a block: a riveted steel-plate box. A heavy cap with a lit lip and a shadow under its overhang, plates in a grid
## with bevelled seams and corner rivets, the light from the upper left (a lit left edge, a dark right one), the
## plates darkening toward the ground through a dithered step, grime at the foot, a few rust runs from rivets.
static func _block(view, r: Rect2, climb: bool) -> void:
	var x0 := r.position.x
	var x1 := r.end.x
	var y0 := r.position.y
	var y1 := r.end.y
	view.draw_rect(r, BLOCK_EDGE)
	var inner := Rect2(x0 + 1, y0 + 4, r.size.x - 2, r.size.y - 4)
	if inner.size.x <= 2 or inner.size.y <= 2:
		return
	# the plates: lighter up top, darker below, the two joined by a checker row
	var mid := floorf(y0 + 4 + inner.size.y * 0.45)
	view.draw_rect(Rect2(inner.position, Vector2(inner.size.x, mid - inner.position.y)), PLATE_HI)
	view.draw_rect(Rect2(inner.position.x, mid, inner.size.x, y1 - mid), PLATE)
	for xx in range(int(inner.position.x), int(inner.end.x), 2):
		view.draw_rect(Rect2(xx + (int(mid) & 1), mid, 1, 1), PLATE_HI)
	var foot := maxf(mid + 2, y1 - 5)
	view.draw_rect(Rect2(inner.position.x, foot, inner.size.x, y1 - foot), PLATE_LO)
	for xx in range(int(inner.position.x), int(inner.end.x), 2):
		view.draw_rect(Rect2(xx + (int(foot) & 1), foot - 1, 1, 1), PLATE_LO)
	# the light: the left edge lit, the right in shade
	view.draw_rect(Rect2(x0 + 1, y0 + 4, 1, r.size.y - 4), PLATE_LIT)
	view.draw_rect(Rect2(x1 - 2, y0 + 4, 1, r.size.y - 4), PLATE_LO)
	# the seams: bevelled, vertical every 24 px, across every 28 px; rivets in each plate's corners
	var sx: Array = []
	var cx := x0 + 24.0
	while cx < x1 - 10:
		sx.append(cx)
		cx += 24.0
	var sy: Array = []
	var cy := y0 + 4 + 28.0
	while cy < y1 - 8:
		sy.append(cy)
		cy += 28.0
	for xx in sx:
		view.draw_rect(Rect2(xx, y0 + 4, 1, r.size.y - 4), BLOCK_EDGE)
		view.draw_rect(Rect2(xx + 1, y0 + 4, 1, r.size.y - 4), PLATE_LIT)
	for yy in sy:
		view.draw_rect(Rect2(x0 + 1, yy, r.size.x - 2, 1), BLOCK_EDGE)
		view.draw_rect(Rect2(x0 + 1, yy + 1, r.size.x - 2, 1), PLATE_LIT)
	var cols: Array = [x0 + 1]
	cols.append_array(sx)
	var rows: Array = [y0 + 4]
	rows.append_array(sy)
	for i in cols.size():
		var px0: float = cols[i] + 1
		var px1: float = (cols[i + 1] if i + 1 < cols.size() else x1 - 2) - 1
		for j in rows.size():
			var py0: float = rows[j] + 2
			var py1: float = (rows[j + 1] if j + 1 < rows.size() else y1) - 3
			if px1 - px0 < 8 or py1 - py0 < 6:
				continue
			for rv in [Vector2(px0 + 2, py0 + 1), Vector2(px1 - 3, py0 + 1), Vector2(px0 + 2, py1 - 1), Vector2(px1 - 3, py1 - 1)]:
				view.draw_rect(Rect2(rv, Vector2(1, 1)), RIVET)
				view.draw_rect(Rect2(rv + Vector2(1, 1), Vector2(1, 1)), BLOCK_EDGE)
			# now and then a rust run from the lower left rivet, its length from the plate's place
			var hsh := absi(int(px0 * 7.0 + py0 * 13.0)) % 5
			if hsh < 2:
				var run := 3 + (absi(int(px0 + py0)) % 6)
				view.draw_rect(Rect2(px0 + 2, py0 + 3, 1, minf(run, py1 - py0 - 3)), RUST)
	# the cap: a lit lip, the cap face, a shadow line under its overhang
	view.draw_rect(Rect2(x0 - 1, y0, r.size.x + 2, 4), BLOCK_EDGE)
	view.draw_rect(Rect2(x0, y0, r.size.x, 1), CAP_HI)
	view.draw_rect(Rect2(x0, y0 + 1, r.size.x, 2), BLOCK_TOP)
	view.draw_rect(Rect2(x0 + 1, y0 + 4, r.size.x - 2, 1), PLATE_LO)
	if climb:                                   # hand-holds on its faces: it can be climbed
		var y := y0 + 10
		while y < y1 - 4:
			for hx in [x0 + 2, x1 - 6]:
				view.draw_rect(Rect2(hx, y, 4, 2), BLOCK_EDGE)
				view.draw_rect(Rect2(hx, y, 4, 1), RUNG)
			y += 8


## a ladder: two steel rails, lit on the left and dark on the right, rungs every 6 px with a shadow under each,
## hooks over the top
static func _ladder(view, top: Vector2, bot: Vector2) -> void:
	var h := bot.y - top.y
	for rx in [top.x - 5, top.x + 4]:
		view.draw_rect(Rect2(rx - 1, top.y, 4, h), BLOCK_EDGE)
		view.draw_rect(Rect2(rx, top.y, 1, h), RUNG)
		view.draw_rect(Rect2(rx + 1, top.y, 1, h), RAIL)
	var y := top.y + 4
	while y < bot.y - 1:
		view.draw_rect(Rect2(top.x - 3, y, 7, 1), RUNG)
		view.draw_rect(Rect2(top.x - 3, y + 1, 7, 1), BLOCK_EDGE)
		y += 6
	for rx in [top.x - 5, top.x + 4]:
		view.draw_rect(Rect2(rx - 1, top.y - 3, 3, 1), RUNG)
		view.draw_rect(Rect2(rx + 1, top.y - 3, 1, 3), RUNG)
	view.draw_rect(Rect2(top.x - 7, bot.y - 2, 15, 2), BLOCK_EDGE)
	view.draw_rect(Rect2(top.x - 6, bot.y - 2, 13, 1), RAIL)
