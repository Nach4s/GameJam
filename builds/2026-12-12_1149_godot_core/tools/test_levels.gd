extends SceneTree
## Checks every level without opening a window:
##   godot --headless --path <project> --script res://tools/test_levels.gd
## Fails (exit 1) when a level has a format problem, a listed solution does not win, or the start values
## already win. Also prints how many random settings win: under ~1 % the level is a hunt, over ~25 % it
## solves itself.

const LevelData := preload("res://scripts/level_data.gd")
const SAMPLES := 3000


func _init() -> void:
	var levels := LevelData.load_all()
	var bad := 0
	if levels.is_empty():
		print("FAIL: no levels in res://levels")
		quit(1)
		return
	for lv in levels:
		var name := String(lv.get("_file", "?"))
		var errs := LevelData.validate(lv)
		for e in errs:
			print("FAIL  ", e)
		bad += errs.size()
		if LevelData.make_sim(lv) == null:
			continue
		var start := _run(lv, LevelData.start_params(lv))
		if start.get("win", false):
			print("FAIL  %s: the start values already win" % name)
			bad += 1
		var sols: Array = lv.get("solutions", [])
		for i in sols.size():
			var params := LevelData.start_params(lv)
			for id in sols[i]:
				params[id] = float(sols[i][id])
			var out := _run(lv, params)
			if not out.get("win", false):
				print("FAIL  %s: solution %d ends \"%s\", not a win" % [name, i + 1, out.get("code", "?")])
				bad += 1
		var rng := RandomNumberGenerator.new()
		rng.seed = 1234
		var wins := 0
		for n in SAMPLES:
			var params := {}
			for pr in lv.get("params", []):
				var lo := float(pr["min"])
				var st := float(pr["step"])
				var count := int(round((float(pr["max"]) - lo) / st))
				params[pr["id"]] = float(pr["start"]) if pr.get("locked", false) else lo + st * rng.randi_range(0, count)
			if _run(lv, params).get("win", false):
				wins += 1
		print("ok    %s: start ends \"%s\", %d solution(s) win, %.1f %% of random settings win" % [
			name, start.get("code", "?"), sols.size(), 100.0 * wins / SAMPLES])
	print("RESULT: %s (%d level(s), %d problem(s))" % ["OK" if bad == 0 else "FAIL", levels.size(), bad])
	quit(0 if bad == 0 else 1)


func _run(lv: Dictionary, params: Dictionary) -> Dictionary:
	var sim = LevelData.make_sim(lv)
	sim.setup(lv, params)
	return sim.run_to_end()
