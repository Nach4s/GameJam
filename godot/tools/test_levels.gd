extends SceneTree
## Checks every level without opening a window:
##   godot --headless --path <project> --script res://tools/test_levels.gd
## Fails (exit 1) when a level has a format problem, a listed solution does not win, the start values already win,
## the share of random settings that win is outside WIN_MIN–WIN_MAX % (under, the level is a hunt; over, it solves
## itself), or a fail code a random run ends with has no text. Also checks the gate: before a level is solved the
## hero must not get over its wall, from the stack at any of its heights, running and jumping off the stack's edge at
## any tick the coyote window allows; and once it is solved (the ruler sunk and climbable) he must get past it.

const LevelData := preload("res://scripts/level_data.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const SAMPLES := 3000
const WIN_MIN := 2.0                   # % of random settings that may win
const WIN_MAX := 15.0
const DEFAULT_FAIL := ["wall", "short", "long", "timeout"]   # codes main.gd has its own text for
const OPEN_WALL_H := 2.0               # main.gd OPEN_WALL_H: the ruler sinks to this once the level is solved
const MANUAL_SUITES := {"orbit": "ORBIT", "origin": "ORIGIN", "freight": "FREIGHT", "bridge": "BRIDGE", "rocket": "ROCKET", "gravity_climb": "GRAVITY CLIMB"}


func _init() -> void:
	LevelData.include_demo = true   # the desk levels are out of the game but still checked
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
		var check_route: bool = lv.get("id") == "resistance_04"
		if MANUAL_SUITES.has(lv.get("sim")) or check_route:
			# Replay each solution with the real player and controls.
			var suite: String = MANUAL_SUITES.get(lv.sim, "RESISTANCE")
			var log: Array = []
			var status := OS.execute(OS.get_executable_path(), [
				"--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "--quit-after", "30000",
				"--script", "res://tools/test_%s.gd" % lv.sim, "--", "--level=" + String(lv.id)
			], log, true)
			if status != 0 or not str(log).contains(suite + " TEST: OK") or str(log).contains("SCRIPT ERROR:"):
				print("FAIL  ", name, ": ", log)
				bad += 1
			else:
				print("ok    ", name, ": manual controls, solutions and exit")
			if not check_route:  # Also sample friction parameters below.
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
		var codes := {}
		for n in SAMPLES:
			var params := {}
			for pr in lv.get("params", []):
				var lo := float(pr["min"])
				var st := float(pr["step"])
				var count := int(round((float(pr["max"]) - lo) / st))
				params[pr["id"]] = float(pr["start"]) if pr.get("locked", false) else lo + st * rng.randi_range(0, count)
			var out := _run(lv, params)
			if out.get("win", false):
				wins += 1
			else:
				var c := String(out.get("code", "?"))
				codes[c] = int(codes.get(c, 0)) + 1
		var pct := 100.0 * wins / SAMPLES
		if pct < WIN_MIN or pct > WIN_MAX:
			print("FAIL  %s: %.1f %% of random settings win, outside %.0f–%.0f %%" % [name, pct, WIN_MIN, WIN_MAX])
			bad += 1
		var fails: Dictionary = lv.get("fail", {})
		for c in codes:
			if not fails.has(c) and not DEFAULT_FAIL.has(c):
				print("FAIL  %s: outcome \"%s\" has no fail text" % [name, c])
				bad += 1
		var heights := _heights(lv)
		bad += _gate(lv, name, heights)
		bad += _exit(lv, name, heights)
		print("ok    %s: start ends \"%s\", %d solution(s) win, %.1f %% of random settings win; fails %s" % [
			name, start.get("code", "?"), sols.size(), pct, JSON.stringify(codes)])
	# the cutscenes (cutscenes/*.json): each parses, has frames, each with text and a res:// image
	var cdir := DirAccess.open(Cutscene.DIR)
	for f in (cdir.get_files() if cdir != null else PackedStringArray()):
		var fname := String(f).trim_suffix(".remap")
		if not fname.ends_with(".json"):
			continue
		var errs := Cutscene.validate(fname.get_basename())
		for e in errs:
			print("FAIL  ", e)
		bad += errs.size()
		if errs.is_empty():
			print("ok    cutscene %s: %d frame(s)" % [fname.get_basename(), Cutscene.load_data(fname.get_basename()).get("frames", []).size()])
	print("RESULT: %s (%d level(s), %d problem(s))" % ["OK" if bad == 0 else "FAIL", levels.size(), bad])
	quit(0 if bad == 0 else 1)


## every stack height the player can set: the sim's own list (desk sims: stack_heights), else the "height" param, else 0
func _heights(lv: Dictionary) -> Array:
	var sim = LevelData.make_sim(lv)
	sim.setup(lv, LevelData.start_params(lv))
	if sim.has_method("stack_heights"):
		var hs: Array = sim.stack_heights()
		var out: Array = []
		for h in hs:
			if out.is_empty() or absf(float(h) - float(out[-1])) > 0.01:
				out.append(float(h))
		return out
	var heights := [0.0]
	for pr in lv.get("params", []):
		if pr["id"] == "height":
			heights.clear()
			var v := float(pr["min"])
			while v <= float(pr["max"]) + 1e-6:
				heights.append(v)
				v += float(pr["step"])
	return heights


func _hero_on_stack(lv: Dictionary, h: float, wall_h: float, open: bool) -> Array:
	var Hero = load("res://scripts/hero.gd")
	var params := LevelData.start_params(lv)
	params["height"] = h
	var sim = LevelData.make_sim(lv)
	sim.setup(lv, params)
	var hero = Hero.new()
	root.add_child(hero)
	hero.solids = sim.solids(h, wall_h, open)
	hero.min_x = -100.0
	hero.max_x = 100.0
	var f: Vector2 = sim.feet()
	hero.x_m = sim.ledge_end() - 0.3 if h > 0.0 else f.x
	hero.y_m = h
	hero.mode = "ground"
	return [hero, sim]


## the hero, run to the right off the stack top with every jump timing, never gets past the wall while it is closed
func _gate(lv: Dictionary, name: String, heights: Array) -> int:
	var w: Dictionary = lv.get("world", {}).get("wall", {})
	if w.is_empty():
		return 0
	var Hero = load("res://scripts/hero.gd")
	var worst := -100.0
	for h in heights:
		for late in range(-1, Hero.COYOTE_TICKS + 1):     # -1: jumps before the edge, from the stack itself
			var hero = _hero_on_stack(lv, h, NAN, false)[0]
			var off := -1
			for i in 1200:
				var press := false
				if late < 0:
					press = i == 8
				elif off >= 0:
					press = i - off == late
				if hero.blocked and hero.mode == "ground":
					press = true                  # stopped by something: he jumps at it
				hero.tick(1.0 / 60.0, { x = 1.0, up = true, jump = press, jump_held = true })
				if off < 0 and hero.mode == "air" and late >= 0:
					off = i
				worst = maxf(worst, hero.x_m)
				if hero.mode == "climb" and hero._grip.get("s", {}).get("id", "") == "wall" or hero.x_m > float(w.x) + float(w.thick):
					print("FAIL  %s: with the stack at %.2f m (jump %d ticks off the edge) the hero gets %s the closed wall" % [
						name, h, late, "onto" if hero.mode == "climb" else "past"])
					hero.free()
					return 1
			hero.free()
	print("ok    %s: the closed wall stops him from every stack height (%d heights, nearest %.2f m)" % [name, heights.size(), float(w.x) - worst])
	return 0


## once solved (the ruler sunk to OPEN_WALL_H and climbable) a simple player gets over everything and past the ruler:
## he walks right, climbs what lets him, jumps at what stops him (as tools/playtest.gd's bot)
func _exit(lv: Dictionary, name: String, heights: Array) -> int:
	var w: Dictionary = lv.get("world", {}).get("wall", {})
	if w.is_empty():
		return 0
	var open_h := minf(float(w.get("open_h", OPEN_WALL_H)), float(w.h))
	var goal := float(w.x) + float(w.thick) + 0.3
	for h in [heights.min(), heights.max()]:
		var hero = _hero_on_stack(lv, h, open_h, true)[0]
		var jump_held := false
		var ok := false
		for i in 4000:
			var face: Dictionary = hero.face_ahead()
			var press: bool = hero.blocked and hero.mode == "ground" and face.is_empty()
			if press:
				jump_held = true
			elif hero.mode != "air" or hero.vy <= 0.0:
				jump_held = false
			hero.tick(1.0 / 60.0, { x = 1.0, up = not face.is_empty() or hero.mode == "climb", jump = press,
				up_pressed = false, jump_held = jump_held })
			if hero.x_m > goal:
				ok = true
				break
		var at: float = hero.x_m
		hero.free()
		if not ok:
			print("FAIL  %s: solved, with the stack at %.2f m he cannot get past the sunk ruler (stuck at x %.2f m)" % [name, h, at])
			return 1
	print("ok    %s: once solved he gets past the ruler" % name)
	return 0


func _run(lv: Dictionary, params: Dictionary) -> Dictionary:
	var sim = LevelData.make_sim(lv)
	sim.setup(lv, params)
	return sim.run_to_end()
