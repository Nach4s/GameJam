extends SceneTree
## The jump's edge cases from the platformer skill (vendor/gamedev-skills, genres/platformer, Workflow step 6), run on
## the hero alone at the 60 Hz tick: the apex and the time to it within 5 % of the target, tap against hold, a press
## 1 tick before landing, a press released before landing, coyote N and N + 1 ticks after walking off an edge, no
## second jump out of the coyote window.
##   godot --headless --path godot --script res://tools/test_jump.gd
## Writes t,y of one full jump to the path given as --csv=<path>, if given.

const DT := 1.0 / 60.0
var H
var fails := 0


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _fresh(solids: Array = []) -> void:
	if H != null:
		H.free()
	H = load("res://scripts/hero.gd").new()
	root.add_child(H)
	H.solids = solids
	H.min_x = -100.0
	H.max_x = 100.0
	H.x_m = 0.0
	H.y_m = 0.0
	H.mode = "ground"


func _step(ctl: Dictionary = {}) -> void:
	H.tick(DT, ctl)


## jump from flat ground; held: ticks the key stays down (from the press tick on). Returns [apex, ticks to apex, ticks in air, log]
func _jump(held: int) -> Array:
	_fresh()
	var top := 0.0
	var t_top := 0
	var n := 0
	var log := PackedStringArray(["t,y"])
	_step({ jump = true, jump_held = held > 0 })
	while H.mode == "air" and n < 600:
		log.append("%.5f,%.6f" % [n * DT, H.y_m])
		if H.y_m > top:
			top = H.y_m
			t_top = n
		n += 1
		_step({ jump_held = n < held })
	return [top, t_top, n, log]


