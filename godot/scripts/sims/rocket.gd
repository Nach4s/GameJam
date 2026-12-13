extends "res://scripts/sims/sim_base.gd"
## A crew shuttle in the launch shaft. Walking uses the normal platform view.
## Flight has its own coordinates in metres, with (0, 0) at the launch cradle.

const RocketView := preload("res://scripts/sims/rocket_view.gd")
const Instruments := preload("res://scripts/sims/rocket_instruments.gd")
const HALF_WIDTH := 1.8
const HALF_HEIGHT := 3.6
const GATE_HALF_HEIGHT := 1.0
const SIDE_SPEED := 20.0
const SIDE_ACCEL := 70.0
const SIDE_BRAKE := 94.0

var launched := false
var engine_on := false
var fuel := 0.0
var x := 0.0
var vx := 0.0
var steer := 0.0
var altitude := 0.0
var speed := 0.0
var coast_apex := 0.0
var cut_ready := false
var gate_index := 0
var _cut_at := -1.0


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	launched = false
	engine_on = false
	fuel = float(p.fuel)
	x = 0.0
	vx = 0.0
	steer = 0.0
	altitude = 0.0
	speed = 0.0
	coast_apex = 0.0
	cut_ready = false
	gate_index = 0
	_cut_at = -1.0


func bounds() -> Rect2:
	return Rect2(0, 0, 12, 7) if launched else super.bounds()


func feet() -> Vector2:
	return Vector2(float(world.console_x), 0)


func solids(_ledge: float, _wall_h: float, _open: bool) -> Array:
	return [{id = "pad", x0 = world.barrier_x, x1 = 14.0, top = 1.8, climb = false}]


func screen_y(z: float) -> float:
	# Follow after 12 m, then stop panning so the collar stays in view.
	var scroll := clampf(altitude - 12.0, 0.0, float(world.dock_height) - 44.0)
	return 288.0 + (scroll - z) * RocketView.PX


func launch() -> void:
	if not launched:
		launched = true
		engine_on = true


## An unpiloted run still needs ignition for the base class to advance time.
func run_to_end() -> Dictionary:
	launch()
	return super.run_to_end()


func cut_engine() -> void:
	if engine_on and not done:
		engine_on = false
		cut_ready = false
		_cut_at = t


func time_scale() -> float:
	# Give the pilot time to read the cutoff cue without changing the physics.
	var dock := float(world.dock_height)
	var approach := smoothstep(dock - 18.0, dock - 2.0, coast_apex)
	if _cut_at >= 0:
		approach *= 1.0 - smoothstep(0.0, 0.5, t - _cut_at)
	return lerpf(0.68, 0.30, approach)


func density() -> float:
	for i in range(world.layers.size() - 1, -1, -1):
		if altitude >= float(world.layers[i].height):
			return float(world.layers[i].density)
	return 0.0


func thrust() -> float:
	return float(p.flow) * float(p.exhaust)


func weight() -> float:
	return (float(p.dry_mass) + fuel) * float(world.gravity)


func step() -> void:
	if not launched or done:
		return
	steps += 1
	t += DT
	if steps == 1 and thrust() <= weight():
		_end("heavy", {"thrust": "%.0f" % thrust(), "weight": "%.0f" % weight()})
		return
	# Trim jets have a separate supply. Releasing the rudder damps sideways drift.
	var rate := SIDE_BRAKE if is_zero_approx(steer) else SIDE_ACCEL
	vx = move_toward(vx, steer * SIDE_SPEED, rate * DT)
	x += vx * DT
	var burn := minf(fuel, float(p.flow) * DT) if engine_on else 0.0
	var mass := float(p.dry_mass) + fuel - burn * 0.5
	var lift := (burn / DT) * float(p.exhaust)
	var drag := 0.5 * density() * float(p.nose) * float(world.area) * speed * absf(speed)
	var acceleration := (lift - drag) / mass - float(world.gravity)
	altitude += (speed + 0.5 * acceleration * DT) * DT
	speed += acceleration * DT
	fuel -= burn
	if fuel <= 0.0:
		cut_engine()
	if speed <= 0.0:
		altitude = maxf(0.0, altitude)
		speed = 0.0
		var advice := "Выключай двигатель позже." if fuel > 0 else "Бак пуст. Добавь топлива или уменьши сопротивление носа."
		_end("short", {"height": "%.1f" % altitude, "advice": advice})
		return
	_check_course()
	if not done and engine_on:
		coast_apex = _coast_top(altitude, speed)
		var dock := float(world.dock_height)
		# A small margin keeps the cue inside the window at discrete frame rates.
		cut_ready = coast_apex >= dock + 0.2 and coast_apex <= _coast_top(dock, world.dock_speed) - 0.2


