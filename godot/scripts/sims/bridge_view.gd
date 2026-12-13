extends RefCounted
## The scrapyard is painted in the field's 640 × 360 art pixels.
## Bridge hardware follows world coordinates so the cables meet their real anchors.

const INK := Color("101623")
const IRON := Color("283344")
const STEEL := Color("566577")
const EDGE := Color("93a3af")
const RUST := Color("8b5541")
const AMBER := Color("ffb759")
const CYAN := Color("7ae9f8")
const RED := Color("ff6d60")
const GREEN := Color("94f2b9")


static func draw(view, sim) -> void:
	# the scrapyard behind it is the location's backdrop (art/bg/junkyard); _yard stays as the plain fallback
	if view.backdrop == null:
		_yard(view)
	var deck: Dictionary = sim.world.deck
	var left: Vector2 = view.m2p(Vector2(float(deck.x0), 0))
	var right: Vector2 = view.m2p(Vector2(float(deck.x1), 0))
	var eye: Vector2 = view.m2p(sim.eye - Vector2(0, sim.fall_m))
	var fall := Vector2(0, view.mlen(sim.fall_m))
	var anchor_l: Vector2 = view.m2p(sim.left_anchor)
	var anchor_r: Vector2 = view.m2p(sim.right_anchor)
	_walkway(view, 0, left.x, left.y)
	_walkway(view, right.x, view.area.end.x, right.y)
	view.draw_set_transform(Vector2(view.m2p(Vector2.ZERO).x - 128, 0))
	_rail(view, anchor_l.y, left.y)
	view.draw_set_transform(Vector2.ZERO)
	for end in [left, right]:
		view.draw_rect(Rect2(end.x - 3, end.y - 45, 6, 96), INK)
		view.draw_rect(Rect2(end.x - 2, end.y - 45, 2, 96), STEEL)
		view.draw_rect(Rect2(end.x - 4, end.y - 47, 8, 4), RUST)
		view.draw_rect(Rect2(end.x - 2, end.y - 47, 4, 1), AMBER)
		view.draw_line(eye, end + fall, INK, 5)
		view.draw_line(eye, end + fall, STEEL, 2)
	_draw_deck(view, left + fall, right + fall, sim.armed)
	var clear: bool = sim.armed and sim.broken.is_empty()
	var light := GREEN if clear else RED
	view.draw_rect(Rect2(left - Vector2(6, 53), Vector2(12, 12)), INK)
	view.draw_rect(Rect2(left - Vector2(3, 50), Vector2(6, 6)), light)
	view.draw_rect(Rect2(left - Vector2(2, 50), Vector2(4, 1)), Color("fff3df"))
	if not clear:
		for y in range(5, 42, 9):
			view.draw_rect(Rect2(left - Vector2(3, y), Vector2(6, 4)), RED)
	_rope(view, anchor_l, eye, CYAN, sim.broken == "left")
	_rope(view, anchor_r, eye, AMBER, sim.broken == "right")
	if view.has_sheet("load-ring"):
		view.prop("load-ring", eye)
	else:
		view.draw_circle(eye, 8, INK)
		view.draw_circle(eye, 6, EDGE)
		view.draw_circle(eye, 3, IRON)
	_console(view, view.m2p(sim.feet()), sim.armed)
	_gate(view, sim)


static func _walkway(view, start: float, end: float, y: float) -> void:
	if view.has_sheet("yard-walkway"):
		view.tile_x("yard-walkway", start, end, y)
		return
	view.draw_rect(Rect2(start, y, end - start, 52), IRON)
	view.draw_rect(Rect2(start, y, end - start, 2), EDGE)
	view.draw_rect(Rect2(start, y + 5, end - start, 5), INK)
	for x in range(int(start) + 2, int(end) - 28, 29):
		view.draw_rect(Rect2(x, y + 12, 27, 38), Color("1b2231"))
		view.draw_rect(Rect2(x + 2, y + 14, 23, 1), Color("455163"))
		view.draw_rect(Rect2(x + 3, y + 17, 2, 2), STEEL)
		view.draw_rect(Rect2(x + 22, y + 17, 2, 2), STEEL)


