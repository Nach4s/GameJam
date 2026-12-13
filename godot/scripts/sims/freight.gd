extends "res://scripts/sims/projectile.gd"
## Reuse the projectile state, trail and ghost. No drag here, so evaluate the
## parabola analytically, including takeoff and contact between fixed ticks.
const Art := preload("res://scripts/sims/freight_view.gd")
const Hero := preload("res://scripts/hero.gd")
const RIDE := 0.6

var rail_time: float
var exit_speed: float
var gate_time: float
var landing_time: float
var heat_time: float
var miss: float
var stop_time: float
var result: String
var airborne := false
var aboard := false


func setup(lv: Dictionary, params: Dictionary) -> void:
	super.setup(lv, params)
	airborne = false
	aboard = false
	vel = Vector2(p.v0, 0)
	exit_speed = sqrt(p.v0 * p.v0 + 2.0 * p.accel * world.rail_length)
	rail_time = 2.0 * world.rail_length / (p.v0 + exit_speed)
	gate_time = rail_time + (world.gate_x - world.launch_x - world.rail_length) / exit_speed
	landing_time = rail_time + (p.kick + sqrt(p.kick * p.kick - 2.0 * world.gravity * world.deck_y)) / world.gravity
	# Resistive heating is proportional to current squared. For fixed mass
	# and drive gain the normalized thermal load is a² times powered time.
	heat_time = world.heat_limit / (p.accel * p.accel) if p.accel > 0 else INF
	miss = horizontal(landing_time) - cart(landing_time)
	if heat_time < rail_time:
		result = "heat"
		stop_time = heat_time
	elif gate_time > landing_time:
		result = "slow"
		stop_time = landing_time
	elif gate_time > p.gate_time:
		result = "late"
		stop_time = gate_time
	elif absf(miss) + Hero.HALF_W > world.deck_width * 0.5:
		result = "miss"
		stop_time = landing_time
	else:
		result = "aboard"
		stop_time = landing_time + RIDE


func bounds() -> Rect2:
	return Rect2(-1, -3.5, world.width, world.height)


func feet() -> Vector2:
	return Vector2(world.console_x, 0)


func solids(_ledge: float, _wall: float, _open: bool) -> Array:
	return [{id = "start", x0 = world.launch_x + 0.8, x1 = 40, top = 2.0, climb = false}]


func cart(at: float) -> float:
	return world.cart_x + p.cart_speed * at


func horizontal(at: float) -> float:
	if at < rail_time:
		return world.launch_x + p.v0 * at + 0.5 * p.accel * at * at
	return world.launch_x + world.rail_length + exit_speed * (at - rail_time)


func trajectory(at: float) -> Vector2:
	var flight := maxf(0, at - rail_time)
	return Vector2(horizontal(at), p.kick * flight - 0.5 * world.gravity * flight * flight)


func heat(at: float) -> float:
	return p.accel * p.accel * minf(at, rail_time) / world.heat_limit


func step() -> void:
	if done:
		return
	steps += 1
	t = minf(steps * DT, stop_time)
	aboard = result == "aboard" and t >= landing_time
	airborne = t >= rail_time and not aboard
	if aboard:
		# The padded bed captures Leo at the contact offset, then carries him.
		pos = Vector2(cart(t) + miss, world.deck_y)
		vel = Vector2(p.cart_speed, 0)
	else:
		pos = trajectory(t)
		vel = Vector2(exit_speed, p.kick - world.gravity * (t - rail_time)) if airborne else Vector2(p.v0 + p.accel * t, 0)
		if steps % 12 == 0:
			trail.append(pos)
	if t >= stop_time:
		finish(aboard, result)
		outcome.details = {"distance": "%.1f" % (pos.x - world.launch_x), "arrival": "%.2f" % gate_time,
			"offset": "%.2f" % absf(miss), "side": "левее" if miss < 0 else "правее",
			"advice": "Увеличь скорость." if miss < 0 else "Снизь скорость."}


func draw(view, running: bool) -> void:
	Art.draw(view, self, running)


func draw_captions(layer: Node2D, view) -> void:
	Art.captions(layer, view, self)
