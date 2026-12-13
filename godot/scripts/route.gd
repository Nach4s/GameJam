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
const PIT_INK := Color("07090d")
const PIT_LIP := Color("2a3140")
const BLOCK := Color("2b3342")
const BLOCK_EDGE := Color("0c0f16")
const BLOCK_TOP := Color("5a6a80")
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
		view.draw_rect(Rect2(a, ground - 2, b - a, area.end.y - ground + 2), PIT_INK)
		view.draw_rect(Rect2(a, ground - 2, 2, area.end.y - ground + 2), PIT_LIP)
		view.draw_rect(Rect2(b - 2, ground - 2, 2, area.end.y - ground + 2), PIT_LIP)
	for b in r.get("blocks", []):
		var tl: Vector2 = view.m2p(Vector2(float(b.x0), float(b.top)))
		var br: Vector2 = view.m2p(Vector2(float(b.x1), 0))
		view.draw_rect(Rect2(tl, br - tl), BLOCK_EDGE)
		view.draw_rect(Rect2(tl + Vector2(1, 1), br - tl - Vector2(2, 1)), BLOCK)
		view.draw_rect(Rect2(tl.x + 1, tl.y + 1, br.x - tl.x - 2, 2), BLOCK_TOP)
		if bool(b.get("climb", false)):             # rungs on its faces: it can be climbed
			var y := tl.y + 8
			while y < br.y - 2:
				view.draw_rect(Rect2(tl.x + 2, y, 3, 1), RUNG)
				view.draw_rect(Rect2(br.x - 5, y, 3, 1), RUNG)
				y += 8
	for l in r.get("ladders", []):
		var top: Vector2 = view.m2p(Vector2(float(l.x), float(l.top)))
		var bot: Vector2 = view.m2p(Vector2(float(l.x), float(l.get("bottom", 0.0))))
		view.draw_rect(Rect2(top.x - 5, top.y, 2, bot.y - top.y), RAIL)
		view.draw_rect(Rect2(top.x + 4, top.y, 2, bot.y - top.y), RAIL)
		var y := top.y + 4
		while y < bot.y:
			view.draw_rect(Rect2(top.x - 3, y, 7, 1), RUNG)
			y += 6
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
