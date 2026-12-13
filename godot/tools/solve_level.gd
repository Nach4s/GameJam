extends SceneTree
# Lists winning settings of one level: every combination of its unlocked params on their step grid is run.
# A sim with `pos` and a world basket is ranked by how close the body lands to the basket's middle
# (the safest first); otherwise in grid order. Helps fill "solutions" in a level file.
#
#   godot --headless --path godot --script res://tools/solve_level.gd -- <file in res://levels> [top]

const LevelData := preload("res://scripts/level_data.gd")


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		push_error("usage: -- <level file> [top]")
		quit(1)
		return
	var lv: Dictionary = LevelData.load_file("res://levels/" + a[0])
	if lv.get("sim") in ["orbit", "origin", "gravity_climb", "rocket"]:
		print("Use --fixed-fps 60 --script res://tools/test_%s.gd -- --level=%s to replay the listed solutions with keyboard controls." % [lv.sim, lv.id])
		quit(0)
		return
	var top := int(a[1]) if a.size() > 1 else 12
	var free: Array = []
	var fixed := LevelData.start_params(lv)
	for pr in lv.params:
		if not pr.get("locked", false):
			free.append(pr)
	var wins: Array = []
	var total := 0
	var idx := []
	idx.resize(free.size())
	idx.fill(0)
	while true:
		var params := fixed.duplicate()
		for k in free.size():
			var pr: Dictionary = free[k]
			params[pr.id] = LevelData.snap(pr, float(pr.min) + idx[k] * float(pr.step))
		var sim = LevelData.make_sim(lv)
		sim.setup(lv, params)
		sim.run_to_end()
		total += 1
		if sim.outcome.get("win", false):
			var score := 0.0
			var b: Dictionary = lv.world.get("basket", {})
			if "miss" in sim:
				score = absf(float(sim.miss))   # desk sims (desk_base.gd): distance from the target's middle
			elif "pos" in sim and not b.is_empty():
				score = absf(sim.pos.x - (float(b.x0) + float(b.x1)) * 0.5)
			wins.append({"p": params, "score": score})
		# next combination
		var k := 0
		while k < free.size():
			idx[k] += 1
			var pr: Dictionary = free[k]
			if float(pr.min) + idx[k] * float(pr.step) <= float(pr.max) + 1e-9:
				break
			idx[k] = 0
			k += 1
		if k == free.size():
			break
	wins.sort_custom(func(x, y): return x.score < y.score)
	print("%d of %d settings win (%.2f %%)" % [wins.size(), total, 100.0 * wins.size() / maxf(total, 1)])
	for i in mini(top, wins.size()):
		print("  %s   off-centre %.3f m" % [JSON.stringify(wins[i].p), wins[i].score])
	quit(0)
