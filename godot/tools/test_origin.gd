extends "res://tools/console_playtest.gd"
## Input-only playthrough. Run with --level=origin_01 for a standalone replay.

var stage: Dictionary
var level: Dictionary


func _configure(settings: Dictionary) -> void:
	for row in main._rows:
		row.slider.value = settings[row.id]


func _at_console() -> void:
	var there := await _walk(KEY_RIGHT, func(): return main._at_throw_spot(), 120)
	_check(there, "reach console on foot")


func _mount() -> void:
	var reached := await _walk(KEY_RIGHT, func(): return main.hero.x_m >= -0.25, 150)
	_check(reached, "reach ladder base")
	_send(KEY_UP, true)
	var caught := await _wait_until(func(): return main.hero.mode == "climb", 20)
	_check(caught, "grip ladder")


func _run() -> void:
	stage = main.get_script().State
	level = main.levels[main.index]
	_check(level.id == "origin_01", "opens on Origin Point")
	if level.id != "origin_01":
		_finish("ORIGIN")
		return
	var hero = main.hero
	var defaults: Dictionary = main.params.duplicate()
	_check_grid()
	_key(KEY_E)
	_check(not main.sim.built and main.state == stage.EDIT, "remote build rejected")
	_send(KEY_UP, true)
	var bypass := await _walk(KEY_RIGHT, func(): return hero.x_m >= level.world.cliff, 280)
	_send(KEY_UP, false)
	_check(not bypass and main.state == stage.EDIT, "jumping and climbing cannot bypass the bare cliff")
	_key(KEY_R)
	await _at_console()
	for code in ["base", "cliff", "height", "short", "over"]:
		var attempt: Dictionary = level.solutions[0].duplicate()
		var change: Dictionary = {"base":{"ladder_y":1}, "cliff":{"ladder_x":1}, "height":{"bridge_y":4},
			"short":{"bridge_x":5}, "over":{"bridge_x":7}}
		attempt.merge(change[code], true)
		_configure(attempt)
		_key(KEY_E)
		_check(main.state == stage.RESULT and main.sim.outcome.code == code and not main.sim.built,
			"reject " + code)
		_check(not main._ui.result.text.contains("{") and main._ui.result.text.contains("Подсказка:") == (main.fails >= 3), "feedback and hint timing")
	_configure(level.solutions[0])
	_key(KEY_E)
	_key(KEY_E)
	_check(main.state == stage.EDIT and not main.sim.built, "unlock and edit at console")
	_key(KEY_E)
	await _mount()
	await _wait_until(func(): return hero.y_m > 2.4, 180)
	_send(KEY_UP, false)
	_check(is_equal_approx(hero.x_m, hero.y_m * 0.8) and hero.animation == "climb", "climb follows the vector")
	await _walk(KEY_DOWN, func(): return hero.mode == "ground", 180)
	_check(hero.y_m == 0 and hero.mode == "ground", "climb back down")
	await _mount()
	await _wait_until(func(): return hero.y_m > 3, 200)
	_send(KEY_UP, false)
	_key(KEY_SPACE)
	var dropped := await _wait_until(func(): return hero.mode == "ground", 100)
	_check(dropped and hero.y_m == 0, "release ladder and land")
	await _walk(KEY_LEFT, func(): return hero.x_m < -0.6, 150)
	await _mount()
	_key(KEY_R)
	_send(KEY_UP, false)
	_check(main.params == defaults and main.fails == 0 and not main.sim.built and hero.mode == "ground"
		and hero.x_m == level.world.spawn_x, "reset mid-climb")
	var direct := "--level=origin_01" in OS.get_cmdline_user_args()
	for settings in level.solutions:
		_key(KEY_R)
		await _at_console()
		_configure(settings)
		_key(KEY_E)
		_check(main.state == stage.TRAVERSE and not main.sim.done, "placement alone never wins")
		await _mount()
		var up := await _wait_until(func(): return hero.on == "cliff", 300)
		_send(KEY_UP, false)
		_check(up and hero.y_m == 5, "stand on summit")
		var on_bridge := await _walk(KEY_RIGHT, func(): return hero.x_m >= 9, 200)
		_check(on_bridge and hero.on == "plank" and absf(hero.y_m - (5 - (hero.x_m - settings.bridge_x) / 6)) < 0.001,
			"bridge supports feet at the interpolated height")
		var back := await _walk(KEY_LEFT, func(): return hero.on == "cliff", 180)
		_check(back and hero.y_m == 5 and not main.sim.done, "walk uphill back to cliff")
		await _walk(KEY_RIGHT, func(): return hero.on == "plank" and hero.vx > 0, 90)
		_send(KEY_SPACE, true)
		await _walk(KEY_RIGHT, func(): return hero.mode == "air", 12)
		var landed := await _walk(KEY_RIGHT, func(): return hero.mode == "ground", 100)
		_send(KEY_SPACE, false)
		_check(landed and hero.on == "plank" and main.state == stage.TRAVERSE, "jump lands on slope without skipping the crossing")
		var won := await _walk(KEY_RIGHT, func(): return main.state == stage.SOLVED, 280)
		_check(won and hero.on == "bank" and hero.y_m == 4, "only reaching the bank solves the level")
	var exited := await _walk(KEY_RIGHT, func(): return main.level_finished or main.index != 0, 240)
	_check(exited and (main.level_finished if direct else main.levels[main.index].id == "freight_02"), "exit and progression")
	if not direct and exited and main.levels[main.index].id == "freight_02":
		_check(main.progress.reached_id == "freight_02", "first crossing saves Level 2")
		await _at_console()
		_configure(main.levels[main.index].solutions[0])
		_key(KEY_E)
		var landed := await _wait_until(func(): return main.state == stage.SOLVED)
		_check(landed and main.sim.aboard, "land on freight cart after Origin Point")
		_key(KEY_E)
		var advanced := await _wait_until(func(): return main.levels[main.index].id == "bridge_03")
		_check(advanced and main.progress.reached_id == "bridge_03", "continuous campaign 1 -> 2 -> 3")
	_finish("ORIGIN")


func _check_grid() -> void:
	var sample = main.LevelData.make_sim(level)
	var correct := true
	var count := 0
	for x in [-1, -0.5, 0, 0.5, 1]:
		for y in range(3):
			for bx in [5, 5.5, 6, 6.5, 7]:
				for by in range(3, 7):
					sample.setup(level, {ladder_x=x, ladder_y=y, bridge_x=bx, bridge_y=by})
					sample.place()
					var expected: bool = x == 0 and y == 0 and bx in [6, 6.5] and by == 5
					correct = correct and sample.built == expected and not sample.outcome.get("win", false)
					if sample.built:
						count += 1
						sample.contact("bank")
						correct = correct and not sample.done
	_check(correct and count == 2, "300 placements, two routes, no victory from placement or bank alone")
