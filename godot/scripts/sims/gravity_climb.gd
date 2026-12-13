extends "res://scripts/sims/sim_base.gd"
## Both field strengths are local to their side of the marked boundary.
## The released block falls from rest through a constant field without drag.

const LOCK_TOP := 0.4
const FRAME := Color("343e50")
const STEEL := Color("647287")
const LIFT := Color("76dfed")
const DROP := Color("e3ac58")
const OPEN := Color("a3ffad")

var dropping := false
var block_height := 0.0  # bottom of the block, metres above the lock
var impact_speed := 0.0
var impact_energy := 0.0
var _fall_time := 0.0


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	dropping = false
	block_height = float(p.drop_height)
	impact_energy = 0.0
	impact_speed = 0.0
	_fall_time = sqrt(2.0 * block_height / gravity_at(float(world.shaft_x)))


func feet() -> Vector2:
	return Vector2(float(world.console_x), 0.0)


func stack_h() -> float:
	return 0.0


func gravity_at(x: float) -> float:
	return float(p.g_jump) if x < float(world.zone_boundary) else float(p.g_drop)


func at_release(x: float, y: float, on: String) -> bool:
	var gantry: Dictionary = world.gantry
	return on == "gantry" and absf(y - float(gantry.h)) < 0.05 and absf(x - float(gantry.release_x)) <= 0.75


func solids(_ledge: float, wall_h: float, open: bool) -> Array:
	var gantry: Dictionary = world.gantry
	var wall: Dictionary = world.wall
	var out := [{id = "gantry", x0 = gantry.x0, x1 = gantry.x1, top = gantry.h, climb = false}]
	var gate_h := float(wall.h) if is_nan(wall_h) else wall_h
	if not open or gate_h > 0.0:
		out.append({id = "wall", x0 = wall.x, x1 = float(wall.x) + float(wall.thick), top = gate_h, climb = false})
	return out


func begin_drop() -> void:
	if not done:
		dropping = true


func step() -> void:
	if not dropping or done:
		return
	steps += 1
	t = minf(t + DT, _fall_time)
	var g := gravity_at(float(world.shaft_x))
	block_height = maxf(0.0, float(p.drop_height) - 0.5 * g * t * t)
	if t >= _fall_time:
		block_height = 0.0
		dropping = false
		impact_speed = g * _fall_time
		impact_energy = float(p.mass) * g * float(p.drop_height)
		var broken := impact_energy >= float(p.lock_energy)
		finish(broken, "broken" if broken else "weak_impact")
		outcome["details"] = {
			"speed": "%.1f" % impact_speed, "energy": "%.1f" % impact_energy,
			"required": "%.0f" % float(p.lock_energy)
		}


## Offline drop-only evaluation. Reaching the release switch is tested through the hero controller.
func run_to_end() -> Dictionary:
	begin_drop()
	return super.run_to_end()


func draw(view, _running: bool) -> void:
	if view.backdrop == null:               # the tether's own backdrop (art/bg/tether) when there is one
		_draw_observation_bay(view)
	if view.has_sheet("tether-floor"):
		_draw_kit(view)
		return
	var gantry: Dictionary = world.gantry
	var left := float(gantry.x0)
	var right := float(gantry.x1)
	var top := float(gantry.h)
	_rect(view, left, 0.0, right - left, top, FRAME)
	_rect(view, left, top - 0.12, right - left, 0.12, STEEL)
	_rect(view, left, 0.0, 0.09, top, LIFT)
	for i in 4:
		var x := left + 0.15 + i * 0.8
		_rect(view, x, 0.15, 0.62, top - 0.48, Color("242f41"))
		view.draw_line(view.m2p(Vector2(x, 0.15)), view.m2p(Vector2(x + 0.62, top - 0.33)), FRAME, 3)
	_console(view, float(world.console_x), 0.0, LIFT)
	_console(view, float(gantry.release_x), top, DROP)

	var shaft := float(world.shaft_x)
	var suspension := LOCK_TOP + float(p.drop_height) + 0.68
	for offset in [-0.52, 0.52]:
		_rect(view, shaft + float(offset), LOCK_TOP, 0.05, suspension - LOCK_TOP, FRAME)
	_rect(view, shaft - 0.64, suspension, 1.28, 0.22, STEEL)
	var block_y := LOCK_TOP + block_height
	_rect(view, shaft - 0.36, block_y, 0.72, 0.68, Color("ae7844"))
	_rect(view, shaft - 0.36, block_y + 0.55, 0.72, 0.13, DROP)
	_rect(view, shaft - 0.14, block_y + 0.2, 0.28, 0.16, FRAME)
	var broken := bool(outcome.get("win", false))
	_rect(view, shaft - 0.56, 0.0, 1.12, LOCK_TOP, STEEL)
	_rect(view, shaft - 0.56, LOCK_TOP - 0.13, 1.12, 0.13, OPEN if broken else DROP)

	var gate_x := float(world.wall.x)
	var gate_h := float(world.wall.h) if is_nan(view.wall_h) else float(view.wall_h)
	var gate_w := float(world.wall.thick)
	if gate_h > 0.0:
		_rect(view, gate_x, 0.0, gate_w, gate_h, STEEL)
		_rect(view, gate_x, 0.0, 0.07, gate_h, OPEN if broken else DROP)
	_rect(view, float(world.console_x) - 0.6, -0.12, float(world.zone_boundary) - float(world.console_x) + 0.6, 0.08, LIFT.darkened(0.3))
	_rect(view, float(world.zone_boundary), -0.12, gate_x - float(world.zone_boundary), 0.08, DROP.darkened(0.3))


