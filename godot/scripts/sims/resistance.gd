extends "res://scripts/sims/desk_base.gd"
## A 1D crate path on three surfaces. The pusher supplies a constant force over its stroke.
## Static friction has a fixed 0.05 margin over the slope slider (kinetic friction).
## At the smooth slope/floor join, tangential speed carries into the next segment.

const STATIC_MARGIN := 0.05
const CRATE := Vector2(0.6, 0.5)
const STUCK_WAIT := 0.6
const SLOPE_COLOR := Color("c99756")
const FLOOR_COLOR := Color("6b758a")
const BRAKE_COLOR := Color("c77556")
const PLATE_COLOR := Color("00d6e9")

var _slope_angle := 0.0
var _slope_length := 0.0
var _floor_length := 0.0
var _track_height := 0.0
var _top := Vector2.ZERO
var _tangent := Vector2.ZERO
var _ramp_end_x := 0.0
var _brake_x := 0.0
var _plate_start := 0.0
var _plate_end := 0.0
var _track_end := 0.0
var _push_distance := 0.0

var _segments: Array[Dictionary] = []
var _segment_index := 0
var _end_time := 0.0
var _end_distance := 0.0
var _end_speed := 0.0
var _end_code := ""
var _distance := 0.0
var _forces := {}


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	var slope: Dictionary = world.slope
	_slope_angle = deg_to_rad(float(slope.angle))
	_slope_length = float(slope.length)
	_push_distance = float(slope.push_distance)
	_floor_length = float(world.floor_length)
	_track_height = float(world.track_height)
	_tangent = Vector2(cos(_slope_angle), -sin(_slope_angle))
	_top = Vector2(float(slope.x), _track_height - _tangent.y * _slope_length)
	_ramp_end_x = _top.x + _tangent.x * _slope_length
	_brake_x = _ramp_end_x + _floor_length
	_plate_start = _brake_x + float(world.plate.from)
	_plate_end = _brake_x + float(world.plate.to)
	_track_end = float(world.track_end)

	_segments.clear()
	_segment_index = 0
	_end_time = 0.0
	_end_distance = 0.0
	_end_speed = 0.0
	_end_code = ""
	_distance = 0.0
	_forces.clear()
	pos = _top
	trail = PackedVector2Array([pos])
	miss = 0.0

	var mass := float(p.mass)
	var push := float(p.push)
	var g := gravity()
	var weight_down_slope := mass * g * sin(_slope_angle)
	var normal_force := mass * g * cos(_slope_angle)
	var max_static := (float(p.mu_slope) + STATIC_MARGIN) * normal_force
	var drive_force := push + weight_down_slope
	if drive_force <= max_static:
		_forces = {"static_force": "%.1f" % max_static, "drive_force": "%.1f" % drive_force}
		_end_time = STUCK_WAIT
		_end_code = "stuck"
		return

	var ramp_accel := (weight_down_slope - float(p.mu_slope) * normal_force) / mass
	_plan_segment(_push_distance, ramp_accel + push / mass)
	if _plan_segment(_slope_length - _push_distance, ramp_accel):
		_end_code = "slope_stop"
		return
	if _plan_segment(_floor_length, -float(p.mu_floor) * g):
		_end_code = "floor_stop"
		return
	_plan_segment(_track_end - _brake_x, -float(p.mu_brake) * g)
	var stop_x := _position_at(_end_distance).x
	if stop_x < _plate_start:
		_end_code = "brake_short"
	elif stop_x <= _plate_end:
		_end_code = "plate"
	else:
		_end_code = "overshoot"


## Solve each constant-acceleration segment exactly, including stopping halfway through.
## The fixed-step playback samples this path, so crossing a surface never skips friction.
func _plan_segment(length: float, accel: float) -> bool:
	var end_speed_sq := _end_speed * _end_speed + 2.0 * accel * length
	var stops_here := accel < 0.0 and end_speed_sq <= 0.0
	var distance := _end_speed * _end_speed / (-2.0 * accel) if stops_here else length
	var end_speed := sqrt(maxf(0.0, end_speed_sq))
	var speed_sum := _end_speed + end_speed
	if speed_sum <= 0.0:
		return true
	_segments.append({"t": _end_time, "s": _end_distance, "v": _end_speed, "a": accel})
	_end_time += 2.0 * distance / speed_sum
	_end_distance += distance
	_end_speed = end_speed
	return stops_here


