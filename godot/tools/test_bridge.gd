extends "res://tools/console_playtest.gd"
## Godot --headless --path godot --fixed-fps 60 --script res://tools/test_bridge.gd -- --level=bridge_03

var level: Dictionary
var state: Dictionary


func _run() -> void:
	var index := -1
	for i in main.levels.size():
		if main.levels[i].id == "bridge_03":
			index = i
			break
	_check(index >= 0, "bridge_03 is available")
	if index < 0:
		_finish("BRIDGE")
		return
	var standalone := "--level=bridge_03" in OS.get_cmdline_user_args()
	if standalone:
		_check(main.index == index, "direct launch opens Breaking Point")
	else:
		main._open_level(index)
	level = main.levels[index]
	state = main.get_script().State
	var defaults: Dictionary = main.params.duplicate()
	_check_grid(defaults)
	var editable: Array = []
	for row in main._rows:
		if row.slider.editable:
			editable.append(row.id)
			row.slider.value = defaults[row.id] + row.slider.step
			_check(row.value_label.text.contains(".25"), "quarter metres display exactly on " + row.id)
			row.slider.value = defaults[row.id]
	editable.sort()
	_check(editable == ["anchor_left", "anchor_right"], "only the two anchors are movable")
	_key(KEY_E)
	_check(main.state == state.EDIT, "the bridge must be armed at the console")
	var fell := await _walk(KEY_RIGHT, func(): return main.hero.y_m < -0.8, 150)
	var safe := await _wait_until(func(): return main.hero.mode == "ground", 120)
	_check(fell and safe and main.hero.x_m < level.world.route.gaps[0][0] and main.fails == 0, "pit returns Leo to safe ground without a puzzle failure")
	_key(KEY_R)
	if not await _reach_puzzle():
		_finish("BRIDGE")
		return
	var edge := float(level.world.deck.x0)
	await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m >= edge - 0.6, 180)
	_send(KEY_SPACE, true)
	var crossed := await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m > edge, 180)
	_send(KEY_SPACE, false)
	_check(not crossed, "cannot run or jump onto the unarmed platform")
	var returned := await _walk(KEY_LEFT, func() -> bool: return main._at_throw_spot())
	_check(returned, "walk back to the console")
	_key(KEY_E)
	_check(main.state == state.TRAVERSE, "E arms the bridge")
	_key(KEY_E)
	_check(main.state == state.EDIT, "E reopens the console before crossing")
	await _snap(defaults, "right", 700)
	_check(not main._ui.result.text.contains("Подсказка:"), "no hint after one break")
	await _snap({"anchor_left": 5.0, "anchor_right": 12.0}, "left", 950)
	_check(main._ui.result.text.contains("Подсказка:"), "hint on the second break")
	await _snap(defaults, "right", 700)
	_check(main.fails == 3 and main._ui.result.text.contains("Подсказка:"), "hint appears after three breaks")

	for solution in level.solutions:
		if main.state != state.RESULT:
			_key(KEY_R)
			await _reach_puzzle()
		_arm(solution)
		var boarded := await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m > edge + 0.5, 240)
		_check(boarded and main.state == state.TRAVERSE, "Leo boards the suspended platform")
		if not boarded:
			continue
		_check(_balanced(main.sim, 125.0), "the cables carry the combined 125 kg")
		_send(KEY_SPACE, true)
		var airborne := await _wait_until(func() -> bool: return main.hero.mode == "air", 12)
		_check(airborne, "jump while crossing")
		_check(_balanced(main.sim, 60.0), "the platform unloads while Leo is airborne")
		_send(KEY_SPACE, false)
		var landed := await _wait_until(func() -> bool: return main.hero.mode == "ground", 90)
		_check(landed and main.state == state.TRAVERSE, "land back on the deck")
		_check(_balanced(main.sim, 125.0), "landing restores the full load")
		var solved := await _walk(KEY_RIGHT, func() -> bool: return main.state == state.SOLVED, 360)
		_check(solved and main.hero.x_m >= float(level.world.deck.x1), "cross to the right bank to unlock the gate")
		if not solved:
			continue
		_check(_balanced(main.sim, 60.0), "stepping onto the far bank unloads the platform")
		var opened := await _wait_until(func() -> bool: return is_zero_approx(main.shown_wall), 360)
		_check(opened, "gate opens after a successful crossing")
		var finished := await _walk(KEY_RIGHT, func() -> bool: return main.level_finished or main.index != index)
		if standalone:
			_check(finished and main.level_finished, "walk to the standalone exit")
		else:
			_check(finished and main.levels[main.index].id == "resistance_04", "the exit leads to Resistance Coefficient")
			main._open_level(index)
	_key(KEY_R)
	_check(main.state == state.EDIT and main.params == defaults and main.fails == 0 and is_nan(main.shown_wall)
		and is_equal_approx(main.hero.x_m, float(level.world.spawn_x)), "reset restores entry, anchors and gate")
	await _finish_route("BRIDGE")