static func _rail(view, rail_y: float, ground: float) -> void:
	# The rail extends beyond both extreme anchor positions.
	if view.has_sheet("gantry-beam"):
		for x in [63, 577]:
			view.tile_y("gantry-leg", x, rail_y, ground)
			var dx := 34 if x < 320 else -34
			view.draw_line(Vector2(x, rail_y + 40), Vector2(x + dx, rail_y + 6), INK, 5)
			view.draw_line(Vector2(x, rail_y + 40), Vector2(x + dx, rail_y + 6), STEEL, 2)
		view.tile_x("gantry-beam", 50, 590, rail_y)
		for i in 49:
			var tick := 3 if i % 4 == 0 else 1
			view.draw_rect(Rect2(128 + i * 8, rail_y - 9, 1, tick), AMBER if i % 4 == 0 else EDGE)
		return
	for x in [63, 577]:
		view.draw_rect(Rect2(x - 6, rail_y - 8, 12, ground - rail_y + 8), INK)
		view.draw_rect(Rect2(x - 4, rail_y, 6, ground - rail_y), IRON)
		view.draw_rect(Rect2(x - 4, rail_y, 1, ground - rail_y), STEEL)
		for i in 6:
			view.draw_rect(Rect2(x - 7, rail_y + 25 + i * 32, 14, 4), IRON)
		var dx := 34 if x < 320 else -34
		view.draw_line(Vector2(x, rail_y + 40), Vector2(x + dx, rail_y), INK, 7)
		view.draw_line(Vector2(x, rail_y + 40), Vector2(x + dx, rail_y), STEEL, 1)
	view.draw_rect(Rect2(53, rail_y - 7, 534, 13), INK)
	view.draw_rect(Rect2(53, rail_y - 6, 534, 2), STEEL)
	view.draw_rect(Rect2(53, rail_y + 1, 534, 3), RUST)
	for i in 49:
		var tick := 4 if i % 4 == 0 else 2
		view.draw_rect(Rect2(128 + i * 8, rail_y - 4, 1, tick), EDGE)


static func _rope(view, anchor: Vector2, eye: Vector2, color: Color, snapped: bool) -> void:
	var tint := RED if snapped else color
	if view.has_sheet("anchor-trolley"):
		# the trolley rides the beam; the cable leaves its shackle, a braided steel line with its colour on the core
		var pin := anchor + Vector2(0, 9)
		var cut := pin.lerp(eye, 0.36) if snapped else eye
		view.draw_line(pin, cut, INK, 4)
		view.draw_line(pin, cut, STEEL, 2)
		var n := int(pin.distance_to(cut) / 4.0)
		for i in n:
			if i % 2 == 0:
				view.draw_rect(Rect2(pin.lerp(cut, (i + 0.5) / maxf(n, 1)).round(), Vector2(1, 1)), tint)
		if snapped:
			for i in 5:
				view.draw_line(cut, cut + Vector2(i * 2 - 4, 5 + i % 3), RED, 1)
		elif color == AMBER:
			var splice := pin.lerp(eye, 0.45)
			view.draw_line(splice, pin.lerp(eye, 0.52), RUST, 4)
			view.draw_line(splice, splice + Vector2(-5, 1), AMBER)
			view.draw_line(splice, splice + Vector2(3, 5), AMBER)
		view.prop("anchor-trolley", anchor)
		view.draw_rect(Rect2((anchor + Vector2(-3, -3)).round(), Vector2(6, 5)), Color(tint, 0.9))
		view.draw_rect(Rect2((anchor + Vector2(-2, -3)).round(), Vector2(2, 1)), Color("fff6e0"))
		return
	var end := anchor.lerp(eye, 0.36) if snapped else eye
	view.draw_line(anchor, end, INK, 5)
	view.draw_line(anchor, end, tint, 2)
	if snapped:
		for i in 5:
			view.draw_line(end, end + Vector2(i * 2 - 4, 5 + i % 3), RED, 1)
	elif color == AMBER:
		# A frayed splice identifies the lower-rated cable even when it is unloaded.
		var splice := anchor.lerp(eye, 0.45)
		view.draw_line(splice, anchor.lerp(eye, 0.52), RUST, 5)
		view.draw_line(splice, splice + Vector2(-6, 1), AMBER)
		view.draw_line(splice, splice + Vector2(4, 6), AMBER)
	view.draw_rect(Rect2(anchor - Vector2(10, 7), Vector2(20, 16)), INK)
	view.draw_rect(Rect2(anchor - Vector2(8, 5), Vector2(16, 12)), STEEL)
	view.draw_rect(Rect2(anchor - Vector2(8, 5), Vector2(16, 2)), tint)
	view.draw_circle(anchor + Vector2(0, 2), 4, INK)
	view.draw_circle(anchor + Vector2(0, 2), 2, tint)


