extends SceneTree
# Plays the first level through the real main scene: start values fail, the hint shows
# after HINT_AFTER fails, the level's first solution wins, the note opens, progress is saved,
# "Дальше" closes the note and N opens the journal.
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
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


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


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	main._unhandled_input(ev)


func _run() -> void:
	await _frames(5)
	var S: Dictionary = main.get_script().State
	var lv: Dictionary = main.levels[0]
	_check(main.state == S.EDIT, "opens in EDIT")
	_check(main._rows.size() == 5, "5 slider rows")
	var locked := 0
	for r in main._rows:
		if r.locked:
			locked += 1
			_check(not r.slider.editable, "locked row %s is not editable" % r.id)
	_check(locked == 1, "one locked row")
	await _shot("01_start")

	# start values: three fails, the third with the hint
	for i in 3:
		_key(KEY_SPACE)
		_check(main.state == S.RUNNING, "Space launches (try %d)" % (i + 1))
		_check(main._ui.launch.disabled, "launch disabled while running")
		var ended := await _wait_state(S.RESULT)
		_check(ended, "try %d ends in RESULT" % (i + 1))
		if i == 0:
			_check(main._ui.result.text == String(lv.fail.wall), "first fail says the wall text")
			_check(main.view.ghost.size() > 2, "ghost trail kept after a fail")
			await _shot("02_fail_wall")
	_check(main._ui.result.text.contains("Подсказка"), "hint shows after 3 fails")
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
		await _frames(1)
		var y1: float = main.hero.position.y
		await _frames(60)
		var y2: float = main.hero.position.y
		var want: float = main.view.m2p(Vector2(0, 3.0)).y
		_check(y1 < y0 and y1 > want, "hero rises with the ledge, not in one frame (%.0f -> %.0f -> %.0f, want %.0f)" % [y0, y1, y2, want])
		_check(is_equal_approx(y2, want), "hero ends on the new ledge top")
		await _shot("03b_stack_up")

	# the first solution, set through the sliders as a player would
	var sol: Dictionary = lv.solutions[0]
	for r in main._rows:
		if sol.has(r.id):
			r.slider.value = float(sol[r.id])
	await _frames(2)
	await _shot("04_solution_aim")
	_key(KEY_SPACE)
	var won := await _wait_state(S.WON)
	_check(won, "solution 1 wins")
	await _shot("05_win")
	var noted := await _wait_state(S.NOTE, 240)
	_check(noted, "note opens after the win pause")
	_check(main._ui.note_layer.visible, "note card visible")
	_check(main._ui.note_text.text == String(lv.note), "note card shows the level's note")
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
	_check(main.state == st, "Space does nothing while the journal is open")
	await _shot("07_journal")
	_key(KEY_N)
	_check(not main._ui.journal.visible, "N closes the journal")

	# after the note he leaves: off the ledge, up and over the wall, over the basket, off the right edge
	_check(main.state == S.EXIT, "closing the note starts the walk off")
	var w: Dictionary = lv.world.wall
	var b: Dictionary = lv.world.basket
	var seen := {}
	var top := 0.0
	var through := ""
	var shot_at := { "hop": "08_hop", "climb": "09_climb" }
	var max_x := -INF
	for i in 2400:
		if main.state != S.EXIT:
			break
		var h = main.hero
		var lg: String = h.leg()
		if lg != "" and not seen.has(lg):
			seen[lg] = true
		if lg == "climb" and h.animation == "mantle" and not seen.has("mantle"):
			seen["mantle"] = true
			await _shot("10_mantle")
		if shot_at.has(lg) and h.y_m > 1.0:
			await _shot(shot_at[lg])
			shot_at.erase(lg)
		top = maxf(top, h.y_m)
		max_x = maxf(max_x, h.x_m)
		var wx := float(w.x)
		if h.x_m > wx + 0.02 and h.x_m < wx + float(w.thick) - 0.02 and h.y_m < float(w.h) - 0.05:
			through = "wall at x %.2f y %.2f" % [h.x_m, h.y_m]
		if h.x_m > float(b.x0) and h.x_m < float(b.x1) and h.y_m < float(b.h):
			through = "basket at x %.2f y %.2f" % [h.x_m, h.y_m]
		await process_frame
	_check(seen.has("hop") and seen.has("climb") and seen.has("mantle"), "he hops, climbs and gets over the top (%s)" % " ".join(seen.keys()))
	_check(top >= float(w.h) - 0.01, "he gets up onto the wall (top %.2f m, wall %.2f m)" % [top, float(w.h)])
	_check(through == "", "he never goes through the wall or the basket " + through)
	_check(max_x > main.view.right_m(), "he has left the page on the right")
	_check(main.state == S.EDIT, "the walk off ends (last level: it opens again)")
	_check(main.hero.is_walking() and main.hero.x_m < float(lv.world.launch_x), "he walks back in from the left")
	# Space skips the walk off, mid-climb too, and nothing of the climb is left
	for r in main._rows:
		if r.id == "height":
			r.slider.value = 1.5
	await _frames(40)
	main._on_note_next()
	var mid := false
	for i in 1200:
		if main.hero.leg() == "climb":
			mid = true
			break
		await process_frame
	_key(KEY_SPACE)
	await _frames(2)
	_check(mid and main.state == S.EDIT and main.hero.leg() == "" and main.hero.animation == "walk", "Space skips the walk off mid-climb")
	_check(absf(main.hero.y_m - main.sim.feet().y) < 0.01, "after the skip he stands on the ledge again (y %.2f)" % main.hero.y_m)

	print("PLAYTEST: " + ("OK" if fails.is_empty() else "FAIL (%d)" % fails.size()))
	quit(0 if fails.is_empty() else 1)
