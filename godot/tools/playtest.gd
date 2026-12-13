extends SceneTree
const UI := preload("res://scripts/ui_theme.gd")
# Plays the first level through the real main scene, pressing keys as a player would: start values fail, the hint
# shows after HINT_AFTER fails, the ruler stops him before the level is solved, a throw off the stack is refused,
# he climbs back onto the stack, the first solution wins, the note opens, progress is saved, the ruler sinks and he
# is walked over it, over the cup and off the page.
#
#   godot --headless --path godot --fixed-fps 60 --script res://tools/playtest.gd -- --save=<file>
#   add  --shots=<folder>  and drop --headless to save PNG screenshots of each step.
# Prints PLAYTEST: OK / FAIL; exit code 0 / 1.

var main: Node
var fails: Array = []
var shots := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	preload("res://scripts/level_data.gd").include_demo = true   # this walk-through plays the old desk level
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame   # the hero moves on physics ticks: wait in ticks, at any frame rate


func _wait_state(s: int, max_frames := 3600) -> bool:
	for i in max_frames:
		if main.state == s:
			return true
		await process_frame
	return false


func _shot(name: String) -> void:
	if shots == "":
		return
	await _frames(3)
	var img := root.get_texture().get_image()
	img.save_png(shots.path_join(name + ".png"))
	print("shot  " + name)


