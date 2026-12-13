extends SceneTree
# Opens levels in the real main scene and checks they play: the hero walks in, the start values run and fail, the
# first solution (set on the sliders, as a player would) runs and wins. With --shots=<folder> (and no --headless)
# saves PNGs of each: <NN>_a_start, <NN>_b_fail, <NN>_c_run, <NN>_d_win.
#
#   godot --path godot --fixed-fps 60 --script res://tools/shot_levels.gd -- --save=<file> [--shots=<folder>] [--from=2]
# --from: the first level to open (1-based, default 2: the ones after the reference level). Prints SHOTS: OK / FAIL.

var main: Node
var shots := ""
var from := 2
var fails: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
		elif a.begins_with("--from="):
			from = int(a.substr(7))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)


func _shot(name: String) -> void:
	if shots == "":
		return
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(shots.path_join(name + ".png"))
	print("shot  " + name)


func _wait_run_end(max_frames := 3600) -> void:
	var S = main.State
	for i in max_frames:
		if main.state != S.RUNNING:
			return
		await process_frame


func _run() -> void:
	for i in 5:
		await physics_frame
	var S = main.State
	for i in range(from - 1, main.levels.size()):
		var lv: Dictionary = main.levels[i]
		var tag := "%02d" % (i + 1)
		main._open_level(i)
		for k in 900:
			if main.hero.mode != "auto":
				break
			await physics_frame
		_check(main.hero.mode != "auto", "%s %s: the hero walks in" % [tag, lv._file])
		await _shot(tag + "_a_start")
		if lv.sim in ["orbit", "origin", "freight", "bridge", "rocket", "gravity_climb"]:
			print("info  ", tag, ": initial frame only. test_%s.gd plays the manual route." % lv.sim)
			continue
		main._launch()
		await _wait_run_end()
		_check(main.state == S.RESULT, "%s: the start values fail (%s)" % [tag, main.sim.outcome.get("code", "?")])
		await _shot(tag + "_b_fail")
		var sol: Dictionary = lv.solutions[0]
		for r in main._rows:
			r.slider.value = float(sol[r.id])
		for k in 10:
			await process_frame
		main._launch()
		for k in 40:
			await process_frame
		await _shot(tag + "_c_run")
		await _wait_run_end()
		_check(main.sim.outcome.get("win", false), "%s: solution 1 wins in the game (%s)" % [tag, main.sim.outcome.get("code", "?")])
		for k in 90:
			await process_frame
		await _shot(tag + "_d_win")
		main._ui.note_layer.visible = false
	print("SHOTS: " + ("OK" if fails.is_empty() else "FAIL (%d)" % fails.size()))
	quit(0 if fails.is_empty() else 1)