func step() -> void:
	if done:
		return
	t = minf(t + DT, _end_time)
	steps += 1
	if t >= _end_time:
		_distance = _end_distance
		pos = _position_at(_distance)
		miss = pos.x - (_plate_start + _plate_end) * 0.5
		finish(_end_code == "plate", _end_code)
		if not _forces.is_empty():
			outcome["details"] = _forces
		else:
			var edge := _plate_end if _end_code == "overshoot" else _plate_start
			outcome.details = {"distance": "%.2f" % absf(edge - pos.x),
				"force": "%.0f" % (p.mu_brake * p.mass * gravity())}
		return
	if _segments.is_empty():  # Held by static friction.
		return
	while _segment_index + 1 < _segments.size() and t >= float(_segments[_segment_index + 1].t):
		_segment_index += 1
	var segment := _segments[_segment_index]
	var dt := t - float(segment.t)
	_distance = float(segment.s) + (float(segment.v) + 0.5 * float(segment.a) * dt) * dt
	pos = _position_at(_distance)
	add_trail()


func _position_at(distance: float) -> Vector2:
	if distance < _slope_length:
		return _top + _tangent * distance
	return Vector2(_ramp_end_x + distance - _slope_length, _track_height)


func feet() -> Vector2:
	return Vector2(float(world.console_x), 0.0)


func stack_h() -> float:
	return 0.0


func solids(ledge: float, wall_h: float, open: bool) -> Array:
	return [] if open and wall_h <= 0.0 else super.solids(ledge, wall_h, open)


func draw(view, running: bool) -> void:
	if view.has_sheet("plant-floor"):
		_draw_kit(view, running)
		return
	var ground: float = view.m2p(Vector2.ZERO).y
	view.draw_rect(Rect2(view.area.position.x, ground, view.area.size.x, view.area.end.y - ground), COL_GROUND)

	var console := feet()
	view.draw_rect(Rect2(view.m2p(console + Vector2(-0.3, 0.75)), Vector2(19, 24)), FLOOR_COLOR)
	view.draw_rect(Rect2(view.m2p(console + Vector2(-0.22, 0.67)), Vector2(14, 7)), PLATE_COLOR)

	var ramp_end := Vector2(_ramp_end_x, _track_height)
	var brake_start := Vector2(_brake_x, _track_height)
	view.draw_line(view.m2p(_top - _tangent * (CRATE.x * 0.5)), view.m2p(ramp_end), SLOPE_COLOR, 3.0)
	view.draw_line(view.m2p(_top), view.m2p(_position_at(_push_distance)), PLATE_COLOR, 3.0)
	view.draw_line(view.m2p(ramp_end), view.m2p(brake_start), FLOOR_COLOR, 3.0)
	var bumper := Vector2(_track_end + CRATE.x * 0.5, _track_height)
	view.draw_line(view.m2p(brake_start), view.m2p(bumper), BRAKE_COLOR, 3.0)
	view.draw_line(view.m2p(bumper), view.m2p(bumper + Vector2(0, 0.25)), BRAKE_COLOR, 3.0)
	var active := bool(outcome.get("win", false))
	var plate_color := Color("80e68c") if active else PLATE_COLOR
	view.draw_line(view.m2p(Vector2(_plate_start, _track_height)), view.m2p(Vector2(_plate_end, _track_height)), plate_color, 4.0)

	draw_trail(view, running)
	var tilt := -_slope_angle if _distance < _slope_length else 0.0
	draw_tilted_box(view, pos, CRATE.x, CRATE.y, tilt, Color("e2bc6a"))

	var wall: Dictionary = world.wall
	var height: float = float(wall.h) if is_nan(view.wall_h) else view.wall_h
	if height > 0.0:
		var top_left: Vector2 = view.m2p(Vector2(float(wall.x), height))
		view.draw_rect(Rect2(top_left, Vector2(view.mlen(float(wall.thick)), ground - top_left.y)), FLOOR_COLOR)