static func _draw_deck(view, left: Vector2, right: Vector2, armed: bool) -> void:
	if view.has_sheet("hazard-deck"):
		view.tile_x("hazard-deck", left.x, right.x, left.y)
		if armed:
			view.draw_rect(Rect2(left.round(), Vector2(right.x - left.x, 1)), CYAN)
		for end in [left, right]:
			view.prop("deck-end", end)
		return
	var width := right.x - left.x
	view.draw_rect(Rect2(left, Vector2(width, 15)), INK)
	view.draw_rect(Rect2(left, Vector2(width, 3)), CYAN if armed else EDGE)
	view.draw_rect(Rect2(left + Vector2(2, 4), Vector2(width - 4, 7)), IRON)
	for x in range(int(left.x) + 4, int(right.x) - 7, 12):
		view.draw_line(Vector2(x, left.y + 11), Vector2(x + 5, left.y + 5), AMBER, 4)
	for end in [left, right]:
		view.draw_rect(Rect2(end + Vector2(-5, 0), Vector2(10, 16)), STEEL)
		view.draw_rect(Rect2(end + Vector2(-3, 4), Vector2(6, 7)), INK)
		view.draw_rect(Rect2(end + Vector2(-2, 5), Vector2(4, 4)), EDGE)


static func _console(view, feet: Vector2, armed: bool) -> void:
	if view.has_sheet("yard-console"):
		view.prop("yard-console-armed" if armed else "yard-console", feet, view.kit_t())
		return
	view.draw_rect(Rect2(feet - Vector2(6, 22), Vector2(12, 22)), IRON)
	view.draw_rect(Rect2(feet - Vector2(10, 29), Vector2(20, 15)), STEEL)
	view.draw_rect(Rect2(feet - Vector2(8, 27), Vector2(16, 10)), INK)
	view.draw_rect(Rect2(feet - Vector2(6, 25), Vector2(12, 5)), GREEN if armed else CYAN)
	view.draw_rect(Rect2(feet - Vector2(9, 3), Vector2(18, 3)), STEEL)


static func _gate(view, sim) -> void:
	var wall: Dictionary = sim.world.wall
	var height: float = float(wall.h) if is_nan(view.wall_h) else view.wall_h
	if height <= 0:
		return
	var top: Vector2 = view.m2p(Vector2(wall.x, height))
	var width: float = view.mlen(wall.thick)
	var size := Vector2(width, view.mlen(height))
	var tint := GREEN if sim.outcome.get("win", false) else AMBER
	if view.has_sheet("shutter-gate"):
		var cx := roundf(top.x + width * 0.5)
		view.tile_y("shutter-gate", cx, top.y, top.y + size.y)
		view.draw_rect(Rect2(cx - 10, top.y - 3, 20, 3), INK)
		view.draw_rect(Rect2(cx - 10, top.y - 3, 20, 1), tint)
		return
	view.draw_rect(Rect2(top, size), STEEL)
	view.draw_rect(Rect2(top, Vector2(2, size.y)), tint)
	for y in range(4, int(size.y) - 3, 12):
		view.draw_rect(Rect2(top + Vector2(4, y), Vector2(width - 5, 3)), IRON)


static func draw_captions(layer: Node2D, view, sim) -> void:
	_gauge(layer, view, sim, 0.0, "Л", sim.left_angle, sim.left_force, sim.p.left_limit, CYAN)
	_gauge(layer, view, sim, 10.55, "П  ИЗНОШ.", sim.right_angle, sim.right_force, sim.p.right_limit, AMBER)
	sim._caption(layer, view, sim.feet() + Vector2(-0.64, 1.52), "E  ПУЛЬТ", CYAN)
	if sim.broken.is_empty():
		var offset := -0.54 if sim.load_kg >= 100 else -0.44
		sim._caption(layer, view, sim.eye + Vector2(offset, 2.58), "%.0f кг" % sim.load_kg, Color("e7ebf1"))
	var gate_color := GREEN if sim.outcome.get("win", false) else EDGE
	sim._caption(layer, view, Vector2(sim.world.exit_x - 0.53, 0.48), "ВЫХОД >", gate_color)


static func _gauge(layer: Node2D, view, sim, x: float, name: String, angle: float, force: float, limit: float, color: Color) -> void:
	var at := Vector2(x, 4.68)
	var tint := RED if force > limit else color
	sim._caption(layer, view, at, "%s   %.0f°" % [name, angle], tint)
	sim._caption(layer, view, at - Vector2(0, 0.44), "%.1f / %.0f Н" % [force, limit], Color("edf0f6"))
	var corner: Vector2 = view.m2p(at - Vector2(0, 0.63)) * 2.0
	layer.draw_rect(Rect2(corner, Vector2(148, 9)), INK)
	layer.draw_rect(Rect2(corner + Vector2(2, 2), Vector2(144 * minf(1.0, force / limit), 5)), tint)


