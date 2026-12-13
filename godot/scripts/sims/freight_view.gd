extends RefCounted
## All contact points use the same yard coordinates as the simulation.
const INK := Color("101725")
const STEEL := Color("516179")
const ICE := Color("85ecff")
const GOLD := Color("ffcb6a")
const GREEN := Color("8ef7ae")
const RED := Color("ff8166")
const WHITE := Color("f3efdc")
const DECK := Color("3c4a5e")
const DECK_LIT := Color("8fa3b8")
const FRAME := Color("2a3446")
const FRAME_LIT := Color("56657c")
const HAZ := Color("e0a72e")
const HAZ_DARK := Color("1a1610")
const WHEEL := Color("566278")
const WHEEL_LIT := Color("b4c2d4")


static func draw(v, s, running: bool) -> void:
	var w: Dictionary = s.world
	var start: Vector2 = v.m2p(s.feet())
	var lip: Vector2 = v.m2p(Vector2(w.launch_x + w.rail_length, 0))
	var gate: Vector2 = v.m2p(Vector2(w.gate_x, 0))
	var track: float = v.m2p(Vector2(0, w.deck_y)).y + 16
	# the trestle under the track: riveted columns, X-bracing in two tiers (art/fx_src/kit/rail-trestle.js)
	v.tile_x("rail-trestle", 0, 640, track)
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
	# two guide posts frame the opening down to the deck; the shutter rolls up into its housing
	v.tile_y("rig-post", gate.x - 3, 152, track - 16)
	v.tile_y("rig-post", gate.x + 21, 152, track - 16)
	v.tile_y("shutter-gate", gate.x, 152, 186 if open else track - 16)
	v.shutter_head(Vector2(gate.x + 9, 152), light)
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


## the flatbed: a riveted deck with a lit lip, a hazard-striped side frame between buffer beams, a bogie beam
## underneath on two flanged wheels with hubs and axle boxes; the status lamp on the deck edge (green: he is aboard)
static func _cart(v, c: Vector2, width: float, caught: bool) -> void:
	var x := floorf(c.x - width * 0.5)
	var w := floorf(width)
	var y := floorf(c.y)
	# the deck: a light lip, the plate in two tones, rivets every 8 px
	v.draw_rect(Rect2(x - 1, y, w + 2, 4), INK)
	v.draw_rect(Rect2(x, y, w, 1), DECK_LIT)
	v.draw_rect(Rect2(x, y + 1, w, 2), DECK)
	for rx in range(int(x) + 4, int(x + w) - 3, 8):
		v.draw_rect(Rect2(rx, y + 2, 1, 1), DECK_LIT)
	# the side frame: dark rails top and bottom, a sunk hazard band between them, a seam every 16 px
	v.draw_rect(Rect2(x, y + 3, w, 8), INK)
	v.draw_rect(Rect2(x + 3, y + 4, w - 6, 1), FRAME_LIT)
	var band := Rect2(x + 4, y + 5, w - 8, 4)
	v.draw_rect(band, HAZ_DARK)
	var k := 0
	while k < int(band.size.x) + 4:
		for dy in 4:
			var px := band.position.x + k - dy
			if px >= band.position.x and px < band.end.x:
				v.draw_rect(Rect2(px, band.position.y + dy, 3, 1).intersection(band), HAZ)
		k += 7
	for sx in range(int(x) + 16, int(x + w) - 8, 16):
		v.draw_rect(Rect2(sx, y + 4, 1, 6), INK)
	v.draw_rect(Rect2(x + 3, y + 9, w - 6, 1), FRAME)
	# buffer beams at both ends
	for bx in [x - 2, x + w - 2]:
		v.draw_rect(Rect2(bx, y + 3, 4, 7), INK)
		v.draw_rect(Rect2(bx + 1, y + 4, 2, 5), FRAME)
		v.draw_rect(Rect2(bx + 1, y + 4, 2, 1), FRAME_LIT)
	# the bogie beam and two axle boxes
	v.draw_rect(Rect2(c.x - 22, y + 11, 44, 3), INK)
	v.draw_rect(Rect2(c.x - 21, y + 11, 42, 1), FRAME)
	for dx in [-15, 15]:
		var hub := Vector2(floorf(c.x) + dx, y + 15)
		v.draw_circle(hub, 5.5, INK)                 # the tyre
		v.draw_arc(hub, 4.5, PI * 1.05, PI * 1.6, 6, WHEEL_LIT, 1)
		v.draw_circle(hub, 3.5, WHEEL)               # the disc
		v.draw_circle(hub, 1.6, INK)                 # the hub
		v.draw_rect(Rect2(hub - Vector2(0, 0), Vector2(1, 1)), WHEEL_LIT)
		v.draw_rect(Rect2(hub.x - 3, y + 10, 6, 3), FRAME)   # the axle box over it
		v.draw_rect(Rect2(hub.x - 3, y + 10, 6, 1), FRAME_LIT)
	# the status lamp on the deck edge
	var lamp := Vector2(x + w - 6, y - 2)
	v.draw_rect(Rect2(lamp, Vector2(3, 2)), GREEN if caught else ICE)
	v.draw_circle(lamp + Vector2(1.5, 1), 4, Color(GREEN if caught else ICE, 0.18))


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
