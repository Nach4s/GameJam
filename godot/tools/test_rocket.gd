extends "res://tools/console_playtest.gd"
## Godot --headless --path godot --fixed-fps 60 --script res://tools/test_rocket.gd -- --level=rocket_05
## Omit --level to fly the campaign route from the sorting plant to the orbital tether.

var state: Dictionary


func _run() -> void:
	state = main.get_script().State
	var standalone := "--level=rocket_05" in OS.get_cmdline_user_args()
	if not standalone:
		await _leave_plant()
	var level: Dictionary = main.levels[main.index]
	_check(level.id == "rocket_05", "direct launch opens Escape Budget" if standalone else "level 4 leads to Escape Budget")
	if level.id != "rocket_05":
		_finish("ROCKET")
		return
	_check_physics(level)
	var defaults: Dictionary = main.params.duplicate()
	var editable: Array = []
	for row in main._rows:
		if row.slider.editable:
			editable.append(row.id)
	editable.sort()
	_check(editable == ["flow", "fuel", "nose"], "only fuel, flow and fairing are adjustable")
	_key(KEY_E)
	_check(main.state == state.EDIT and not main.sim.launched, "no launch away from the console")
	await _approach()
	_key(KEY_E)
	await _failure(main.sim, "heavy")
	_check(not main._ui.result.text.contains("Подсказка:"), "no hint on first failure")

	var settings: Dictionary = level.solutions[0]
	for row in main._rows:
		if row.id == "flow":
			row.slider.value = settings.flow
	_check(main._ui.result.text.is_empty(), "changing settings clears the previous thrust warning")
	_launch(settings)
	await _failure(main.sim, "gate")
	_check(main._ui.result.text.contains("Подсказка:"), "hint on second failure")
	_launch(settings)
	await _wait_until(func() -> bool: return main.sim.altitude > 1.0, 240)
	_key(KEY_SPACE)
	await _failure(main.sim, "short")
	_check(main.fails == 3 and main._ui.result.text.contains("Подсказка:"), "third failed launch reveals the hint")
	_launch(settings)
	await _fly(false)
	await _failure(main.sim, "fast")
	_launch(settings)
	_send(KEY_A, true)
	await _failure(main.sim, "wall")
	_send(KEY_A, false)
	_launch(settings)
	await _fly(true, false)
	await _failure(main.sim, "miss")

	# The tank empties between two simulation ticks, before the first gate.
	_launch({"fuel": 16, "flow": 3.5, "nose": 1.0})
	var dry := await _wait_until(func() -> bool: return is_zero_approx(main.sim.fuel), 600)
	_check(dry and not main.sim.done and main.sim.speed > 0 and not main.sim.engine_on and not main.sim.cut_ready,
		"the last fuel burns without Space and the ship coasts with no cutoff cue")
	await _failure(main.sim, "short")

	_launch(settings)
	await _wait_until(func() -> bool: return main.sim.altitude > 1.0, 240)
	_key(KEY_N)
	var paused_at: float = main.sim.t
	_key(KEY_SPACE)
	for frame in 6:
		await physics_frame
	_check(main._ui.journal.visible and main.sim.t == paused_at and main.sim.engine_on,
		"notes suspend flight and block accidental cutoff")
	_key(KEY_N)
	_key(KEY_R)
	_check(main.state == state.EDIT and main.hero.visible and not main.sim.launched and main.fails == 0
		and main.params == defaults and is_equal_approx(main.hero.x_m, float(level.world.spawn_x)),
		"R during ascent restores the launch pad, crew and original settings")

	for solution in level.solutions:
		if main.state != state.EDIT:
			_key(KEY_R)
		await _approach()
		_launch(solution)
		await _fly(true)
		_check(main.state == state.SOLVED and main.sim.outcome.get("win", false)
			and is_equal_approx(main.sim.altitude, float(level.world.dock_height))
			and main.sim.speed <= float(level.world.dock_speed),
			"soft docking with fuel %s, flow %s, nose %s (%s)" % [
				solution.fuel, solution.flow, solution.nose, main.sim.outcome.get("code", "timeout")])
	if standalone:
		_check(main.level_finished, "direct play finishes at the dock")
		_key(KEY_R)
		_check(not main.level_finished and main.hero.visible and main.state == state.EDIT, "R replays the completed flight")
	else:
		_key(KEY_E)
		_check(main.levels[main.index].id == "gravity_06" and main.hero.visible and main.state == state.EDIT,
			"E at the dock brings Leo to level 6 on foot")
	await _finish_route("ROCKET")