func _send(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = KEY_NONE                  # as with a Cyrillic layout: only the key's place is known for sure
	ev.pressed = down
	main._input(ev)


func _key(code: Key) -> void:
	_send(code, true)
	_send(code, false)


var _bot_held := {}


func _bot_hold(code: Key, down: bool) -> void:
	if down == _bot_held.has(code):
		return
	_send(code, down)
	if down:
		_bot_held[code] = true
	else:
		_bot_held.erase(code)


func _bot_release() -> void:
	for c in _bot_held.keys():
		_send(c, false)
	_bot_held.clear()


## one frame of a simple player: walk toward dir, climb what can be climbed, jump what stops him
func _bot_step(dir: int) -> void:
	var h = main.hero
	_bot_hold(KEY_RIGHT, dir > 0)
	_bot_hold(KEY_LEFT, dir < 0)
	var g: Dictionary = h.face_ahead()
	_bot_hold(KEY_UP, not g.is_empty() or h.mode == "climb")
	if h.blocked and h.mode == "ground" and g.is_empty():
		_bot_hold(KEY_SPACE, true)          # a full jump: Space held while he rises
	elif h.mode != "air" or h.vy <= 0.0:
		_bot_hold(KEY_SPACE, false)
	await physics_frame


func _run() -> void:
	await _frames(5)
	var S: Dictionary = main.get_script().State
	main._open_level(main._level_index("kin_01"))
	var lv: Dictionary = main.levels[main.index]
	_check(main.state == S.EDIT, "opens in EDIT")
	_check(main._rows.size() == 5, "5 slider rows")
	var locked := 0
	for r in main._rows:
		if r.locked:
			locked += 1
			_check(not r.slider.editable, "locked row %s is not editable" % r.id)
	_check(locked == 1, "one locked row")
	for i in 300:
		if main.hero.mode != "auto":
			break
		await physics_frame
	_check(main.hero.mode == "ground" and main.hero.on == "", "he walks in along the desk up to the stack")
	_check(not main._at_throw_spot(), "  and is not yet at the throw spot")
	var up_climb := false
	for i in 600:
		await _bot_step(1)
		up_climb = up_climb or main.hero.mode == "climb" or main.hero.mode == "mantle"   # a low stack is mantled, a tall one climbed
		if main.hero.on == "stack" and main.hero.mode == "ground":
			break
	_bot_release()
	await _frames(30)
	_check(up_climb and main.hero.on == "stack", "the player climbs or mantles onto the stack (mode %s, on '%s')" % [main.hero.mode, main.hero.on])
	_check(main._ui.tray.position.y == main.TRAY_UP, "the parameter tray is up at the throw spot")
	await _shot("01_start")

	# start values: three fails, the third with the hint
	for i in 3:
		_key(KEY_E)
		_check(main.state == S.RUNNING, "E throws (try %d)" % (i + 1))
		_check(main._ui.launch.disabled, "launch disabled while running")
		var ended := await _wait_state(S.RESULT)
		_check(ended, "try %d ends in RESULT" % (i + 1))
		if i == 0:
			_check(main._ui.result.text == UI.tx(String(lv.fail.wall)), "first fail says the wall text")
			_check(main.view.ghost.size() > 2, "ghost trail kept after a fail")
			await _shot("02_fail_wall")
	_check(main._ui.result.text.contains("Подсказка:"), "hint shows after 3 fails")
	await _shot("03_hint")

	# R resets the sliders to the start values
	main._rows[0].slider.value = 60.0
	_key(KEY_R)
	_check(is_equal_approx(float(main.params[main._rows[0].id]), float(lv.params[0].start)), "R resets params")

	# the ledge eases to a new height and the hero rides it (no jump in one frame)
	var hrow: Dictionary = {}
	for r in main._rows:
		if r.id == "height":
			hrow = r
	if not hrow.is_empty() and main.hero.visible:
		var y0: float = main.hero.position.y
		hrow.slider.value = 3.0
		await _frames(2)   # physics_frame comes before the nodes tick: 2 waits = 1 tick done
		var y1: float = main.hero.position.y
		await _frames(60)
		var y2: float = main.hero.position.y
		var want: float = main.view.m2p(Vector2(0, 3.0)).y
		_check(y1 < y0 and y1 > want, "hero rises with the ledge, not in one frame (%.0f -> %.0f -> %.0f, want %.0f)" % [y0, y1, y2, want])
		_check(is_equal_approx(y2, want), "hero ends on the new ledge top")
		await _shot("03b_stack_up")

	# before the level is solved the ruler stops him: he can neither climb nor jump it
	var w: Dictionary = lv.world.wall
	var b: Dictionary = lv.world.basket
	var wx := float(w.x)
	var past := false
	var near := false
	for i in 900:
		await _bot_step(1)
		past = past or main.hero.x_m > wx + float(w.thick)
		near = near or main.hero.x_m > wx - 0.6
	_bot_release()
	_check(near and not past, "the ruler stops him before the level is solved")
	await _shot("03c_stopped")
	_key(KEY_E)
	await _frames(1)
	_check(main.state == S.EDIT and main._ui.result.text.contains("стопки книг"), "E off the stack does not throw, it says why")
	var climbed := false
	var shot_climb := false
	for i in 1500:
		await _bot_step(-1)
		climbed = climbed or main.hero.mode == "climb"
		if climbed and main.hero.on == "stack" and main.hero.mode == "ground":
			break
		if main.hero.mode == "climb" and main.hero.y_m > 0.6 and not shot_climb:
			shot_climb = true
			await _shot("03d_climb_stack")
	_bot_release()
	_check(climbed and main.hero.on == "stack", "he climbs back onto the stack (mode %s, on '%s')" % [main.hero.mode, main.hero.on])

	# the first solution, set through the sliders as a player would
	var sol: Dictionary = lv.solutions[0]
	for r in main._rows:
		if sol.has(r.id):
			r.slider.value = float(sol[r.id])
	await _frames(2)
	await _shot("04_solution_aim")
	_key(KEY_E)
	var won := await _wait_state(S.WON)
	_check(won, "solution 1 wins")
	await _shot("05_win")
	var noted := await _wait_state(S.NOTE, 240)
	_check(noted, "note opens after the win pause")
	_check(main._ui.note_layer.visible, "note card visible")
	_check(main._ui.note_text.text == UI.tx(String(lv.note)), "note card shows the level's note")
	await _shot("06_note")

	_check(FileAccess.file_exists(main.save_path), "progress saved to " + main.save_path)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(main.save_path))
	_check(data is Dictionary and data.notes.has(lv.note), "save holds the note")
	_check(not FileAccess.file_exists(main.save_path + ".tmp"), "no .tmp left behind")

	_key(KEY_N)
	_check(not main._ui.journal.visible, "N is blocked while the note is open")
	_key(KEY_SPACE)
	_check(not main._ui.note_layer.visible, "Space closes the note")
	_key(KEY_N)
	_check(main._ui.journal.visible, "N opens the journal")
	var st: int = main.state
	_key(KEY_SPACE)
	_check(main.state == st and main.hero.mode != "air", "Space does nothing while the journal is open")
	await _shot("07_journal")
	_key(KEY_N)
	_check(not main._ui.journal.visible, "N closes the journal")

	# the way on: the ruler sinks, he is walked over it, over the cup and off the right edge
	_check(main.state == S.SOLVED, "closing the note opens the way on")
	var seen := {}
	var top := 0.0
	var through := ""
	var shot_at := { "air": "08_jump", "climb": "09_climb", "mantle": "10_mantle" }
	var max_x := -INF
	for i in 3000:
		if main.state != S.SOLVED:
			break
		var h = main.hero
		seen[h.mode] = true
		if shot_at.has(h.mode) and h.y_m > 0.5:
			await _shot(shot_at[h.mode])
			shot_at.erase(h.mode)
		top = maxf(top, h.y_m)
		max_x = maxf(max_x, h.x_m)
		# over the edge (mantle, the last MANTLE_OVER of the rise) his feet anchor crosses the edge while the front foot
		# already stands on the top: that much is allowed, no more
		var slack: float = h.MANTLE_OVER if h.mode == "mantle" else 0.05
		if h.x_m > wx + 0.02 and h.x_m < wx + float(w.thick) - 0.02 and h.y_m < main.OPEN_WALL_H - slack:
			through = "ruler at x %.2f y %.2f" % [h.x_m, h.y_m]
		if h.x_m > float(b.x0) and h.x_m < float(b.x1) and h.y_m < float(b.h) - slack:
			through = "cup at x %.2f y %.2f" % [h.x_m, h.y_m]
		await _bot_step(1)
	_bot_release()
	_check(is_equal_approx(main.shown_wall, main.OPEN_WALL_H) or main.state == S.EDIT, "the ruler sank")
	_check(seen.has("climb") and seen.has("mantle") and seen.has("air"), "he climbs, gets over the top and jumps (%s)" % " ".join(seen.keys()))
	_check(top >= main.OPEN_WALL_H - 0.01, "he gets up onto the ruler (top %.2f m)" % top)
	_check(through == "", "he never goes through the ruler or the cup " + through)
	_check(max_x > main.view.right_m(), "he has left the page on the right")
	_check(main.state == S.EDIT, "the level ends (last level: it opens again)")
	_check(main.hero.mode == "auto", "he walks back in from the left")

	print("PLAYTEST: " + ("OK" if fails.is_empty() else "FAIL (%d)" % fails.size()))
	quit(0 if fails.is_empty() else 1)
