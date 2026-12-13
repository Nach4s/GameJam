extends "res://scripts/sims/sim_base.gd"
## Distances in 1000 km, time in 1000 s, velocity in km/s. The station
## and debris are test particles on exact circular orbits around the same mass.
const Art := preload("res://scripts/sims/orbit_view.gd")

class Flight:
	var r: Vector2
	var v: Vector2

	func _init(position: Vector2, velocity: Vector2) -> void:
		r = position
		v = velocity

	# Velocity Verlet. Each kick is radial, so neither kick nor drift
	# changes r cross v. Only a player impulse changes angular momentum.
	func advance(dt: float, mu: float) -> void:
		var k := 0.5 * dt * mu
		v -= r * (k / (r.length_squared() * r.length()))
		r += v * dt
		v -= r * (k / (r.length_squared() * r.length()))

	func boosted(dv: float) -> Vector2:
		return v + Vector2(-r.y, r.x).normalized() * dv

var ship: Flight
var launched := false
var inside := false
var remaining: int
var ready_now := false
var missed_window := false
var early_until := -INF
var last_burn := -INF
var path := PackedVector2Array()
var station_rate: float
var forecast_hit := ""
var capturing := false
var _capture_start: float
var _offset: Vector2
var _relative: Vector2


func setup(lv: Dictionary, params: Dictionary) -> void:
	super.setup(lv, params)
	ship = Flight.new(Vector2(p.radius, 0), Vector2(0, p.speed))
	station_rate = circular(world.station_r) / world.station_r
	remaining = int(world.budget)
	last_burn = -INF
	inside = false
	capturing = false
	launched = false
	ready_now = false
	missed_window = false
	early_until = -INF
	_predict()


func bounds() -> Rect2:
	return Rect2(0, -0.8125, world.width, world.height)


func feet() -> Vector2:
	return Vector2(world.console_x, 0)


func solids(_ledge: float, _wall: float, _open: bool) -> Array:
	return [] if inside else [{id = "terminal", x0 = world.console_x + 0.8, x1 = 16, top = 2, climb = false}]


func circular(radius: float) -> float:
	return sqrt(world.mu / radius)


func station(at: float) -> Vector2:
	return Vector2.from_angle(world.phase + station_rate * at) * world.station_r


func target_velocity(target: Vector2) -> Vector2:
	return Vector2(-target.y, target.x) * station_rate


func debris(body: Array, at: float) -> Vector2:
	return Vector2.from_angle(body[1] + circular(body[0]) / body[0] * at) * body[0]


func energy() -> float:
	return ship.v.length_squared() * 0.5 - world.mu / ship.r.length()


func launch() -> void:
	launched = true
	_update_cue()


func run_to_end() -> Dictionary:
	launch()
	return super.run_to_end()


# The console ignores early taps. Keep unrestricted impulses available
# to the physics solver and tests, independently of HUD timing.
func press_space() -> bool:
	if not launched or done or capturing or remaining == 0:
		return false
	if not ready_now:
		early_until = t + 0.7
		return false
	return impulse()


func impulse() -> bool:
	if not launched or done or capturing or remaining == 0 or t - last_burn < 0.25:
		return false
	ship.v = ship.boosted(world.impulse)
	remaining -= 1
	last_burn = t
	missed_window = false
	early_until = -INF
	_predict()
	_update_cue()
	return true


func time_scale() -> float:
	# Give the player reaction time without changing the integration step.
	if ready_now:
		return 0.055 if remaining == world.budget else 0.15
	return 0.8


func _hazard(r: Vector2, at: float) -> String:
	if r.length() <= world.planet:
		return "planet"
	if r.length() >= world.limit:
		return "lost"
	for body in world.debris:
		if r.distance_to(debris(body, at)) <= world.collision:
			return "debris"
	return ""


func _can_match(f: Flight, target: Vector2, margin: float) -> bool:
	return f.r.distance_to(target) <= world.capture * margin and (
		f.boosted(world.impulse).distance_to(target_velocity(target)) <= world.safe_speed * margin)


func _update_cue() -> void:
	ready_now = false
	if remaining == 0 or t - last_burn < 0.25:
		return
	if remaining == 1:
		ready_now = _can_match(ship, station(t), 0.97)
		return
	# Test a burn now and a second one near the moving port. Only the
	# instruments use this coarser forecast. It never moves the player.
	var probe := Flight.new(ship.r, ship.boosted(world.impulse))
	for i in range(1, 181):
		var at := t + i / 30.0
		probe.advance(1.0 / 30, world.mu)
		if at > world.duration or _hazard(probe.r, at) != "":
			return
		var target := station(at)
		if _can_match(probe, target, 0.78):
			ready_now = true
			return
		if probe.r.distance_to(target) < world.hull:
			return


func _predict() -> void:
	# Coast until contact or the end of the flight window. Cache between burns.
	path = PackedVector2Array([ship.r])
	forecast_hit = ""
	var probe := Flight.new(ship.r, ship.v)
	for i in range(1, floori((world.duration - t) * 30) + 1):
		probe.advance(1.0 / 30, world.mu)
		path.append(probe.r)
		forecast_hit = _hazard(probe.r, t + i / 30.0)
		if forecast_hit != "":
			break


# Inside the low-speed approach corridor the station takes over with
# precision thrusters. Cubic Hermite guidance relative to the moving port
# matches both position and velocity at handover and at hard dock.
func _approach() -> void:
	var duration: float = world.approach_time
	var u := clampf((t - _capture_start) / duration, 0, 1)
	var target := station(t)
	ship.r = target + _offset * ((1 + 2 * u) * (1 - u) * (1 - u)) + _relative * (duration * u * (1 - u) * (1 - u))
	ship.v = target_velocity(target) + _offset * (6 * u * (u - 1) / duration) + _relative * ((1 - u) * (1 - 3 * u))
	var code := _hazard(ship.r, t)
	if code != "":
		finish(false, code)
	elif u >= 1:
		finish(true, "docked")


func step() -> void:
	if not launched or done:
		return
	steps += 1
	t = steps * DT
	if capturing:
		_approach()
		return
	ship.advance(DT, world.mu)
	var target := station(t)
	var gap := ship.r.distance_to(target)
	var relative := ship.v.distance_to(target_velocity(target))
	var code := _hazard(ship.r, t)
	if code == "":
		if energy() >= 0:
			code = "escape"
		elif gap <= world.capture and relative <= world.safe_speed and remaining < world.budget:
			capturing = true
			ready_now = false
			_capture_start = t
			_offset = ship.r - target
			_relative = ship.v - target_velocity(target)
			path.clear()
			return
		elif gap <= world.hull:
			code = "impact"
		elif t >= world.duration:
			code = "unused" if remaining > 0 else "miss"
	if code != "":
		ready_now = false
		finish(false, code)
		outcome.details = {"relative": "%.2f" % relative}
	elif steps % 6 == 0 or remaining == 1:
		var was_ready := ready_now
		_update_cue()
		if was_ready and not ready_now:
			missed_window = true


func draw(view, _running: bool) -> void:
	Art.draw(view, self)


func draw_captions(layer: Node2D, _view) -> void:
	Art.instruments(layer, self)
