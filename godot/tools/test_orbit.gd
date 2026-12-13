extends "res://tools/console_playtest.gd"
## --level=orbit_07 for a standalone replay. With a window and no level
## override, also check that the final cutscene hands control to the title.
const Orbit := preload("res://scripts/sims/orbit.gd")
var level: Dictionary
var state: Dictionary


func _flight(radius: float, speed: float) -> Orbit:
	var s := Orbit.new()
	s.setup(level, {"radius":radius, "speed":speed})
	s.launch()
	return s


func _physics() -> void:
	var s := _flight(10, 10)
	var h := s.ship.r.cross(s.ship.v)
	var e := s.energy()
	var error := 0.0
	for i in 3000:
		s.step()
		error = maxf(error, absf(s.ship.r.length() - 10))
	_check(not s.done and error < 0.001 and absf(s.energy() - e) < 0.002
		and absf(s.ship.r.cross(s.ship.v) - h) < 0.002, "circular orbit, energy and angular momentum")
	_check(s.missed_window and s.remaining == 2, "a missed signal spends no fuel")
	_check(s.run_to_end().code == "unused", "coasting alone does not dock")
	for row in [[10, 7, "planet"], [10, 15, "escape"], [10, 12, "lost"], [9, 9.4, "debris"], [11, 10.4, "impact"]]:
		s = _flight(row[0], row[1])
		var out := s.run_to_end()
		_check(out.code == row[2] and not out.win and level.fail.has(out.code), "%s: %s" % [row, out.code])
	s = _flight(10, 10)
	_check(s.impulse() and not s.impulse() and s.remaining == 1, "one impulse per press, cooldown")
	_check(is_equal_approx(s.ship.r.cross(s.ship.v), h + 10.0), "tangential impulse changes angular momentum by r times delta-v")
	for i in 120:
		s.step()
	_check(s.impulse() and not s.impulse() and s.remaining == 0, "cannot overspend")
	_check(not s.run_to_end().win, "two arbitrary impulses cannot force capture")
	# Independent timing, without reading the cue. Replay exact burn ticks.
	var last := Vector2.ZERO
	for i in 2:
		s = _flight(10, 10)
		while not s.done:
			if s.steps in [408, 1440]:
				s.impulse()
			s.step()
		_check(s.outcome.win and (i == 0 or last == s.ship.r), "fixed tick transfer is repeatable")
		last = s.ship.r


func _launch(settings: Dictionary) -> void:
	var reached := await _walk(KEY_RIGHT, func(): return main._at_throw_spot(), 150)
	_check(reached, "reach flight console")
	for row in main._rows:
		row.slider.value = settings[row.id]
	_key(KEY_E)
	_check(main.state == state.RUNNING and not main.hero.visible, "take control of shuttle")


func _run() -> void:
	var index: int = main._level_index("orbit_07")
	_check(index >= 0 and index == main.levels.size() - 1, "last campaign level")
	if index < 0:
		_finish("ORBIT")
		return
	if not main._standalone:
		main._open_level(index)
		main._story = DisplayServer.get_name() != "headless"
	level = main.levels[index]
	state = main.get_script().State
	_physics()
	var defaults: Dictionary = main.params.duplicate()
	_check(not _flight(defaults.radius, defaults.speed).run_to_end().win, "initial settings do not win")
	_key(KEY_E)
	_check(main.state == state.EDIT, "cannot start remotely")
	await _launch({"radius":10, "speed":7})
	var failed := await _wait_until(func(): return main.fails == 1 and not main.view.running, 300)
	_check(failed and main.hero.visible and main._at_throw_spot() and not main._ui.result.text.is_empty(), "impact, feedback and retry")
	_key(KEY_E)
	_key(KEY_SPACE)
	_check(main.sim.remaining == 2 and main.sim.early_until > main.sim.t, "early Space shows feedback without spending fuel")
	_key(KEY_N)
	var time: float = main.sim.t
	for i in 20:
		await physics_frame
	_key(KEY_SPACE)
	_check(main.sim.t == time and main.sim.remaining == 2, "journal pauses orbit and blocks impulses")
	_key(KEY_N)
	_key(KEY_R)
	_check(main.params == defaults and main.sim.t == 0 and main.sim.remaining == 2 and not main.sim.launched
		and main.hero.visible and main.fails == 0 and main.hero.x_m == level.world.spawn_x, "reset mid-flight")
	_check(defaults == level.solutions[0], "reset offers a guided route")
	for sol in level.solutions:
		_key(KEY_R)
		await _launch(sol)
		var flight = main.sim
		for burn in 2:
			await _wait_until(func(): return flight.ready_now or flight.done, 1500)
			if flight.done:
				break
			# Wait a full second before responding, including at low render rates.
			for i in 60:
				await physics_frame
			_check(flight.ready_now, "readable burn window")
			_key(KEY_SPACE)
			_key(KEY_SPACE)
			_check(flight.remaining == 1 - burn, "one impulse per cue even on a double tap")
		var inside := await _wait_until(func(): return flight.inside or main.sim != flight, 350)
		_check(inside and main.level_finished and main.hero.visible and main.state == state.SOLVED
			and flight.remaining == 0 and flight.ship.r.is_equal_approx(flight.station(flight.t))
			and flight.ship.v.is_equal_approx(flight.target_velocity(flight.station(flight.t))),
			"safe rendezvous and station entry " + str(sol))
		if not inside:
			_finish("ORBIT")
			return
		await _wait_until(func(): return not main._fading)
	if main._standalone:
		_key(KEY_R)
		_check(not main.level_finished and not main.sim.inside, "standalone replay")
	else:
		_key(KEY_E)
		if main._story:
			_check(main._cutscene != null, "final narrative begins")
			for i in 50:
				await physics_frame
			for down in [true, false]:
				var event := InputEventKey.new()
				event.physical_keycode = KEY_ESCAPE
				event.pressed = down
				root.push_input(event)
				await process_frame
		_check(await _wait_until(func(): return main._menu.visible, 240), "return to title")
	main.queue_free()
	for player in root.get_node("Sfx").get_children():
		if player is AudioStreamPlayer:
			player.stop()
	await process_frame
	OS.delay_msec(100)
	_finish("ORBIT")