## the same layout in the pixelfx kit: the station deck, a lattice gantry with a catwalk, a release lever, the
## counterweight on guide rails, a bolted floor lock and a roll-up shutter
func _draw_kit(view) -> void:
	if view._amb != null and "clear_ribbon" in view._amb:
		view._amb.clear_ribbon = true      # the drop shaft hangs on the ribbon: no climbers through the block
	var ground: float = view.m2p(Vector2.ZERO).y
	view.tile_x("tether-floor", view.area.position.x, view.area.end.x, ground)
	var ink := Color("0c0f16")
	var gantry: Dictionary = world.gantry
	var left: Vector2 = view.m2p(Vector2(float(gantry.x0), float(gantry.h)))
	var right: Vector2 = view.m2p(Vector2(float(gantry.x1), 0.0))
	# the gantry: a dark body, lattice legs at both ends, X bracing between, the catwalk on top
	view.draw_rect(Rect2(left, right - left), Color("161d29"))
	var panels := 3
	var span := (right.x - left.x - 20) / panels
	for i in panels:
		var a := Vector2(left.x + 10 + i * span, left.y + 5)
		var b := Vector2(a.x + span, right.y - 2)
		view.draw_line(a, b, Color("2a3c56"), 2)
		view.draw_line(Vector2(a.x, b.y), Vector2(b.x, a.y), Color("2a3c56"), 2)
	for x in [left.x + 7, right.x - 7]:
		view.tile_y("gantry-leg", x, left.y + 4, ground)
	view.draw_rect(Rect2(left.x, left.y + 6, 2, ground - left.y - 6), LIFT)
	view.tile_x("catwalk", left.x, right.x, left.y)
	view.prop("yard-console", view.m2p(Vector2(float(world.console_x), 0.0)), view.kit_t())
	view.prop("release-lever", view.m2p(Vector2(float(gantry.release_x), float(gantry.h))), view.kit_t())

	# the drop shaft: two guide rails, the hanger beam, the block, the lock
	var shaft := float(world.shaft_x)
	var suspension := LOCK_TOP + float(p.drop_height) + 0.68
	var rail_top: Vector2 = view.m2p(Vector2(shaft, suspension))
	var rail_bot: Vector2 = view.m2p(Vector2(shaft, LOCK_TOP))
	for offset in [-0.52, 0.52]:
		view.tile_y("guide-rail", rail_top.x + view.mlen(float(offset)), rail_top.y, rail_bot.y)
	view.tile_x("gantry-beam", view.m2p(Vector2(shaft - 0.64, 0)).x, view.m2p(Vector2(shaft + 0.64, 0)).x, rail_top.y - 4)
	view.prop("counterweight", view.m2p(Vector2(shaft, LOCK_TOP + block_height)))
	var broken := bool(outcome.get("win", false))
	var lock_left: Vector2 = view.m2p(Vector2(shaft - 0.56, 0.0))
	view.prop("lock-clamp", lock_left)
	view.draw_rect(Rect2(lock_left.x + 13, lock_left.y - 13, 10, 2), OPEN if broken else DROP)

	var gate_x := float(world.wall.x)
	var gate_h := float(world.wall.h) if is_nan(view.wall_h) else float(view.wall_h)
	if gate_h > 0.0:
		var top_left: Vector2 = view.m2p(Vector2(gate_x, gate_h))
		var cx := roundf(top_left.x + view.mlen(float(world.wall.thick)) * 0.5)
		view.tile_y("shutter-gate", cx, top_left.y, ground)
		view.draw_rect(Rect2(cx - 10, top_left.y - 3, 20, 3), ink)
		view.draw_rect(Rect2(cx - 10, top_left.y - 3, 20, 1), OPEN if broken else DROP)
	# the two field zones, as light strips set into the deck
	_rect(view, float(world.console_x) - 0.6, -0.12, float(world.zone_boundary) - float(world.console_x) + 0.6, 0.06, LIFT.darkened(0.2))
	_rect(view, float(world.zone_boundary), -0.12, gate_x - float(world.zone_boundary), 0.06, DROP.darkened(0.2))


