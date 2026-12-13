extends RefCounted
## All contact points use the same yard coordinates as the simulation.
const INK := Color("101725")
const STEEL := Color("516179")
const ICE := Color("85ecff")
const GOLD := Color("ffcb6a")
const GREEN := Color("8ef7ae")
const RED := Color("ff8166")
const WHITE := Color("f3efdc")


static func draw(v, s, running: bool) -> void:
	var w: Dictionary = s.world
	var start: Vector2 = v.m2p(s.feet())
	var lip: Vector2 = v.m2p(Vector2(w.launch_x + w.rail_length, 0))
	var gate: Vector2 = v.m2p(Vector2(w.gate_x, 0))
	var track: float = v.m2p(Vector2(0, w.deck_y)).y + 16
	for x in range(0, 640, 38):
		v.draw_rect(Rect2(x, track, 12, 70), INK)
		v.draw_line(Vector2(x, track), Vector2(x + 38, track + 28), STEEL, 3)
	v.tile_x("track-floor", 0, 640, track)
	v.tile_x("yard-walkway", 0, start.x, start.y)
	v.tile_x("hazard-deck", start.x, lip.x, start.y)
	v.draw_rect(Rect2(start.x, start.y, lip.x - start.x, 3), ICE)
	for i in range(0, int(w.rail_length) + 1):
		var x: float = start.x + v.mlen(i)
		v.draw_rect(Rect2(x, start.y, 2, 7 if i % 3 == 0 else 3), WHITE)
	v.prop("yard-console-armed" if running else "yard-console", start - Vector2(12, 0), v.kit_t())
	if not running:
		v.draw_rect(Rect2(start + Vector2(11, -29), Vector2(3, 29)), GOLD)
	v.draw_rect(Rect2(lip.x - 6, lip.y - 3, 7, 9), GOLD)
	# The gate slides down at the deadline. A passed gate closes behind Leo.
	var open: bool = s.t <= s.p.gate_time
	var light := GREEN if open else RED
	v.draw_rect(Rect2(gate.x - 22, 142, 44, 10), INK)
	v.draw_rect(Rect2(gate.x - 18, 144, 36, 3), light)
	v.tile_y("shutter-gate", gate.x, 152, 186 if open else track - 16)
	v.draw_dashed_line(Vector2(gate.x, 186), Vector2(gate.x, track - 16), light, 1, 4)
	var width: float = v.mlen(w.deck_width)
	var cart: Vector2 = v.m2p(Vector2(s.cart(s.t), w.deck_y))
	_cart(v, cart, width, s.aboard)
	if not running:
		for i in 25:
			var at: float = lerpf(s.rail_time, s.landing_time, i / 24.0)
			var pt: Vector2 = v.m2p(s.trajectory(at))
			v.draw_circle(pt, 3 if i == 24 else 1.5, GOLD)
		var projected: Vector2 = v.m2p(Vector2(s.cart(s.landing_time), w.deck_y))
		v.draw_rect(Rect2(projected.x - width * 0.5, projected.y, width, 10), ICE, false, 2)
	elif s.trail.size() > 1:
		for pt in s.trail:
			v.draw_circle(v.m2p(pt), 1, GOLD)


static func _cart(v, c: Vector2, width: float, caught: bool) -> void:
	var x := c.x - width * 0.5
	v.draw_rect(Rect2(x, c.y, width, 13), INK)
	v.draw_rect(Rect2(x + 2, c.y + 3, width - 4, 7), STEEL)
	v.draw_rect(Rect2(x, c.y, width, 3), GREEN if caught else ICE)
	for i in range(4, int(width) - 5, 9):
		v.draw_line(Vector2(x + i, c.y + 9), Vector2(x + i + 4, c.y + 4), GOLD, 3)
	for dx in [-15, 15]:
		v.draw_circle(c + Vector2(dx, 13), 5, INK)
		v.draw_circle(c + Vector2(dx, 13), 2, STEEL)


static func captions(layer, v, s) -> void:
	var w: Dictionary = s.world
	var live: bool = v.running
	var a: float = 0.0 if s.airborne or s.aboard else s.p.accel
	var ratio: float = s.heat(s.t if live else s.rail_time)
	var tint := RED if ratio > 1.0 or s.outcome.get("code") == "heat" else GOLD
	var left := maxf(0, s.p.gate_time - s.t)
	var passed: bool = s.t >= s.gate_time and s.gate_time <= s.p.gate_time
	var timing := "ПРОЙДЕНО" if passed else "%.2f с осталось" % left
	if not live:
		timing = "%.2f / 3 с" % s.gate_time if s.gate_time <= s.landing_time else "Недолёт"
	var y := 8.6
	for panel in [Rect2(61, 205, 412, 99), Rect2(620, 205, 260, 66), Rect2(915, 205, 254, 99)]:
		layer.draw_rect(panel, Color("090e18cd"))
	s._caption(layer, v, Vector2(-2.4, y), "x = x0 + v0 t + a t² / 2", ICE, 12)
	s._caption(layer, v, Vector2(-2.4, y - 1), "vx %.2f м/с     ax %.2f м/с²" % [s.vel.x, a], WHITE, 12)
	s._caption(layer, v, Vector2(-2.4, y - 2), "Нагрев %.0f%%" % (ratio * 100.0), tint, 12)
	var bar: Vector2 = v.m2p(Vector2(2.6, y - 1.8)) * 2
	layer.draw_rect(Rect2(bar, Vector2(142, 8)), INK)
	layer.draw_rect(Rect2(bar, Vector2(142 * minf(1, ratio), 8)), tint)
	s._caption(layer, v, Vector2(14.8, y), "ВОРОТА  18 м", GREEN, 12)
	s._caption(layer, v, Vector2(14.8, y - 1), timing, GREEN if passed or left > 0 else RED, 12)
	s._caption(layer, v, Vector2(24, y), "ВАГОН  5 м/с", ICE, 12)
	s._caption(layer, v, Vector2(24, y - 1), "Лео  %.1f м" % s.horizontal(s.landing_time), GOLD, 12)
	s._caption(layer, v, Vector2(24, y - 2), "Вагон  %.1f м" % s.cart(s.landing_time), ICE, 12)
	s._caption(layer, v, Vector2(10.5, 1.45), "12 м", GOLD, 12)
	if not live:
		s._caption(layer, v, Vector2(-2.5, 2.25), "E  ПУСК", ICE, 12)
