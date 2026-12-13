extends "res://tools/console_playtest.gd"
## Godot --headless --path godot --fixed-fps 60 --script res://tools/test_resistance.gd

const LEVEL_ID := "resistance_04"
const FRICTION_IDS := ["mu_slope", "mu_floor", "mu_brake"]

func _set_friction(values: Array) -> void:
	for row in main._rows:
		var index := FRICTION_IDS.find(row.id)
		if index >= 0:
			row.slider.value = values[index]


func _run() -> void:
	main.save_path = save_path
	var level_index := -1
	for index in main.levels.size():
		if main.levels[index].get("id") == LEVEL_ID:
			level_index = index
			break
	_check(level_index >= 0, "Resistance Coefficient is in the project level list")
	if level_index < 0:
		_finish("RESISTANCE")
		return
	main._open_level(level_index)
	var level: Dictionary = main.levels[level_index]
	var state: Dictionary = main.get_script().State
	var spawn_x: float = main.hero.x_m
	_check(main.view.is_wide(), "wide factory")
	var gate_x: float = float(level.world.wall.x)
	var start_params: Dictionary = main.params.duplicate()
	var editable: Array = []
	for row in main._rows:
		if row.slider.editable:
			editable.append(row.id)
	editable.sort()
	_check(editable == ["mu_brake", "mu_floor", "mu_slope"], "only the three friction values are editable")
	_check(main.state == state.EDIT and not main.view.running and not main.view.hide_body, "the crate is visible in the preview")
	_key(KEY_E)
	_check(main.state == state.EDIT and not main._ui.result.text.is_empty(), "E away from the console is refused with feedback")
	var reached_console := await _reach_puzzle()
	_check(reached_console, "player can walk to the console")
	var tray_up := await _wait_until(func() -> bool: return is_equal_approx(main._ui.tray.position.y, main.TRAY_UP), 60)
	_check(tray_up, "the parameter tray opens at the console")

	var scenarios := [
		["stuck", [0.85, 0.35, 0.45]],
		["slope_stop", [0.70, 0.35, 0.45]],
		["floor_stop", [0.45, 0.35, 0.45]],
		["brake_short", [0.25, 0.20, 0.80]],
		["overshoot", [0.10, 0.10, 0.15]],
	]
	var messages := {}
	for scenario in scenarios:
		var code: String = scenario[0]
		_set_friction(scenario[1])
		_key(KEY_E)
		_check(main.state == state.RUNNING and main.hero.mode != "throw", "%s: E runs the pusher without a throw" % code)
		var ended := await _wait_until(func() -> bool: return main.state == state.RESULT)
		_check(ended and main.sim.outcome.get("code") == code, "%s: the run reports the expected outcome" % code)
		messages[main._ui.result.text] = true
		_check(not main._ui.result.text.contains("{"), "all failure values are filled in")
		if code != "stuck":
			_check(main._ui.result.text.contains(main.sim.outcome.details.distance), "measured miss shown in metres")
		_check(main._ui.result.text.contains("Подсказка:") == (main.fails >= 2), "hint starts on the second attempt")
	_check(messages.size() == scenarios.size() and not messages.has(""), "each failure explains a different cause")

	var reached_gate := await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m >= gate_x - 0.25)
	_check(reached_gate, "player can reach the closed gate")
	var passed_closed_gate := await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m > gate_x, 45)
	_check(not passed_closed_gate, "the closed gate blocks the player after failed attempts")
	_key(KEY_R)
	_check(main.state == state.EDIT and not main.view.running and main.fails == 0 and main.params == start_params, "R restores the initial preview and resets attempts and parameters")
	_check(is_equal_approx(main.hero.x_m, spawn_x), "R returns the player to the entry")
	reached_console = await _reach_puzzle()
	_check(reached_console, "the console can be used again after a reset")
	_set_friction([0.20, 0.20, 0.40])
	_key(KEY_E)
	var solved := await _wait_until(func() -> bool: return main.state == state.SOLVED)
	_check(solved and main.sim.outcome.get("win", false) and not main._ui.note_layer.visible, "the crate stops on the plate and opens the exit")
	var gate_open := await _wait_until(func() -> bool: return is_zero_approx(main.shown_wall), 240)
	_check(gate_open, "the gate opens all the way to floor level")
	var advanced := await _walk(KEY_RIGHT, func() -> bool: return main.level_finished if main._standalone else main.index != level_index)
	_check(advanced and (main._standalone or main.levels[main.index].id == "rocket_05"), "reach the exit or advance to the launch shaft")
	await _finish_route("RESISTANCE")