func _draw_observation_bay(view) -> void:
	# From inside the tether the valley is a thin ribbon of lights below the window.
	var area: Rect2 = view.area
	view.draw_rect(area, Color("151d2c"))
	for i in 46:
		var point := Vector2((59 * i + 13) % 640, (i * i * 7 + 41) % 210)
		view.draw_rect(Rect2(point, Vector2(2, 1)), Color("485263"))
	# The tether climbs past the lit rim of the planet. The window frame stays in silhouette.
	var horizon := PackedVector2Array([
		Vector2(0, 246), Vector2(94, 218), Vector2(188, 195), Vector2(287, 177),
		Vector2(391, 164), Vector2(504, 157), Vector2(640, 156),
	])
	var planet := horizon.duplicate()
	planet.append(Vector2(640, 308))
	planet.append(Vector2(0, 308))
	view.draw_colored_polygon(planet, Color("283547"))
	view.draw_polyline(horizon, Color("4e6479"), 2)
	for i in 16:
		var x := 31 + i * 41
		var y := 238 + (i * 17) % 28
		view.draw_rect(Rect2(x, y, 9 + i % 5, 1), Color("635a50"))
		view.draw_rect(Rect2(x + 14, y + 1, 3, 1), Color("bc955c"))
	for i in 48:
		var x := i * 15 - 30
		var roof := 244 + (i * i + i * 13) % 34
		view.draw_rect(Rect2(x, roof, 15, 308 - roof), Color("242e40"))
		if i % 3 != 0:
			view.draw_rect(Rect2(x + 5, roof + 5, 3, 1), Color("9c764b"))
	for i in 5:
		var x := i * 162 - 18
		view.draw_line(Vector2(x, 0), Vector2(x + 24, 308), Color("202939"), 6)
		view.draw_line(Vector2(x + 3, 0), Vector2(x + 27, 308), Color("374354"), 1)
		view.draw_line(Vector2(x + 4, 80), Vector2(x + 42, 0), Color("2c3747"), 4)
		view.draw_rect(Rect2(x + 8, 92, 6, 3), Color("596474"))
	var ground: float = view.m2p(Vector2.ZERO).y
	view.draw_rect(Rect2(0, ground, area.size.x, area.end.y - ground), FRAME)
	view.draw_line(Vector2(0, ground), Vector2(area.end.x, ground), STEEL, 2)
	for i in 11:
		var x := i * 64
		view.draw_rect(Rect2(x + 2, ground + 7, 60, 17), Color("293342"))
		view.draw_rect(Rect2(x + 5, ground + 10, 2, 2), STEEL)
		view.draw_rect(Rect2(x + 57, ground + 10, 2, 2), STEEL)


func _rect(view, x: float, y: float, w: float, h: float, color: Color) -> void:
	var corner: Vector2 = view.m2p(Vector2(x, y + h))
	view.draw_rect(Rect2(corner, view.m2p(Vector2(x + w, y)) - corner), color)


func _console(view, x: float, y: float, color: Color) -> void:
	_rect(view, x - 0.23, y, 0.46, 0.8, FRAME)
	_rect(view, x - 0.29, y + 0.52, 0.58, 0.32, STEEL)
	_rect(view, x - 0.22, y + 0.59, 0.44, 0.17, color)


func draw_captions(layer: Node2D, view) -> void:
	var gantry: Dictionary = world.gantry
	var shaft := float(world.shaft_x)
	var gate_color := OPEN if outcome.get("win", false) else Color("ccd2da")
	_caption(layer, view, feet() + Vector2(-0.48, 1.38), "E  FIELD", LIFT)
	_caption(layer, view, Vector2(float(gantry.release_x) - 0.84, float(gantry.h) + 1.42), "E  RELEASE", DROP)
	_caption(layer, view, Vector2(float(gantry.x0) + 0.14, float(gantry.h) - 0.72), "%.1f m" % float(gantry.h), Color("dbe4ea"))
	_caption(layer, view, Vector2(shaft - 0.42, LOCK_TOP + float(p.drop_height) + 1.05), "%.0f kg" % float(p.mass), DROP)
	_caption(layer, view, Vector2(shaft - 0.44, 1.4), "LOCK", gate_color)
	_caption(layer, view, Vector2(float(world.exit_x) - 0.58, 0.38), "EXIT >", gate_color)
