extends RefCounted

const INK := Color("111a29")
const STEEL := Color("566781")
const SKY := Color("84edff")
const GOLD := Color("ffca69")
const GREEN := Color("92ffb5")
const RUNG := Color("8fa3bd")
const RAIL_LIT := Color("b9c9dd")
const STEEL_DARK := Color("3a4659")
const DECK := Color("6b5236")
const DECK_LIT := Color("b08a52")
const DECK_SEAM := Color("3b2c1d")
const PIER := Color("1d2838")
const PIER_HI := Color("2b3a50")
const PIER_LO := Color("111824")
const PIER_LIT := Color("4a5d78")


static func draw(view, sim) -> void:
	var w: Dictionary = sim.world
	var floor_y: float = view.m2p(Vector2.ZERO).y
	var crest: Vector2 = view.m2p(Vector2(w.cliff, w.summit))
	var lip: Vector2 = view.m2p(Vector2(w.lip, w.summit))
	var bank: Vector2 = view.m2p(Vector2(w.bank, w.landing))
	view.tile_x("yard-walkway", 0, crest.x, floor_y)
	_pier(view, crest, lip.x)
	_pier(view, bank, 640)
	view.prop("yard-console-armed" if sim.built else "yard-console", view.m2p(sim.feet()), view.kit_t())
	if not sim.built:
		for i in range(0, 14):
			for j in range(0, 8):
				var point: Vector2 = view.m2p(Vector2(i, j))
				view.draw_rect(Rect2(point - Vector2.ONE, Vector2(3, 3)), Color("bdeaff3a"))
		# where each vector must land, in its own card's colour, pulsing: the ladder's tip on the crest (sky), the
		# bridge's two ends on the lip and the far bank (gold); each with a chevron pointing down at it
		var pulse := 0.55 + 0.45 * absf(sin(view.kit_t() * 3.0))
		_target(view, crest, Color(SKY, pulse))
		for at in [lip - Vector2(8, 0), bank + Vector2(8, 0)]:
			_target(view, at, Color(GOLD, pulse))
	var a: Vector2 = view.m2p(sim.ladder)
	var b: Vector2 = view.m2p(sim.tip)
	var c: Vector2 = view.m2p(sim.bridge)
	var d: Vector2 = view.m2p(sim.end)
	if sim.built:
		_ladder(view, a, b)
		_bridge(view, c, d)
	else:
		_ghost_ladder(view, a, b, view.kit_t())
		_ghost_bridge(view, c, d, view.kit_t())
		for pair in [[a, b], [c, d]]:
			var corner := Vector2(pair[1].x, pair[0].y)
			view.draw_dashed_line(pair[0], corner, Color("ffffff55"), 1, 4)
			view.draw_dashed_line(corner, pair[1], Color("ffffff55"), 1, 4)
	for at in [a, b, c, d]:
		view.draw_circle(at, 4, INK)
		view.draw_circle(at, 2, SKY if at == a or at == b else GOLD)


## the built ladder: two steel rails with a lit top edge, rungs every 7 px, a foot plate and hooks over the cliff
static func _ladder(view, a: Vector2, b: Vector2) -> void:
	var along := (b - a).normalized()
	var n := along.orthogonal() * 5.0
	var length := a.distance_to(b)
	var t := 4.0
	while t < length - 2.0:
		var p := (a + along * t).round()
		view.draw_line(p - n, p + n, INK, 3)
		view.draw_line(p - n, p + n, RUNG, 1)
		t += 7.0
	for side in [n, -n]:
		view.draw_line(a + side, b + side, INK, 4)
		view.draw_line(a + side, b + side, STEEL, 2)
		view.draw_line(a + side + Vector2(0, -1), b + side + Vector2(0, -1), RAIL_LIT, 1)
	view.draw_rect(Rect2(a + Vector2(-8, -2), Vector2(16, 4)), INK)
	view.draw_rect(Rect2(a + Vector2(-7, -2), Vector2(14, 2)), STEEL)
	for side in [n, -n]:
		view.draw_rect(Rect2(b + side - Vector2(1, 1), Vector2(4, 3)), GOLD)


