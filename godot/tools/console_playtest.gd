extends SceneTree
## Drive a real game scene through keyboard input and slider signals.

var main
var failures := 0
var save_path := "user://console-test-%s-%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.save_path = save_path
	root.add_child(main)
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	print(("ok    " if ok else "FAIL  ") + message)
	if not ok:
		failures += 1


func _wait_until(predicate: Callable, frames := 1200) -> bool:
	for frame in frames:
		if predicate.call():
			return true
		await physics_frame
	return predicate.call()


func _send(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	main._input(event)


func _key(code: Key) -> void:
	_send(code, true)
	_send(code, false)


func _walk(code: Key, predicate: Callable, frames := 1200) -> bool:
	_send(code, true)
	var reached := await _wait_until(predicate, frames)
	_send(code, false)
	return reached


## Drive the approach from the route data with real keys. No warping to
## the experiment or the puzzle. Stop on the first unreachable obstacle.
func _reach_puzzle() -> bool:
	var lab = main.view.practice
	var hero = main.hero
	if lab == null or lab.phase == lab.Phase.OPEN:
		return await _walk(KEY_RIGHT, func(): return main._at_throw_spot())
	var route: Dictionary = lab.world.route
	var events := [[lab.x, "practice"]]
	for gap in route.gaps:
		events.append([gap[0] - 0.2, "jump"])
	for ladder in route.ladders:
		events.append([ladder.x - 0.15, "ladder"])
	for b in route.blocks:
		if b.get("climb", false):
			events.append([b.x0 - 0.68, "jump"])
	events.sort_custom(func(a, b): return a[0] < b[0])
	for event in events:
		var reached := await _walk(KEY_RIGHT, func(): return hero.x_m >= event[0] and hero.mode == "ground", 500)
		if not reached:
			_check(false, "blocked at %.2f heading to %s" % [hero.x_m, event])
			return false
		match event[1]:
			"jump":
				_send(KEY_SPACE, true)
				var crossed := await _walk(KEY_RIGHT, func(): return hero.x_m > event[0] + 1.5 and hero.mode == "ground", 120)
				_send(KEY_SPACE, false)
				if not crossed:
					_check(false, "jump at " + str(event[0]))
					return false
			"ladder":
				var up := await _walk(KEY_UP, func(): return hero.on.begins_with("route_deck"), 210)
				_check(up, "climb the approach ladder")
				if not up:
					return false
			"practice":
				_check(not main._at_throw_spot() and main.view.cam > 0, "experiment before the console")
				if lab.kind == "gravity_climb":
					_key(KEY_SPACE)
					await physics_frame
					await _wait_until(func(): return hero.mode == "ground", 100)
					_check(lab.peak > 0 and lab.peak < lab.cfg.height and lab.phase != lab.Phase.OPEN, "short jump cannot clear ledge")
					_send(KEY_SPACE, true)
					await _walk(KEY_RIGHT, func(): return lab.phase == lab.Phase.OPEN, 170)
					_send(KEY_SPACE, false)
					_check(lab.peak >= lab.cfg.height, "Leo clears the ledge under reduced gravity")
				else:
					if lab.kind != "bridge":
						_key(KEY_E)
					var first := await _wait_until(func(): return lab.phase == lab.Phase.COMPARE, 220)
					_check(first and not lab.solids().is_empty(), "first load leaves practice gate shut")
					if not first:
						return false
					_send(KEY_SPACE, true)
					var skipped := await _walk(KEY_RIGHT, func(): return hero.x_m > lab.gate(), 75)
					_send(KEY_SPACE, false)
					_check(not skipped and hero.mode == "ground", "cannot jump over the locked gate")
					match lab.kind:
						"bridge": _check(lab.sag > 0 and lab.tension() > lab.cfg.limit, "crate overloads cable")
						"resistance": _check(lab.sample.outcome.code == "brake_short", "rough brake stops short")
						"rocket": _check(lab.sample.outcome.code == "heavy", "insufficient test thrust")
					_key(KEY_E)
					await _wait_until(func(): return lab.phase == lab.Phase.OPEN, 240)
					if lab.kind == "bridge":
						_check(lab.tension() <= lab.cfg.limit, "steeper cables reduce tension")
					else:
						_check(lab.sample.outcome.get("win", false), "second test succeeds")
				if lab.phase != lab.Phase.OPEN:
					_check(false, "practice gate failed to open")
					return false
	var at_panel := await _walk(KEY_RIGHT, func(): return hero.x_m >= lab.world.console_x and main._at_throw_spot(), 480)
	_check(at_panel and main.view.cam > 900, "reach the main controls after crossing the route")
	return at_panel


func _finish_route(suite: String) -> void:
	# Let the audio thread release the last footsteps and exit sounds.
	main.queue_free()
	for player in root.get_node("Sfx").get_children():
		if player is AudioStreamPlayer:
			player.stop()
	await process_frame
	OS.delay_msec(100)
	_finish(suite)


func _finish(suite: String) -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print(suite + " TEST: " + ("OK" if failures == 0 else "FAIL (%d)" % failures))
	quit(0 if failures == 0 else 1)
