extends "res://tools/console_playtest.gd"
## Godot --headless --path godot --fixed-fps 60 --script res://tools/test_gravity_climb.gd -- --level=gravity_06

var level: Dictionary
var state: Dictionary


func _run() -> void:
	var level_index := -1
	for i in main.levels.size():
		if main.levels[i].id == "gravity_06":
			level_index = i
			break
	_check(level_index >= 0, "gravity_06 is available")
	if level_index < 0:
		_finish("GRAVITY CLIMB")
		return
	if "--level=gravity_06" in OS.get_cmdline_user_args():
		_check(main.index == level_index, "direct launch opens level 6")
	main._open_level(level_index)
	level = main.levels[level_index]
	state = main.get_script().State
	var editable: Array = []
	for row in main._rows:
		if row.slider.editable:
			editable.append(row.id)
	editable.sort()
	_check(editable == ["g_drop", "g_jump"], "the jump and drop gravity sliders are editable")
	_key(KEY_E)
	_check(main.state == state.EDIT, "walk to the console before arming the fields")
	await _arm({})
	_key(KEY_E)
	_check(main.state == state.EDIT, "the ground console can return to configuration")
	_key(KEY_E)
	await _approach_gantry()
	_key(KEY_E)
	_check(main.state == state.TRAVERSE and not main.sim.done, "the block stays suspended below the gantry")

	# A full jump at the default settings must land back on the floor.
	_send(KEY_RIGHT, true)
	_send(KEY_SPACE, true)
	await _wait_until(func() -> bool: return main.hero.mode == "air", 12)
	var peak := 0.0
	for frame in 240:
		peak = maxf(peak, main.hero.y_m)
		if main.hero.mode == "ground":
			break
		await physics_frame
	_send(KEY_SPACE, false)
	_send(KEY_RIGHT, false)
	_check(peak > 0.0 and peak < float(level.world.gantry.h) and main.hero.y_m < 0.05,
		"the default gravity jump falls short of the release platform")

	_key(KEY_R)
	await _arm({"g_jump": 2.5, "g_drop": 16.0})
	if await _reach_release():
		_key(KEY_E)
		_check(main.state == state.RUNNING, "E starts the fall at the upper switch")
		var weak := await _wait_until(func() -> bool: return main.state == state.RESULT, 300)
		_check(weak and main.sim.outcome.get("code") == "weak_impact" and is_nan(main.shown_wall),
			"a 4400 J impact leaves the gate shut")
		_check(not main._ui.result.text.contains("Подсказка:"), "only one weak impact")
		_check(main._ui.result.text.contains("4400") and main._ui.result.text.contains("4500"),
			"the result compares the impact energy and the lock requirement")

	await _arm({"g_jump": 2.5, "g_drop": 16.0})
	if await _reach_release():
		_key(KEY_E)
		await _wait_until(func(): return main.state == state.RESULT, 300)
		_check(main._ui.result.text.contains("Подсказка:"), "second weak impact gives hint")
	for solution in level.solutions:
		if main.state != state.RESULT:
			_key(KEY_R)
		await _arm(solution)
		if not await _reach_release():
			continue
		_key(KEY_E)
		var solved := await _wait_until(func() -> bool: return main.state == state.SOLVED, 300)
		_check(solved and main.sim.outcome.get("win", false), "release with g_jump=%s, g_drop=%s breaks the lock" % [
			solution.g_jump, solution.g_drop])
		if solved:
			var finished := await _walk(KEY_RIGHT, func() -> bool: return main.level_finished or main.index != level_index)
			if main._standalone:
				_check(finished and main.hero.x_m > float(level.world.exit_x), "walk through the gate to finish")
				_check(is_equal_approx(main.hero.gravity_mps2, float(solution.g_drop)),
					"the shaft's field also acts on Leo after crossing the boundary")
			else:
				_check(finished and main.levels[main.index].id == "orbit_07", "the lift leads to Closed Orbit")
				main._open_level(level_index)
	_key(KEY_R)
	_check(not main.level_finished and main.state == state.EDIT and is_nan(main.shown_wall)
		and is_equal_approx(main.hero.x_m, float(level.world.spawn_x)), "reset restores the player and gate")
	await _finish_route("GRAVITY CLIMB")


func _arm(settings: Dictionary) -> void:
	var direction := KEY_LEFT if main.hero.x_m > float(level.world.console_x) else KEY_RIGHT
	var reached := false
	if main.view.practice.phase != main.Practice.Phase.OPEN:
		reached = await _reach_puzzle()
	else:
		reached = await _walk(direction, func() -> bool: return main._at_throw_spot())
	_check(reached, "walk to the ground console")
	for row in main._rows:
		if row.slider.editable and settings.has(row.id):
			row.slider.value = float(settings[row.id])
	_key(KEY_E)
	_check(main.state == state.TRAVERSE, "the console arms the fields and gives Leo control")


func _approach_gantry() -> void:
	var approach_x: float = float(level.world.gantry.x0) - main.hero.HALF_W - 0.03
	var reached := await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m >= approach_x)
	_check(reached, "reach the foot of the release platform")


func _reach_release() -> bool:
	await _approach_gantry()
	_send(KEY_SPACE, true)
	# Stop steering before the switch to allow for sideways momentum in low gravity.
	var brake_x := float(level.world.gantry.release_x) - 0.65
	var crossed := await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m >= brake_x, 600)
	_send(KEY_SPACE, false)
	var landed := await _wait_until(func() -> bool: return main.hero.on == "gantry", 420)
	if not crossed or not landed:
		_check(false, "jump onto the release platform")
		return false
	var at_switch := await _wait_until(func() -> bool:
		return main.sim.at_release(main.hero.x_m, main.hero.y_m, main.hero.on), 60)
	_check(at_switch, "Leo lands within reach of the upper release switch")
	return at_switch