## A prediction for the instruments only. After cutoff, mass is constant and
## d(v²)/dh = -2g - k v². Integrate through each remaining layer up to v = 0.
func _coast_top(height: float, velocity: float) -> float:
	var squared := velocity * velocity
	var layers: Array = world.layers
	for i in layers.size():
		var boundary := float(layers[i + 1].height) if i + 1 < layers.size() else INF
		if height >= boundary:
			continue
		var k := float(layers[i].density) * float(p.nose) * float(world.area) / (float(p.dry_mass) + fuel)
		var g2 := 2.0 * float(world.gravity)
		var climb := log(1.0 + squared * k / g2) / k if k > 0 else squared / g2
		if height + climb <= boundary:
			return height + climb
		var distance := boundary - height
		if k > 0:
			squared = (squared + g2 / k) * exp(-k * distance) - g2 / k
		else:
			squared -= g2 * distance
		height = boundary
	return height


func _check_course() -> void:
	if absf(x) + HALF_WIDTH > float(world.shaft_half_width):
		_end("wall", {"height": "%.1f" % altitude})
		return
	if gate_index < world.gates.size():
		var gate: Dictionary = world.gates[gate_index]
		var dz := altitude - float(gate.height)
		if dz > HALF_HEIGHT + GATE_HALF_HEIGHT:
			gate_index += 1
		elif dz >= -HALF_HEIGHT - GATE_HALF_HEIGHT and absf(x - float(gate.x)) + HALF_WIDTH > float(gate.half_gap):
			_end("gate", {"gate": gate_index + 1, "side": "влево" if x > float(gate.x) else "вправо",
				"offset": "%.1f" % absf(x - gate.x), "allowed": "%.1f" % (gate.half_gap - HALF_WIDTH)})
			return
	if altitude >= float(world.dock_height):
		altitude = float(world.dock_height)
		if absf(x) + HALF_WIDTH > float(world.dock_half_width):
			_end("miss", {"offset": "%.1f" % absf(x), "allowed": "%.1f" % (world.dock_half_width - HALF_WIDTH)})
		elif speed > float(world.dock_speed):
			_end("fast", {"speed": "%.1f" % speed})
		else:
			_end("docked", {"speed": "%.1f" % speed})


func _end(code: String, details := {}) -> void:
	cut_engine()
	finish(code == "docked", code)
	outcome.details = details


func draw(view, _running: bool) -> void:
	if not launched and view.is_wide():
		var ground: float = view.m2p(Vector2.ZERO).y
		view.tile_x("yard-walkway", 0, view.area.end.x, ground)
		view.draw_set_transform(Vector2(view.area.end.x - 640, 0))
		RocketView._station(view, 144, roundi(ground))
		view.draw_set_transform(view.m2p(Vector2(6, 0)) - Vector2(0, 20))
		RocketView._shuttle(view, self)
		view.draw_set_transform(Vector2.ZERO)
		return
	RocketView.draw(view, self)


func draw_captions(layer: Node2D, view) -> void:
	if not launched and view.is_wide():
		_caption(layer, view, feet() + Vector2(-0.82, 1.27), "E  СТАРТ", RocketView.CYAN)
		layer.draw_set_transform(Vector2((view.area.end.x - 640) * 2, 0))
		Instruments.draw(layer, self)
		layer.draw_set_transform(Vector2.ZERO)
		return
	RocketView.draw_captions(layer, view, self)
	Instruments.draw(layer, self)