## the built bridge: a deck of planks along the vector, a handrail on posts above it and a braced chord under it
static func _bridge(view, c: Vector2, d: Vector2) -> void:
	var along := (d - c).normalized()
	var up := -along.orthogonal()
	if up.y > 0:
		up = -up
	var length := c.distance_to(d)
	var low := up * -6.0
	view.draw_line(c + low, d + low, INK, 3)
	view.draw_line(c + low, d + low, STEEL_DARK, 1)
	var t := 0.0
	var k := 0
	while t < length - 1.0:
		var p := c + along * t
		var q := c + along * minf(t + 12.0, length)
		view.draw_line(p + (low if k % 2 == 0 else Vector2.ZERO), q + (Vector2.ZERO if k % 2 == 0 else low), STEEL_DARK, 1)
		t += 12.0
		k += 1
	view.draw_line(c, d, INK, 7)
	view.draw_line(c, d, DECK, 5)
	view.draw_line(c + up, d + up, DECK_LIT, 1)
	t = 3.0
	while t < length - 1.0:
		var p := (c + along * t).round()
		view.draw_line(p + up * 2.0, p - up * 2.0, DECK_SEAM, 1)
		t += 6.0
	var rail := up * 11.0
	t = 0.0
	while t <= length:
		var p := (c + along * t).round()
		view.draw_line(p + up * 2.0, p + rail, INK, 3)
		view.draw_line(p + up * 2.0, p + rail, STEEL, 1)
		t += 18.0
	view.draw_line(c + rail, d + rail, INK, 3)
	view.draw_line(c + rail, d + rail, GOLD, 1)


## not built yet: a projection from the console, a thin flickering outline in the vector's colour
static func _ghost_ladder(view, a: Vector2, b: Vector2, time: float) -> void:
	var along := (b - a).normalized()
	var n := along.orthogonal() * 5.0
	var alpha := 0.55 + 0.15 * float(int(time * 4.0) % 2)
	for side in [n, -n]:
		view.draw_dashed_line(a + side, b + side, Color(SKY, alpha), 1, 3)
	var length := a.distance_to(b)
	var t := 4.0
	while t < length - 2.0:
		var p := (a + along * t).round()
		view.draw_line(p - n * 0.8, p + n * 0.8, Color(SKY, alpha * 0.45), 1)
		t += 7.0


static func _ghost_bridge(view, c: Vector2, d: Vector2, time: float) -> void:
	var up := -(d - c).normalized().orthogonal()
	if up.y > 0:
		up = -up
	var alpha := 0.55 + 0.15 * float(int(time * 4.0 + 1.0) % 2)
	view.draw_dashed_line(c + up * 2.0, d + up * 2.0, Color(GOLD, alpha), 1, 3)
	view.draw_dashed_line(c - up * 2.0, d - up * 2.0, Color(GOLD, alpha), 1, 3)
	view.draw_dashed_line(c + up * 11.0, d + up * 11.0, Color(GOLD, alpha * 0.5), 1, 5)


## a pier under a walkway: concrete columns 24 px apart in a dark frame. Each column lit on its left edge and shaded
## on its right, lighter up top where the rain-wet sheen catches, darker toward the water through a checker step;
## cast joints every 48 px with a bevel, two bolts per joint, dark wet streaks running down from the deck.
## a landing mark: four corner brackets round the point and a chevron above it
static func _target(view, at: Vector2, tone: Color) -> void:
	var c := at.floor()
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var corner := c + Vector2(sx * 6, sy * 6)
			view.draw_rect(Rect2(corner.x - (3 if sx > 0 else 0), corner.y, 4, 1), tone)
			view.draw_rect(Rect2(corner.x, corner.y - (3 if sy > 0 else 0), 1, 4), tone)
	for i in 3:
		view.draw_rect(Rect2(c.x - 3 + i, c.y - 14 + i, 7 - i * 2, 1), tone)


