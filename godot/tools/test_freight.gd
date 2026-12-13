extends "res://tools/console_playtest.gd"
## Run without --level for the campaign handoff or with --level=freight_02 for replay.
const Freight := preload("res://scripts/sims/freight.gd")
var level: Dictionary
var state: Dictionary


func _grid() -> void:
	var counts := {}
	var valid := true
	var s := Freight.new()
	var params: Dictionary = main.params.duplicate()
	for i in 17:
		for j in 25:
			var v := 1.0 + i * 0.5
			var a := j * 0.25
			params.v0 = v
			params.accel = a
			s.setup(level, params)
			var time := s.rail_time
			var speed := v + a * time
			valid = valid and is_equal_approx(v * time + a * time * time / 2, 12.0)
			valid = valid and is_equal_approx(s.horizontal(s.gate_time), 18.0)
			var dx := 12 + 1.2 * speed - (8.5 + 5 * (time + 1.2))
			var expected := "aboard"
			if a * a * time > 24:
				expected = "heat"
			elif speed < 5:
				expected = "slow"
			elif time + 6 / speed > 3:
				expected = "late"
			elif absf(dx) > 1.35:
				expected = "miss"
			var result := s.run_to_end()
			counts[result.code] = counts.get(result.code, 0) + 1
			valid = valid and result.code == expected and result.win == (expected == "aboard")
			if expected == "heat":
				valid = valid and is_equal_approx(s.heat(s.t), 1.0) and s.pos.x < 12
			elif expected == "late":
				valid = valid and is_equal_approx(s.pos.x, 18.0)
			else:
				valid = valid and is_equal_approx(s.pos.y, -2.4)
			if v == 6 and a == 0:
				_check(s.gate_time == 3 and result.code == "miss", "exact deadline is open")
			if v == 5 and a == 4:
				_check(s.heat(time) == 1 and result.code == "miss", "exact thermal limit is safe")
	_check(valid and counts.size() == 5 and counts.get("aboard") == 47, "425 settings: " + str(counts))


func _set_values(v: float, a: float) -> void:
	for r in main._rows:
		if not r.locked:
			r.slider.value = v if r.id == "v0" else a


func _run() -> void:
	state = main.get_script().State
	var index: int = main._level_index("freight_02")
	if not main._standalone and index >= 0:
		main._open_level(index)
	_check(index >= 0 and main.index == index, "opens Freight Velocity")
	if index < 0 or main.index != index:
		_finish("FREIGHT")
		return
	level = main.levels[index]
	_grid()
	_key(KEY_E)
	_check(main.state == state.EDIT, "cannot launch away from the console")
	_send(KEY_RIGHT, true)
	for i in 120:
		if i % 30 == 0:
			_key(KEY_SPACE)
		await physics_frame
	_send(KEY_RIGHT, false)
	_check(main.hero.x_m < 0.8 and main.state == state.EDIT, "no walking or jumping past the start")
	await _wait_until(func(): return main._at_throw_spot())
	for sample in [[4, 1, "late"], [2, 0, "slow"], [2, 6, "heat"], [9, 2, "miss"], [6, 0, "miss"]]:
		if main.fails > 0:
			_set_values(sample[0], sample[1])
		_key(KEY_E)
		var attempt = main.sim
		await _wait_until(func(): return attempt.done)
		_check(attempt.outcome.get("code") == sample[2] and not main._ui.result.text.is_empty(), "feedback: " + sample[2])
		_check(main._ui.result.text.contains("Подсказка") == (main.fails >= 3), "hint threshold")
		_key(KEY_E)
		_check(main.sim == attempt, "no restart during impact")
		await _wait_until(func(): return not main.view.running)
		_check(main._at_throw_spot() and main.params.v0 == sample[0] and main.params.accel == sample[1], "retry at console")
	_set_values(5, 2.5)
	_key(KEY_E)
	await _wait_until(func(): return main.sim.airborne)
	_key(KEY_N)
	var paused: float = main.sim.t
	for i in 10:
		await physics_frame
	_check(main.sim.t == paused, "journal pauses flight")
	_key(KEY_N)
	for sol in level.solutions:
		_key(KEY_R)
		_check(main.state == state.EDIT and main.fails == 0 and not main.view.running, "reset")
		await _walk(KEY_RIGHT, func(): return main._at_throw_spot())
		_set_values(sol.v0, sol.accel)
		_key(KEY_E)
		_send(KEY_LEFT, true)
		_key(KEY_SPACE)
		await _wait_until(func(): return main.sim.airborne)
		_check(main.state == state.RUNNING and main.hero.x_m >= 12 and main.hero.mode == "air", "spring takeoff")
		await _wait_until(func(): return main.sim.aboard or main.sim.done)
		_check(main.state == state.RUNNING and main.sim.aboard and main.hero.vx == 5, "contact before victory")
		await _wait_until(func(): return main.sim.done)
		_send(KEY_LEFT, false)
		var s = main.sim
		_check(main.state == state.SOLVED and is_equal_approx(main.hero.x_m, s.cart(s.t) + s.miss)
			and is_equal_approx(main.hero.y_m, -2.4), "ride to completion " + str(sol))
	if main._standalone:
		_check(main.level_finished, "standalone completion")
		_key(KEY_R)
		_check(main.index == index and not main.level_finished, "standalone replay")
	else:
		_check(main.progress.reached_id == "bridge_03", "save unlocks Level 3")
		_key(KEY_E)
		await _wait_until(func(): return main.index != index)
		_check(main.levels[main.index].id == "bridge_03" and main.hero.scale == Vector2.ONE, "campaign handoff")
	# The dummy audio driver drains on its own clock, even at fixed FPS.
	main.queue_free()
	for player in root.get_node("Sfx").get_children():
		if player is AudioStreamPlayer:
			player.stop()
	await process_frame
	OS.delay_msec(100)
	_finish("FREIGHT")
