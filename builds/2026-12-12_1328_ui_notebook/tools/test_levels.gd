extends SceneTree
## Checks every level without opening a window:
##   godot --headless --path <project> --script res://tools/test_levels.gd
## Fails (exit 1) when a level has a format problem, a listed solution does not win, or the start values
## already win. Also prints how many random settings win: under ~1 % the level is a hunt, over ~25 % it
## solves itself. Also checks the gate: before a level is solved the hero must not get over its wall, from the
## stack at any of its heights, running and jumping off the stack's edge at any tick the coyote window allows.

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
		bad += _gate(lv, name)
		print("ok    %s: start ends \"%s\", %d solution(s) win, %.1f %% of random settings win" % [
			name, start.get("code", "?"), sols.size(), 100.0 * wins / SAMPLES])
	print("RESULT: %s (%d level(s), %d problem(s))" % ["OK" if bad == 0 else "FAIL", levels.size(), bad])
	quit(0 if bad == 0 else 1)


## the hero, run to the right off the stack top with every jump timing, never gets past the wall while it is closed
func _gate(lv: Dictionary, name: String) -> int:
	var w: Dictionary = lv.get("world", {}).get("wall", {})
	if w.is_empty():
		return 0
	var Hero = load("res://scripts/hero.gd")
	var heights := [0.0]
	for pr in lv.get("params", []):
		if pr["id"] == "height":
			heights.clear()
			var v := float(pr["min"])
			while v <= float(pr["max"]) + 1e-6:
				heights.append(v)
				v += float(pr["step"])
	var worst := 0.0
	for h in heights:
		var params := LevelData.start_params(lv)
		params["height"] = h
		var sim = LevelData.make_sim(lv)
		sim.setup(lv, params)
		var solids: Array = sim.solids(h, NAN, false)
		for late in range(-1, Hero.COYOTE_TICKS + 1):     # -1: jumps before the edge, from the stack itself
			var hero = Hero.new()
			root.add_child(hero)
			hero.solids = solids
			hero.min_x = -100.0
			hero.max_x = 100.0
			var f: Vector2 = sim.feet()
			hero.x_m = sim.ledge_end() - 0.3 if h > 0.0 else f.x
			hero.y_m = h
			hero.mode = "ground"
			var off := -1
			for i in 400:
				var press := false
				if late < 0:
					press = i == 8
				elif off >= 0:
					press = i - off == late
				if hero.blocked and hero.mode == "ground":
					press = true                  # stopped by the wall: he jumps at it
				hero.tick(1.0 / 60.0, { x = 1.0, up = true, jump = press, jump_held = true })
				if off < 0 and hero.mode == "air" and late >= 0:
					off = i
				worst = maxf(worst, hero.x_m)
				if hero.mode == "climb" or hero.x_m > float(w.x) + float(w.thick):
					print("FAIL  %s: with the stack at %.1f m (jump %d ticks off the edge) the hero gets %s the closed wall" % [
						name, h, late, "onto" if hero.mode == "climb" else "past"])
					hero.free()
					return 1
			hero.free()
	print("ok    %s: the closed wall stops him from every stack height (%d heights, nearest %.2f m)" % [name, heights.size(), float(w.x) - worst])
	return 0


func _run(lv: Dictionary, params: Dictionary) -> Dictionary:
	var sim = LevelData.make_sim(lv)
	sim.setup(lv, params)
	return sim.run_to_end()