static func _pier(view, start: Vector2, right: float) -> void:
	var y0 := floorf(start.y)
	view.draw_rect(Rect2(start.x, y0, right - start.x, 360 - y0), INK)
	var i := 0
	for x in range(int(start.x), int(right) - 18, 24):
		var cx := float(x + 2)
		var mid := y0 + 60.0 + float(i % 3) * 8.0
		view.draw_rect(Rect2(cx, y0, 21, mid - y0), PIER_HI)
		view.draw_rect(Rect2(cx, mid, 21, 360 - mid), PIER)
		for xx in range(0, 21, 2):
			view.draw_rect(Rect2(cx + xx + (int(mid) & 1), mid, 1, 1), PIER_HI)
		view.draw_rect(Rect2(cx, y0, 2, 360 - y0), PIER_LIT)
		view.draw_rect(Rect2(cx + 19, y0, 2, 360 - y0), PIER_LO)
		# wet streaks from the deck, their lengths from the column's place
		for k in 3:
			var sx := cx + 5.0 + float((i * 7 + k * 5) % 12)
			var run := 14.0 + float((i * 13 + k * 29) % 40)
			view.draw_rect(Rect2(sx, y0 + 4, 1, run), PIER_LO)
			view.draw_rect(Rect2(sx, y0 + 4 + run, 1, 2), PIER)
		# cast joints with a bevel and two bolts
		for y in range(int(y0) + 44, 360, 48):
			view.draw_rect(Rect2(x, y, 24, 3), INK)
			view.draw_rect(Rect2(cx, y + 3, 21, 1), PIER_LIT)
			for bx in [cx + 4, cx + 15]:
				view.draw_rect(Rect2(bx, y + 6, 2, 2), PIER_LO)
				view.draw_rect(Rect2(bx, y + 6, 1, 1), PIER_LIT)
		i += 1
	view.tile_x("yard-walkway", start.x, right, start.y)


static func captions(layer, view, sim) -> void:
	sim._caption(layer, view, sim.feet() + Vector2(-0.75, 1.55), "E  ПУЛЬТ", SKY)
	sim._caption(layer, view, Vector2(14.15, 5.95), "ВЫХОД >", GREEN)
	if sim.built:
		sim._caption(layer, view, Vector2(-0.4, 0.85), "W  ВВЕРХ", SKY)
		return
	var aligned: bool = sim.ladder_error().is_empty()
	_card(layer, view, sim, Vector2(-3.45, 5.35), "ЛЕСТНИЦА", SKY, _sum(sim.ladder, sim.tip - sim.ladder, sim.tip),
		("ВЕРНО · E У ПУЛЬТА" if aligned else "нужно (4, 5)"), GOLD if aligned else Color.WHITE)
	aligned = sim.bridge_error().is_empty()
	_card(layer, view, sim, Vector2(7.1, 2.24), "МОСТ", GOLD, _sum(sim.bridge, sim.end - sim.bridge, sim.end),
		("ВЕРНО · E У ПУЛЬТА" if aligned else "нужно (12–12.5, 4)"), GOLD if aligned else Color.WHITE)


## a vector's label: its name, start + shift = end, and what the end must be, on a dark plate so it reads as a readout
static func _card(layer, view, sim, at: Vector2, name: String, tone: Color, sum: String, state: String, state_tone: Color) -> void:
	var font: Font = sim.UI.font()
	var w := maxf(font.get_string_size(sum, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, font.get_string_size(state, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var top: Vector2 = (view.m2p(at) * 2.0).round() - Vector2(8, 16)
	var h: float = (view.m2p(at - Vector2(0, 1.02)).y - view.m2p(at).y) * 2.0 + 24.0
	layer.draw_rect(Rect2(top, Vector2(w + 16, h)), Color(0.02, 0.03, 0.06, 0.78))
	layer.draw_rect(Rect2(top, Vector2(2, h)), tone)
	sim._caption(layer, view, at, name, tone)
	sim._caption(layer, view, at - Vector2(0, 0.51), sum, Color(0.85, 0.9, 0.95))
	sim._caption(layer, view, at - Vector2(0, 1.02), state, state_tone)


static func _sum(a: Vector2, d: Vector2, b: Vector2) -> String:
	return "(%s) + (%s) = (%s)" % [_v(a), _v(d), _v(b)]


static func _v(p: Vector2) -> String:
	return "%s, %s" % [_n(p.x), _n(p.y)]


static func _n(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else ("%.1f" % x)