func _arm(settings: Dictionary) -> void:
	for row in main._rows:
		if row.slider.editable:
			row.slider.value = float(settings[row.id])
	_key(KEY_E)
	_check(main.state == state.TRAVERSE, "anchors support the unloaded platform")
	_check(_balanced(main.sim, 60.0), "the cables carry only the 60 kg deck before Leo steps on")


func _snap(settings: Dictionary, side: String, limit: int) -> void:
	_arm(settings)
	var failed := await _walk(KEY_RIGHT, func() -> bool: return main.state == state.RESULT, 360)
	_check(failed and main.sim.outcome.get("code") == side and is_nan(main.shown_wall),
		"the %s cable breaks under Leo's weight and the gate stays shut" % side)
	_check(main._ui.result.text.contains(str(limit)) and main._ui.result.text.contains("Н"),
		"the failure reports the %d N cable limit" % limit)
	_check(main._at_throw_spot(), "retry from the console after a break")


func _balanced(sim, mass: float) -> bool:
	var left: Vector2 = (sim.left_anchor - sim.eye).normalized() * sim.left_force
	var right: Vector2 = (sim.right_anchor - sim.eye).normalized() * sim.right_force
	var weight := Vector2(0, -mass * 9.8)
	return is_equal_approx(float(sim.load_kg), mass) and (left + right + weight).length() < 0.01


func _check_grid(defaults: Dictionary) -> void:
	var sample = main.LevelData.make_sim(level)
	var settings := defaults.duplicate()
	var anchors := {}
	for row in main._rows:
		if row.slider.editable:
			anchors[row.id] = row.slider
	var wins := 0
	var total := 0
	for left in _positions(anchors.anchor_left):
		for right in _positions(anchors.anchor_right):
			settings.anchor_left = left
			settings.anchor_right = right
			sample.setup(level, settings)
			var safe_empty: bool = sample.left_force <= 950 and sample.right_force <= 700
			if not safe_empty or not _balanced(sample, 60.0):
				_check(false, "empty deck equilibrium at anchors %s, %s" % [left, right])
				return
			sample.armed = true
			sample.update_crossing(sample.eye.x, true)
			var safe_loaded: bool = sample.left_force <= 950 and sample.right_force <= 700
			if not _balanced(sample, 125.0) or sample.done == safe_loaded:
				_check(false, "loaded deck equilibrium and limits at anchors %s, %s" % [left, right])
				return
			sample.update_crossing(level.world.deck.x1, true)
			if not sample.done or sample.outcome.win != safe_loaded:
				_check(false, "crossing result at anchors %s, %s" % [left, right])
				return
			total += 1
			if sample.outcome.win:
				wins += 1
	var rate := 100.0 * wins / total
	_check(rate >= 2.0 and rate <= 15.0, "balanced cables on all settings, %d/%d safe crossings (%.2f%%)" % [wins, total, rate])


func _positions(slider: Range) -> Array:
	var values := []
	var intervals := roundi((slider.max_value - slider.min_value) / slider.step)
	for i in intervals + 1:
		values.append(slider.min_value + i * slider.step)
	return values