## the same layout in the pixelfx kit: plant floor, a ribbed chute on legs, a roller track with its brake run and
## pressure plate, a banded crate, the console and a roll-up shutter
func _draw_kit(view, running: bool) -> void:
	var ground: float = view.m2p(Vector2.ZERO).y
	view.tile_x("plant-floor", view.area.position.x, view.area.end.x, ground)
	var ink := Color("0c0f16")
	var leg := Color("3d4859")

	var ramp_start: Vector2 = view.m2p(_top - _tangent * (CRATE.x * 0.5))
	var ramp_end: Vector2 = view.m2p(Vector2(_ramp_end_x, _track_height))
	var brake_start: Vector2 = view.m2p(Vector2(_brake_x, _track_height))
	var bumper: Vector2 = view.m2p(Vector2(_track_end + CRATE.x * 0.5, _track_height))
	var plate_a: Vector2 = view.m2p(Vector2(_plate_start, _track_height))
	var plate_b: Vector2 = view.m2p(Vector2(_plate_end, _track_height))
	# legs first, so the decks sit on them
	for i in 4:
		var q := ramp_start.lerp(ramp_end, 0.12 + i * 0.27)
		view.draw_rect(Rect2(q.x - 2, q.y + 3, 5, ground - q.y - 3), ink)
		view.draw_rect(Rect2(q.x - 1, q.y + 3, 2, ground - q.y - 3), leg)
	var x := ramp_end.x + 8
	while x < bumper.x:
		view.draw_rect(Rect2(x - 2, ramp_end.y + 6, 5, ground - ramp_end.y - 6), ink)
		view.draw_rect(Rect2(x - 1, ramp_end.y + 6, 2, ground - ramp_end.y - 6), leg)
		x += 28
	view.tile_line("ramp-deck", ramp_start, ramp_end)
	# the pusher stroke at the top of the chute, lit while it runs
	view.draw_line(view.m2p(_top), view.m2p(_position_at(_push_distance)), PLATE_COLOR, 2.0)
	view.tile_x("track-floor", ramp_end.x, brake_start.x, ramp_end.y)
	view.tile_x("brake-pad", brake_start.x, bumper.x, ramp_end.y)
	var active := bool(outcome.get("win", false))
	view.tile_x("pressure-plate-on" if active else "pressure-plate", plate_a.x, plate_b.x, ramp_end.y)
	view.draw_rect(Rect2(bumper.x - 1, bumper.y - 9, 4, 16), ink)
	view.draw_rect(Rect2(bumper.x, bumper.y - 8, 2, 14), Color("a86434"))

	view.prop("yard-console-armed" if active else "yard-console", view.m2p(feet()), view.kit_t())

	draw_trail(view, running)
	var tilt := -_slope_angle if _distance < _slope_length else 0.0
	view.prop_turned("crate", view.m2p(pos), -tilt)

	var wall: Dictionary = world.wall
	var height: float = float(wall.h) if is_nan(view.wall_h) else view.wall_h
	if height > 0.0:
		var top_left: Vector2 = view.m2p(Vector2(float(wall.x), height))
		var cx := roundf(top_left.x + view.mlen(float(wall.thick)) * 0.5)
		view.tile_y("shutter-gate", cx, top_left.y, ground)
		view.draw_rect(Rect2(cx - 10, top_left.y - 3, 20, 3), ink)
		view.draw_rect(Rect2(cx - 10, top_left.y - 3, 20, 1), Color("80e68c") if active else PLATE_COLOR)


func draw_captions(layer: Node2D, view) -> void:
	var console := feet()
	var ramp_end := Vector2(_ramp_end_x, _track_height)
	var brake_start := Vector2(_brake_x, _track_height)
	var active := bool(outcome.get("win", false))
	var plate_color := Color("a3ffad") if active else Color("90f6ff")
	_caption(layer, view, console + Vector2(-0.08, 1.55), "E", PLATE_COLOR)
	_caption(layer, view, _top + Vector2(0.7, 0.15), "СКЛОН 25°", SLOPE_COLOR.lightened(0.45))
	_caption(layer, view, ramp_end + Vector2(0.22, -0.39), "ПОЛ", FLOOR_COLOR.lightened(0.62))
	_caption(layer, view, brake_start + Vector2(0.03, -0.39), "ТОРМОЗ", BRAKE_COLOR.lightened(0.45))
	_caption(layer, view, Vector2(_plate_start, _track_height + 0.72), "ПЛИТА", plate_color)
	_caption(layer, view, Vector2(float(world.exit_x) - 0.55, 0.35), "ВЫХОД >", plate_color if active else FLOOR_COLOR.lightened(0.62))
