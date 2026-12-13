extends RefCounted
## The shaft scrolls behind fixed instruments. Only the distant service galleries
## move in parallax. The gate edges, landing collar and shuttle use flight metres.

const INK := Color("101625")
const FRAME := Color("252f43")
const IRON := Color("35435a")
const STEEL := Color("596c82")
const EDGE := Color("9ab2c0")
const CYAN := Color("78ebfa")
const GREEN := Color("8cf7ba")
const AMBER := Color("ffbb61")
const RED := Color("ff6957")
const CABIN := Color("f9ebc9")
const ORANGE := Color("ed7438")
const CENTRE := 320
const PX := 5.0


static func draw(view, sim) -> void:
	var origin := roundi(sim.screen_y(0))
	var dock_y := roundi(sim.screen_y(sim.world.dock_height)) - 18
	if view.backdrop != null:
		# the launch shaft's own picture, carried down as he climbs; its pad, arms and crew stay out (the
		# player flies the rocket), and only the inner rails of the shaft are drawn over it
		view.back_live = false
		view.back_scroll = float(origin - 288)
		view._back.queue_redraw()
	else:
		_gallery(view, origin - 288, sim.altitude / sim.world.dock_height)
	for layer in sim.world.layers:
		if layer.height > 0:
			_condensation(view, roundi(sim.screen_y(layer.height)), sim.t)
	for side in 2:
		if side == 1:
			view.draw_set_transform(Vector2(640, 0), 0, Vector2(-1, 1))
		if view.backdrop != null:
			_rails(view, origin)
		else:
			_wall(view, origin)
		if origin < 362:
			_launch_deck(view, origin + 20)
	view.draw_set_transform(Vector2.ZERO)
	if origin < 362:
		_station(view, roundi(view.m2p(sim.feet()).x), origin + 20)
	for gate in sim.world.gates:
		var y := roundi(sim.screen_y(gate.height))
		if y < -15 or y > 375:
			continue
		var left := roundi(CENTRE + (gate.x - gate.half_gap) * PX)
		var right := roundi(CENTRE + (gate.x + gate.half_gap) * PX)
		var tint := GREEN if sim.altitude > gate.height + 4.6 else CYAN
		_bulkhead(view, left, y, tint)
		view.draw_set_transform(Vector2(640, 0), 0, Vector2(-1, 1))
		_bulkhead(view, 640 - right, y, tint)
		view.draw_set_transform(Vector2.ZERO)
	if dock_y >= -12:
		_collar(view, dock_y, roundi(sim.world.dock_half_width * PX), sim.outcome.get("win", false))
	var centre := Vector2(CENTRE + sim.x * PX, sim.screen_y(sim.altitude)).round()
	view.draw_set_transform(centre)
	_shuttle(view, sim)
	view.draw_set_transform(Vector2.ZERO)


static func draw_captions(layer: Node2D, view, sim) -> void:
	if not sim.launched:
		sim._caption(layer, view, sim.feet() + Vector2(-0.82, 1.27), "E  СТАРТ", CYAN)
	# Labels are in the full-resolution viewport. Convert art pixels to the
	# stationary walker's metres so the same outlined type is used everywhere.
	for i in sim.world.gates.size():
		var y := roundi(sim.screen_y(sim.world.gates[i].height))
		if y > (20 if sim.launched else 115) and y < 318:
			sim._caption(layer, view, Vector2(2, (316 - y) / 32.0), "%02d" % (i + 1), EDGE)
	var dock := roundi(sim.screen_y(sim.world.dock_height)) - 18
	if dock > 44:
		sim._caption(layer, view, Vector2(5.53, (333 - dock) / 32.0), "СТЫКОВКА", GREEN)


static func _box(view, x: int, y: int, w: int, h: int, color: Color) -> void:
	view.draw_rect(Rect2(x, y, w, h), color)