func _check_physics(level: Dictionary) -> void:
	var ship = main.LevelData.make_sim(level)
	ship.setup(level, main.LevelData.start_params(level))
	_check(ship.run_to_end().code == "heavy", "an offline run starts and rejects the defaults")
	var settings: Dictionary = level.solutions[0].duplicate()
	var speeds := []
	for nose in [0.2, 1.0]:
		settings.nose = nose
		ship.setup(level, settings)
		ship.launch()
		ship.step()
		var accel: float = settings.flow * settings.exhaust / (settings.dry_mass + settings.fuel) - level.world.gravity
		_check(absf(ship.speed / ship.DT - accel) < 0.01, "initial acceleration follows thrust and total mass")
		for tick in range(1, roundi(1.0 / ship.DT)):
			ship.step()
		_check(is_equal_approx(ship.fuel, settings.fuel - settings.flow), "one second burns the selected fuel flow")
		speeds.append(ship.speed)
	_check(speeds[0] > speeds[1], "a lower nose Cd reduces drag")


func _leave_plant() -> void:
	var plant: int = main._level_index("resistance_04")
	if plant < 0:
		_check(false, "level 4 is available")
		return
	main._open_level(plant)
	await _approach()
	_launch(main.levels[plant].solutions[0])
	var opened := await _wait_until(func() -> bool: return main.state == state.SOLVED and is_zero_approx(main.shown_wall))
	_check(opened, "open the sorting plant exit")
	await _walk(KEY_RIGHT, func() -> bool: return main.index != plant)


func _approach() -> void:
	var reached := await _reach_puzzle()
	_check(reached, "Leo reaches the console")


func _launch(values: Dictionary) -> void:
	for row in main._rows:
		if row.slider.editable:
			row.slider.value = float(values[row.id])
	_key(KEY_E)
	_check(main.state == state.RUNNING, "E starts the run")


func _failure(flight, expected: String) -> void:
	var ended := await _wait_until(func() -> bool: return main.state == state.RESULT)
	var actual: String = flight.outcome.get("code", "timeout")
	_check(ended and actual == expected, "expected %s, got %s" % [expected, actual])
	var retry := await _wait_until(func() -> bool: return main.hero.visible and main._at_throw_spot(), 120)
	_check(retry and not main._ui.result.text.is_empty() and not main._ui.result.text.contains("{"),
		"the console is ready to retry and the failure is explained")


## Guide the ship through the next visible opening, then center on the dock.
## Use the same A/D and Space events a player sends. Never set any flight state.
func _fly(cut: bool, center := true) -> void:
	var ship = main.sim
	_check(ship.launched and not main.hero.visible, "control passes to the ship")
	var held := KEY_NONE
	var cue_frames := 0
	var fuel_at_cut := -1.0
	var densities := {}
	var gates: Array = ship.world.gates
	for frame in 2400:
		if main.state != state.RUNNING:
			break
		densities[ship.density()] = true
		var gate: int = ship.gate_index if center else mini(ship.gate_index, gates.size() - 1)
		var target := float(gates[gate].x) if gate < gates.size() else 0.0
		var offset: float = target - ship.x - ship.vx * 0.1
		var direction := KEY_NONE if absf(offset) < 0.5 else (KEY_A if offset < 0 else KEY_D)
		if held != direction:
			if held != KEY_NONE:
				_send(held, false)
			held = direction
			if held != KEY_NONE:
				_send(held, true)
		# Allow a human reaction time of 0.2 s at 60 frames per second.
		cue_frames = cue_frames + 1 if ship.cut_ready else 0
		if cut and cue_frames == 13:
			fuel_at_cut = ship.fuel
			_key(KEY_SPACE)
		await physics_frame
	if held != KEY_NONE:
		_send(held, false)
	_check(ship.world.layers.all(func(layer): return densities.has(layer.density)), "flight crosses every air layer")
	if cut:
		_check(fuel_at_cut > 0 and not ship.engine_on and is_equal_approx(ship.fuel, fuel_at_cut),
			"Space shuts down the engine on the cue and preserves the remaining fuel")