func _init() -> void:
	var want_h: float = load("res://scripts/hero.gd").JUMP_H
	var g: float = load("res://scripts/hero.gd").GRAVITY
	var want_t := sqrt(2.0 * want_h / g)

	var full := _jump(1000)
	_check(absf(full[0] - want_h) <= 0.05 * want_h, "full jump apex %.3f m, want %.2f (within 5%%)" % [full[0], want_h])
	_check(absf(full[1] * DT - want_t) <= 0.05 * want_t, "time to apex %.3f s, want %.3f" % [full[1] * DT, want_t])
	print("      airtime %.2f s" % (full[2] * DT))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--csv="):
			var f := FileAccess.open(a.trim_prefix("--csv="), FileAccess.WRITE)
			f.store_string("\n".join(full[3]) + "\n")
			f.close()
	var tap := _jump(1)
	var ratio: float = tap[0] / full[0]
	_check(ratio > 0.15 and ratio < 0.6, "tap hop %.2f m = %d%% of the full jump (skill range 15-60%%)" % [tap[0], ratio * 100.0])
	var mid := _jump(12)
	_check(mid[0] > tap[0] and mid[0] < full[0], "a 0.2 s hold lands between tap and full (%.2f m)" % mid[0])

	# a press 1 tick before landing jumps on the landing tick; a press released before landing is a short hop
	for case in [[true, "held"], [false, "released"]]:
		_fresh()
		_step({ jump = true, jump_held = true })
		var n := 0
		while H.mode == "air" and n < 600:
			var pred: float = H.y_m + H.vy * DT - 0.5 * g * DT * DT
			var landing_next: bool = H.vy < 0.0 and pred <= 0.0
			if landing_next:
				# this tick lands: the press arrives one tick before it
				break
			n += 1
			_step({ jump_held = true })
		_step({ jump = true, jump_held = true })       # pressed: the tick before the landing tick
		var landed_tick := 0
		var top := 0.0
		var fired := false
		for i in 200:
			_step({ jump_held = case[0] })
			if H.mode == "air" and H.vy > 0.0 and not fired:
				fired = true
				landed_tick = i
			top = maxf(top, H.y_m) if fired else top
			if fired and H.mode == "ground":
				break
		_check(fired and landed_tick == 0, "press 1 tick before landing (%s): jumps on the landing tick" % case[1])
		if case[0]:
			_check(absf(top - want_h) <= 0.05 * want_h, "  and is a full jump (%.2f m)" % top)
		else:
			_check(top < 0.6 * want_h, "  released before it fired: a short hop (%.2f m)" % top)

	# coyote: off a 1 m ledge, a press N ticks after leaving still jumps, N + 1 does not
	var coyote: int = load("res://scripts/hero.gd").COYOTE_TICKS
	for late in [coyote, coyote + 1]:
		_fresh([{ id = "box", x0 = -10.0, x1 = 0.0, top = 1.0, climb = false }])
		H.x_m = -0.05
		H.y_m = 1.0
		var off := -1
		for i in 120:
			var walked_off := off >= 0
			var press: bool = walked_off and i - off == late
			_step({ x = 1.0, jump = press, jump_held = press or (walked_off and i - off > late) })
			if off < 0 and H.mode == "air":
				off = i
			if press:
				break
		var jumped: bool = H.mode == "air" and H.vy > 1.0
		if late == coyote:
			_check(jumped, "coyote: a press %d ticks after walking off still jumps" % late)
			# and no second jump out of the same window
			for i in 3:
				_step({ x = 1.0, jump_held = true })
			var vy0: float = H.vy
			_step({ x = 1.0, jump = true, jump_held = true })
			_check(H.vy < vy0, "  a second press in the air does not jump again")
		else:
			_check(not jumped, "coyote: a press %d ticks after walking off does not jump" % late)

	if H != null:
		H.free()
	# Up at a climbable stack, from the floor: a low one is mantled or stepped onto, never climbed from below the floor;
	# a tall one is climbed. Each ends standing on the top.
	for h in [0.4, 0.8, 1.1, 2.0]:
		_fresh([{ id = "stack", x0 = 0.5, x1 = 1.2, top = h, climb = true }])
		H.x_m = 0.5 - H.HALF_W
		var low := 0.0
		var modes := {}
		for i in 600:
			_step({ x = 1.0, up = true })
			low = minf(low, H.y_m)
			modes[H.mode] = true
			if H.mode == "ground" and H.on == "stack":
				break
		_check(H.on == "stack" and absf(H.y_m - h) < 0.001, "up at a %.1f m stack: stands on it (y %.2f, on '%s')" % [h, H.y_m, H.on])
		_check(low >= -0.0001, "up at a %.1f m stack: never below the floor (lowest %.2f)" % [h, low])
		_check(modes.has("climb") == (h > H.CLIMB_REACH), "up at a %.1f m stack: %s" % [h, "climbs" if h > H.CLIMB_REACH else "no climb"])
	# Momentum: he speeds up and brakes by the sole's friction (mu g), and keeps his run in the air.
	var top: float = H.WALK_SPEED * H.PACE
	for mu in [H.SHOE_MU, 0.1]:
		_fresh()
		H.mu = mu
		var to_full := -1
		for i in 240:
			_step({ x = 1.0 })
			if to_full < 0 and H.vx >= top - 0.001:
				to_full = i + 1
		var want_ticks: int = int(ceil(top / (float(mu) * H.GRAVITY) * 60.0))
		_check(absi(to_full - want_ticks) <= 1, "mu %.1f: full pace in %d ticks (v / mu g = %d)" % [mu, to_full, want_ticks])
		var x0: float = H.x_m
		for i in 600:
			_step({})
			if H.vx == 0.0:
				break
		var slide: float = H.x_m - x0
		var want: float = top * top / (2.0 * float(mu) * H.GRAVITY)
		_check(absf(slide - want) < 0.05, "mu %.1f: slides %.2f m after letting go (v2 / 2 mu g = %.2f)" % [mu, slide, want])
	_fresh()
	for i in 60:
		_step({ x = 1.0 })
	_step({ x = 1.0, jump = true, jump_held = true })
	_check(H.mode == "air" and absf(H.vx - top) < 0.001, "a running jump keeps his pace (vx %.2f)" % H.vx)
	# Animation cancels: input ends the landing squash and the mantle's top pause early, never the physics.
	_fresh()
	H.y_m = 1.0
	H.mode = "air"
	var n := 0
	while H.mode == "air" and n < 200:
		_step({})
		n += 1
	var squash := 0
	while H._land > 0.0 and squash < 60:
		_step({ x = 1.0 })
		squash += 1
	_check(squash <= 3, "a step ends the landing squash in %d ticks (it shows %d without input)" % [squash, int(ceil(H._land_full * 60.0))])
	for cancel in [false, true]:
		_fresh([{ id = "stack", x0 = 0.5, x1 = 1.2, top = 0.8, climb = true }])
		H.x_m = 0.5 - H.HALF_W
		_step({ x = 1.0, up = true })
		var ticks := 1
		while H.mode == "mantle" and ticks < 300:
			_step({ x = 1.0 } if cancel else {})
			ticks += 1
		if not cancel:
			n = ticks
		else:
			_check(H.on == "stack" and ticks < n, "a step cuts the mantle's top pause: %d ticks, %d without input" % [ticks, n])
	_fresh([{ id = "stack", x0 = 0.5, x1 = 1.2, top = 0.8, climb = true }])
	H.x_m = 0.5 - H.HALF_W
	_step({ x = 1.0, up = true })
	var jumped := false
	for i in 120:
		var top_pause: bool = H.mode == "mantle" and H._mantle_d == 0.0
		_step({ jump = top_pause, jump_held = true })
		if H.mode == "air" and H.vy > 0.0:
			jumped = true
			break
	_check(jumped and H.x_m > 0.5, "a jump pressed on the top pause jumps off the stack at once")
	print("JUMP TEST: " + ("OK" if fails == 0 else "%d FAIL" % fails))
	quit(0 if fails == 0 else 1)