static func _gallery(view, scroll: int, ascent: float) -> void:
	view.draw_rect(view.area, INK)
	var top := Color("293851").lerp(Color("121a32"), ascent)
	var bottom := Color("62403d").lerp(Color("29586b"), ascent)
	for i in 30:
		_box(view, 180, i * 12, 280, 12, top.lerp(bottom, pow(i / 30.0, 2)))
	# The skylight brightens above the launch fumes.
	for i in 70:
		var x := 182 + i * 103 % 277
		var y := (i * i * 11 + i * 17 + roundi(scroll * 0.08)) % 360
		_box(view, x, y, 1 + i % 2, 1, Color("566175").lerp(EDGE, ascent))
	var drift := roundi(scroll * 0.32)
	for i in 4:
		var y := (i * 130 + 40 + drift) % 520 - 70
		_box(view, 180, y, 280, 3, Color("202c40"))
		_box(view, 180, y + 3, 280, 1, Color("56678180"))
		for j in 13:
			_box(view, 186 + j * 22, y - 8, 1, 8, Color("253147"))
		_box(view, 180, y - 8, 280, 1, Color("253147"))
		for side in [-1, 1]:
			var x: int = CENTRE + side * 110
			_box(view, x - 13, y - 80, 26, 130, Color("19273b80"))
			_box(view, x - 14, y - 80, 3, 130, Color("222e43"))
			_box(view, x + 12, y - 80, 3, 130, Color("222e43"))
			for j in 4:
				view.draw_line(Vector2(x - 11, y - 80 + 32 * j), Vector2(x + 11, y - 48 + 32 * j), Color("212d41"), 2)
			_box(view, x - 12, y + 6, 24, 15, Color("202b40"))
			for j in 3:
				_box(view, x - 9 + j * 7, y + 9, 4, 4, Color("906653") if i % 2 else Color("405269"))
	for i in 7:
		var y := (i * 63 + roundi(scroll * 0.6)) % 441 - 40
		_box(view, 180, y, 280, 10, Color("7ca8c008"))
		_box(view, 180, y, 280, 2, Color("74bad20a"))


## Wisps from the vents mark the boundaries between the air layers.
static func _condensation(view, y: int, t: float) -> void:
	if y < -18 or y > 378:
		return
	for i in 18:
		var mist := fmod(t * 0.42 + i * 0.34, 1.0)
		var w := 15 + int(mist * 54)
		var x := 180 + int(mist * 58)
		if i % 2:
			x = 640 - x - w
		var h := roundi(sin(i * 17 + t) * (4 + mist * 8))
		_box(view, x, y + h, w, 1 + i % 3, Color(CYAN, (1.0 - mist) * 0.1))


## One side, reflected around x=320 for the other. The last bright pixel on
## the inner rail is immediately outside the flyable area.
static func _wall(view, origin: int) -> void:
	for x in [12, 24, 98, 126]:
		_box(view, x, 0, 12, 360, Color("1d2639"))
		_box(view, x + 2, 0, 2, 360, FRAME)
	for i in 5:
		var y := (origin + i * 92) % 460 - 92
		view.draw_line(Vector2(46, y), Vector2(120, y + 90), Color("192235"), 9)
		_box(view, 0, y + 3, 168, 9, Color("1e283b"))
		_box(view, 0, y + 14, 168, 1, FRAME)
		_box(view, 69, y + 1, 18, 13, FRAME)
		_box(view, 73, y + 5, 10, 2, Color("9c6748"))
		_box(view, 121, y + 3, 34, 9, FRAME)
		_box(view, 135, y + 7, 33, 1, IRON)
	_box(view, 146, 0, 12, 360, FRAME)
	_box(view, 150, 0, 2, 360, IRON)
	_box(view, 161, 0, 18, 360, IRON)
	_box(view, 162, 0, 4, 360, FRAME)
	_box(view, 172, 0, 5, 360, INK)
	_box(view, 179, 0, 1, 360, EDGE)
	for i in 8:
		var y := (origin + i * 54) % 432 - 54
		_box(view, 157, y, 22, 10, INK)
		_box(view, 157, y + 1, 19, 6, STEEL)
		_box(view, 160, y + 3, 2, 2, INK)
		_box(view, 171, y + 3, 2, 2, INK)
		_box(view, 173, y + 19, 2, 12, Color("a36b46"))
		_box(view, 173, y + 19, 2, 5, AMBER)
		for j in 4:
			_box(view, 166, y + 12 + j * 10, 3, 1, STEEL)


