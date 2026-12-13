extends "res://tools/console_playtest.gd"
## The wide test level (levels/demo/90_wide_test.json) through the real scene: the camera, the parallax and the route.
##   godot --headless --path godot --fixed-fps 60 --script res://tools/test_wide.gd -- --level=90_wide_test
## Without --headless, --strip=<file.png> saves two screenshots of the walk, one under the other.
## Prints WIDE TEST: OK / FAIL.

const LEVEL_ID := "90_wide_test"
const SOLUTION := { "mu_slope": 0.20, "mu_floor": 0.20, "mu_brake": 0.40 }

var strip := ""
var _shots: Array[Image] = []
var _asked := 0                        # shots asked for (each lands a couple of frames later)
var _cam_min := INF
var _cam_max := -INF
var _screen_min := INF                 # his feet on the screen, art px, while the camera is off the stage's ends
var _screen_max := -INF
var _parallax_off := 0.0               # the largest miss of the backdrop against -cam * parallax


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--strip="):
			strip = a.substr(8)
	var state: Dictionary = main.get_script().State
	_check(main.levels[main.index].get("id") == LEVEL_ID, "--level=%s opens the test level from levels/demo" % LEVEL_ID)
	if main.levels[main.index].get("id") != LEVEL_ID:
		_finish("WIDE")
		return
	var view = main.view
	_check(view.is_wide() and view.area.size.x == 1920.0, "the stage is three screens wide (%d art px)" % view.area.size.x)
	_check(view.cam == 0.0, "the camera starts at the left end")
	_check(main._demo_run, "the player's save is left alone on a test level")

	# the upper path: up the ladder, along the deck over the gap, off its end
	await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m >= -13.95)
	await _wait_until(func() -> bool: return absf(main.hero.vx) < 0.01, 60)
	var up := await _walk(KEY_UP, func() -> bool: return main.hero.mode == "ground" and is_equal_approx(main.hero.y_m, 2.0), 300)
	_check(up, "Up at the ladder takes him onto the deck (y %.2f)" % main.hero.y_m)
	var low := [INF]
	var over := await _walk(KEY_RIGHT, func() -> bool:
		_watch()
		low[0] = minf(low[0], main.hero.y_m)
		if main.hero.x_m > -10.0 and _asked == 0:
			_asked += 1
			_shot()
		return main.hero.x_m > -5.4 and main.hero.mode == "ground", 600)
	_check(over and low[0] >= 0.0 and main.hero.y_m == 0.0, "along the deck over the gap and down at its end (lowest %.2f m)" % low[0])

	# the ladder both ways and a drop through the deck
	main._open_level(main.index)
	await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m >= -13.95)
	await _wait_until(func() -> bool: return absf(main.hero.vx) < 0.01, 60)
	await _walk(KEY_UP, func() -> bool: return main.hero.mode == "ground" and is_equal_approx(main.hero.y_m, 2.0), 300)
	var down := await _walk(KEY_DOWN, func() -> bool: return main.hero.mode == "ground" and main.hero.y_m == 0.0, 300)
	_check(down, "S at the ladder's top climbs him down it")
	await _walk(KEY_UP, func() -> bool: return main.hero.mode == "ground" and is_equal_approx(main.hero.y_m, 2.0), 300)
	await _walk(KEY_RIGHT, func() -> bool: return main.hero.x_m >= -12.3)
	await _wait_until(func() -> bool: return absf(main.hero.vx) < 0.01, 60)
	var dropped := await _walk(KEY_DOWN, func() -> bool: return main.hero.mode == "ground" and main.hero.y_m == 0.0, 120)
	_check(dropped and main.hero.x_m < -10.6, "S on the deck drops him through it to the floor")

	# the lower path: a fall into the gap brings him back, a jump takes him over
	var fell := await _walk(KEY_RIGHT, func() -> bool: return main.hero.y_m < -1.0, 300)
	_check(fell, "walking into the gap he falls in")
	var back := await _wait_until(func() -> bool: return main.hero.mode == "ground" and main.hero.y_m == 0.0, 120)
	_check(back and main.hero.x_m < -10.4 and main._ui.result.text.contains("провал"), "a fall brings him back before the edge (x %.2f)" % main.hero.x_m)
	await _walk(KEY_LEFT, func() -> bool: return main.hero.x_m < -12.0)
	var jumped := await _route([-10.75], [], func() -> bool: return main.hero.x_m > -8.8 and main.hero.mode == "ground", 300)
	_check(jumped and main.hero.y_m == 0.0, "a running jump takes him over the gap")

	# up the step, on to the console, solve, through the gate
	var at_console := await _route([], [], func() -> bool: return main.hero.x_m >= main.sim.feet().x, 900)
	_check(at_console, "over the climbable step to the console")
	await _solve(state)

	# beyond the gate, the upper path: over a gap, up a step, deck to deck, over the wall block, out
	var exited := await _route([13.45, 17.65, 22.45, 27.45], [], func() -> bool:
		_watch()
		if main.hero.x_m > 25.0 and main.hero.y_m > 2.0 and _asked == 1:
			_asked += 1
			_shot()
		return main.level_finished, 1800)
	_check(exited, "the upper path leads to the exit (stuck at x %.2f, y %.2f)" % [main.hero.x_m, main.hero.y_m])
	_check(_asked == 2, "that way runs along the high deck past x 25 m")
	_check(is_equal_approx(view.cam, view.area.size.x - 640.0), "the camera stops at the right end (%.1f)" % view.cam)

	# again, the lower path: down off the step, under the decks, over the second gap, up the ladder to the wall block
	main._open_level(main.index)
	main._stand_on_floor(main.sim.feet().x)
	await _solve(state)
	var at_ladder := await _route([13.45, 24.45], [], func() -> bool: return main.hero.x_m >= 29.45, 1200)
	_check(at_ladder and main.hero.y_m == 0.0, "the lower path goes under the decks and over the gap to the ladder")
	await _wait_until(func() -> bool: return absf(main.hero.vx) < 0.01, 60)
	await _walk(KEY_UP, func() -> bool: return main.hero.mode == "ground" and is_equal_approx(main.hero.y_m, 2.4), 300)
	var out := await _route([], [], func() -> bool: _watch(); return main.level_finished, 900)
	_check(out, "up the ladder and over the wall block to the exit")

	_check(_cam_min == 0.0 and _cam_max == view.area.size.x - 640.0, "the camera covers the stage, end to end")
	_check(_screen_max - _screen_min <= 2.0 * main.CAM_DEAD + 2.0 * main.CAM_AHEAD + 2.0,
		"between the ends he stays in the dead zone and look-ahead (%.0f..%.0f px)" % [_screen_min, _screen_max])
	_check(_parallax_off < 0.01, "the backdrop moves at %.1f of the camera" % view.parallax)
	_check(main._captions.position.x == floorf(0.5 - view.cam) * 2.0, "the captions move with the field")
	if strip != "" and _shots.size() == 2:
		var w := _shots[0].get_width()
		var h := _shots[0].get_height()
		var img := Image.create(w, h * 2 + 8, false, _shots[0].get_format())
		img.fill(Color.BLACK)
		img.blit_rect(_shots[0], Rect2i(0, 0, w, h), Vector2i(0, 0))
		img.blit_rect(_shots[1], Rect2i(0, 0, w, h), Vector2i(0, h + 8))
		_check(img.save_png(strip) == OK, "the strip is saved to %s" % strip)
	await _finish_route("WIDE")