static func _yard(view) -> void:
	# Slivers of sunlight through the exhaust above the distant foundries.
	view.draw_rect(view.area, Color("171f33"))
	for i in 24:
		var sky := Color("171f33").lerp(Color("48516a"), i / 23.0)
		if i > 14:
			sky = sky.lerp(Color("a46459"), (i - 14) / 9.0)
		view.draw_rect(Rect2(0, 40 + i * 8, 640, 8), sky)
	var sun := Vector2(115, 185)
	for radius in [59, 42, 29]:
		view.draw_circle(sun, radius, Color("ffb06a19"))
	view.draw_circle(sun, 18, Color("f9b974"))
	for i in 36:
		var cloud_x := (i * 103) % 690 - 50
		var cloud_y := 76 + (i * i * 7 + i * 13) % 128
		view.draw_rect(Rect2(cloud_x, cloud_y, 22 + i * 17 % 72, 1 + i % 3), Color("22293e45"))
	for i in 37:
		var x := i * 18
		var roof := 207 + (i * 59 + i * i) % 28
		view.draw_rect(Rect2(x, roof, 19, 66), Color("464052"))
		if i % 4 == 0:
			view.draw_rect(Rect2(x + 7, roof - 23, 4, 23), Color("464052"))
			view.draw_rect(Rect2(x + 8, roof - 25, 2, 2), Color("ea9468"))
	_crane(view, Vector2(169, 174), 0.66, Color("363449"))
	_crane(view, Vector2(403, 190), -0.5, Color("3e3849"))
	_crane(view, Vector2(555, 119), -1.1, Color("23293b"))
	_crane(view, Vector2(40, 132), 0.88, Color("272b40"))
	# The foreground yard is in shadow. Open scraps show through between the walkways.
	view.draw_rect(Rect2(0, 245, 640, 115), Color("1b2132"))
	for i in 21:
		var x := i * 32
		var roof := 230 + (i * i * 5 + i * 3) % 16
		view.draw_rect(Rect2(x, roof, 32, 28), Color("282c3e"))
		view.draw_rect(Rect2(x, roof - 1, 34, 2), Color("3d3a4b"))
		for j in 4:
			var light := Color("ab7153") if (i + j * 3) % 7 == 0 else Color("433c49")
			view.draw_rect(Rect2(x + 4 + j * 6, roof + 5, 4, 2), light)
	for i in 44:
		var x := (i * 91) % 652
		var y := 274 + (i * i * 3 + i * 7) % 25
		var bend := Vector2(21 - (i % 3) * 8, i % 4 * 7 - 10)
		var start := Vector2(x - 18, y + 7)
		var end := Vector2(x, y) + bend
		view.draw_line(start, end, Color("242c3d"), 9)
		view.draw_line(start + Vector2(0, -4), end + Vector2(0, -4), Color("343545"), 1)
	view.draw_rect(Rect2(0, 305, 640, 55), INK)
	for i in 26:
		var x := (i * 51) % 640
		var y := 321 + i * 21 % 38
		view.draw_line(Vector2(x - 12, y), Vector2(x + 22, y + 12), Color("1a2030"), 5)
		view.draw_circle(Vector2(x + 19, y), 7, Color("252b39"))
		view.draw_circle(Vector2(x + 19, y), 4, INK)


static func _crane(view, base: Vector2, scale: float, paint: Color) -> void:
	view.draw_set_transform(base, 0, Vector2(scale, absf(scale)))
	for i in 11:
		var y := i * 14
		view.draw_line(Vector2(-7, y), Vector2(7, y + 14), paint, 2)
		view.draw_line(Vector2(7, y), Vector2(-7, y + 14), paint, 2)
	view.draw_rect(Rect2(-8, 0, 3, 155), paint)
	view.draw_rect(Rect2(5, 0, 3, 155), paint)
	view.draw_rect(Rect2(-34, -8, 150, 3), paint)
	view.draw_rect(Rect2(-34, 0, 150, 2), paint)
	for i in 15:
		var x := i * 10 - 34
		view.draw_line(Vector2(x, 0), Vector2(x + 8, -8), paint, 2)
	view.draw_rect(Rect2(-34, -7, 17, 16), paint)
	view.draw_rect(Rect2(8, 0, 12, 11), paint)
	view.draw_rect(Rect2(13, 3, 6, 4), Color("b07456"))
	view.draw_line(Vector2(0, -33), Vector2(0, -7), paint, 4)
	for x in [-32, 48, 112]:
		view.draw_line(Vector2(0, -32), Vector2(x, -7), paint, 1)
	view.draw_rect(Rect2(-2, -35, 4, 2), Color("ed8461"))
	view.draw_rect(Rect2(83, 0, 1, 46), paint)
	view.draw_rect(Rect2(88, 0, 1, 46), paint)
	view.draw_rect(Rect2(81, 45, 10, 7), paint)
	view.draw_line(Vector2(85, 51), Vector2(85, 58), paint, 2)
	view.draw_line(Vector2(85, 58), Vector2(89, 55), paint, 2)
	view.draw_set_transform(Vector2.ZERO)