## the inner edge of the flyable column, over the backdrop: the rail and its brackets (one side, mirrored)
static func _rails(view, origin: int) -> void:
	_box(view, 161, 0, 18, 360, Color(IRON, 0.85))
	_box(view, 162, 0, 4, 360, FRAME)
	_box(view, 172, 0, 5, 360, INK)
	_box(view, 179, 0, 1, 360, EDGE)
	for i in 8:
		var y := (origin + i * 54) % 432 - 54
		_box(view, 157, y, 22, 10, INK)
		_box(view, 157, y + 1, 19, 6, STEEL)
		_box(view, 160, y + 3, 2, 2, INK)
		_box(view, 171, y + 3, 2, 2, INK)
		_box(view, 173, y + 19, 2, 12, Color("a36b46"))
		_box(view, 173, y + 19, 2, 5, AMBER)


static func _launch_deck(view, y: int) -> void:
	if view.has_sheet("yard-walkway"):
		view.tile_x("yard-walkway", 0, 296, y)
	else:
		_box(view, 0, y, 296, 54, FRAME)
		_box(view, 0, y, 296, 2, EDGE)
		_box(view, 0, y + 5, 296, 6, INK)
		for i in 9:
			var x := i * 33
			_box(view, x + 1, y + 13, 30, 39, Color("1a2234"))
			_box(view, x + 3, y + 15, 26, 1, IRON)
			_box(view, x + 5, y + 17, 2, 2, STEEL)
			_box(view, x + 25, y + 17, 2, 2, STEEL)
	# Recessed engine well and retracted launch arms.
	_box(view, 296, y + 8, 24, 50, INK)
	_box(view, 296, y + 10, 3, 42, STEEL)
	_box(view, 306, y - 2, 14, 6, IRON)
	_box(view, 306, y - 2, 14, 2, AMBER)
	_box(view, 279, y - 7, 13, 8, STEEL)
	_box(view, 282, y - 21, 7, 14, IRON)
	_box(view, 283, y - 21, 2, 14, EDGE)
	_box(view, 279, y - 24, 13, 6, INK)
	_box(view, 281, y - 23, 9, 3, AMBER)
	_box(view, 292, y - 23, 8, 3, STEEL)
	view.draw_line(Vector2(290, y - 16), Vector2(307, y + 1), STEEL, 3)


static func _station(view, x: int, y: int) -> void:
	if view.has_sheet("yard-console"):
		view.prop("yard-console", Vector2(x, y), view.kit_t())
	else:
		_box(view, x - 6, y - 22, 12, 22, IRON)
		_box(view, x - 10, y - 29, 20, 15, STEEL)
		_box(view, x - 8, y - 27, 16, 10, INK)
		_box(view, x - 6, y - 25, 12, 5, CYAN)
		_box(view, x - 9, y - 3, 18, 3, STEEL)
	_box(view, 232, y - 45, 6, 45, INK)
	for j in 5:
		_box(view, 233, y - 6 - 9 * j, 4, 5, AMBER)
	_box(view, 229, y - 49, 12, 10, INK)
	_box(view, 232, y - 47, 6, 5, RED)


static func _bulkhead(view, end: int, y: int, tint: Color) -> void:
	_box(view, 168, y - 5, end - 168, 10, INK)
	_box(view, 170, y - 5, end - 170, 1, EDGE)
	_box(view, 170, y - 4, end - 170, 7, IRON)
	for x in range(end - 16, 180, -11):
		for j in 6:
			_box(view, x - j, y - 3 + j, 5, 1, AMBER)
	_box(view, 170, y - 7, 15, 14, STEEL)
	_box(view, 174, y - 3, 7, 6, INK)
	_box(view, end - 11, y - 5, 11, 10, INK)
	_box(view, end - 9, y - 3, 4, 6, STEEL)
	_box(view, end - 3, y - 5, 3, 10, tint)
	view.draw_circle(Vector2(end - 2, y), 10, Color(tint, 0.11))
	for j in 3:
		_box(view, end - 1, y - 10 - j * 6, 1, 3, Color(tint, 0.55))
		_box(view, end - 1, y + 7 + j * 6, 1, 3, Color(tint, 0.55))
	# Approach arrows point inward, outside the gap.
	for i in 4:
		_box(view, end - 15 + i, y + 8 + i, 3, 7 - 2 * i, tint)