## the console, the solution on the sliders, E, the gate down
func _solve(state: Dictionary) -> void:
	for row in main._rows:
		if SOLUTION.has(row.id):
			row.slider.value = SOLUTION[row.id]
	_key(KEY_E)
	var solved := await _wait_until(func() -> bool: return main.state == state.SOLVED)
	var open := await _wait_until(func() -> bool: return is_zero_approx(main.shown_wall), 300)
	_check(solved and open, "the crate stops on the plate and the gate opens")


## to the right, as a player: a jump at each x of `jumps` (from the ground), Up at a climbable face in the way
func _route(jumps: Array, _ups: Array, until: Callable, frames := 900) -> bool:
	_send(KEY_RIGHT, true)
	var next := 0
	var held := 0
	var climbing := false
	var ok := false
	for i in frames:
		var hero = main.hero
		if held > 0:
			held -= 1
			if held == 0:
				_send(KEY_SPACE, false)
		elif next < jumps.size() and hero.mode == "ground" and hero.x_m >= float(jumps[next]):
			_send(KEY_SPACE, true)
			held = 24
			next += 1
		var face: bool = hero.mode == "ground" and hero.blocked and not hero.face_ahead().is_empty()
		if face != climbing and (face or hero.mode == "ground" and not hero.blocked):
			climbing = face
			_send(KEY_UP, face)
		if until.call():
			ok = true
			break
		await physics_frame
	_send(KEY_SPACE, false)
	_send(KEY_UP, false)
	_send(KEY_RIGHT, false)
	return ok


## the camera against him and the backdrop against the camera, each tick
func _watch() -> void:
	var view = main.view
	_cam_min = minf(_cam_min, view.cam)
	_cam_max = maxf(_cam_max, view.cam)
	if view.cam > 0.0 and view.cam < view.area.size.x - 640.0:
		var sx: float = view.m2p_exact(Vector2(main.hero.x_m, 0)).x - view.cam
		_screen_min = minf(_screen_min, sx)
		_screen_max = maxf(_screen_max, sx)
	_parallax_off = maxf(_parallax_off, absf(view._back.position.x + view.position.x + view.cam * view.parallax))


func _shot() -> void:
	if strip == "" or DisplayServer.get_name() == "headless":
		_shots.append(Image.new())             # keeps the count for the second one
		return
	await process_frame
	await process_frame
	_shots.append(root.get_texture().get_image())
	print("shot  %d at x %.1f, camera %.0f" % [_shots.size(), main.hero.x_m, main.view.cam])