static func _collar(view, y: int, half: int, docked: bool) -> void:
	_box(view, 180, y - 82, 280, 60, INK)
	_box(view, 180, y - 44, 280, 20, IRON)
	for i in 14:
		_box(view, 184 + i * 20, y - 42, 12, 13, FRAME)
		_box(view, 184 + i * 20, y - 29, 12, 1, STEEL)
	for side in 2:
		if side == 1:
			view.draw_set_transform(Vector2(640, 0), 0, Vector2(-1, 1))
		var edge := CENTRE - half
		_box(view, 180, y - 24, edge - 180, 24, FRAME)
		_box(view, 180, y - 7, edge - 180, 5, STEEL)
		_box(view, edge - 18, y - 24, 18, 24, INK)
		_box(view, edge - 15, y - 20, 10, 18, IRON)
		_box(view, edge - 3, y - 20, 3, 20, GREEN)
		_box(view, edge, y - 20, half, 20, INK)
		_box(view, edge, y - 3, half, 3, GREEN if docked else CYAN)
		for i in 5:
			_box(view, edge, y + 3 + i * 8, 1, 4, Color(GREEN, 0.65))
	view.draw_set_transform(Vector2.ZERO)


static func _shuttle(view, sim) -> void:
	# All solid pixels fit inside x = [-9, 9), y = [-18, 18).
	var tick := int(sim.t * 24)
	if sim.engine_on and not sim.done:
		var flame := 15 + (tick * 7) % 9
		view.draw_circle(Vector2(0, 23), 16, Color("ffa44d22"))
		view.draw_circle(Vector2(0, 22), 9, Color("ff844038"))
		for i in 5:
			_box(view, i * 2 - 5, 17, 2, flame - absi(i - 2) * 5, ORANGE)
		_box(view, -3, 17, 6, 10 + tick % 4, AMBER)
		_box(view, -2, 17, 4, 7, Color("fff8da"))
		_box(view, -1, 23, 2, 5, Color("fff8da"))
		for i in 7:
			var x := (i * 7 + tick / 3) % 15 - 7
			_box(view, x, 25 + (tick * 3 + i * 11) % 25, 1, 2, Color("ffbe6e90"))
	if sim.launched and not sim.done and sim.steer != 0:
		var jet := 4 + tick % 4
		_box(view, -6 - jet if sim.steer > 0 else 6, 4, jet, 2, CYAN)
	# Three fairing silhouettes: tapered, rounded and flat.
	var kit := "shuttle-sharp" if sim.p.nose < 0.4 else ("shuttle-round" if sim.p.nose < 0.75 else "shuttle-blunt")
	if view.has_sheet(kit):
		view.prop(kit, Vector2.ZERO)
		return
	var tip := 1 if sim.p.nose < 0.4 else (3 if sim.p.nose < 0.75 else 5)
	for i in 10:
		var width := mini(6, tip + i / 2)
		_box(view, -width, i - 18, 2 * width, 1, INK)
		if i > 0:
			_box(view, 1 - width, i - 18, 2 * width - 2, 1, ORANGE)
			_box(view, 1 - width, i - 18, 1, 1, AMBER)
			_box(view, width - 2, i - 18, 1, 1, Color("af4732"))
	for side in [-1, 1]:
		var x: int = side * 4
		view.draw_line(Vector2(x, 4), Vector2(x * 2, 10), INK, 2)
		_box(view, -9 if side < 0 else 5, 9, 4, 7, INK)
		_box(view, -8 if side < 0 else 5, 8, 3, 6, ORANGE)
		_box(view, -8 if side < 0 else 6, 13, 2, 2, AMBER)
	_box(view, -6, -8, 12, 23, INK)
	_box(view, -5, -8, 10, 20, EDGE)
	_box(view, -5, -8, 8, 20, CABIN)
	_box(view, -5, -7, 1, 18, Color("fffaf0"))
	_box(view, -4, -6, 8, 7, INK)
	_box(view, -3, -5, 6, 5, Color("236485"))
	_box(view, -3, -5, 5, 2, CYAN)
	_box(view, -3, -5, 2, 3, Color("d0fbff"))
	_box(view, -5, 3, 10, 2, ORANGE)
	_box(view, -4, 7, 2, 3, STEEL)
	_box(view, -1, 7, 3, 1, STEEL)
	_box(view, -5, 12, 10, 2, IRON)
	_box(view, -3, 14, 6, 3, STEEL)
	_box(view, -4, 16, 8, 2, INK)
	_box(view, -3, 16, 6, 1, EDGE)
	if sim.done and not sim.outcome.get("win", false):
		view.draw_arc(Vector2.ZERO, 22, 0, TAU, 28, RED, 2)
