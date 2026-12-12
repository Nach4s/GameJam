extends "res://scripts/sims/desk_base.gd"
## Dynamics, friction: an eraser slides down a ruler leaning on the stack of books, on along the desk, and must stop
## in a chalk mark.
##
## The ruler-ramp leans on the stack's edge: its top is on the stack, so the stack's height is length · sin(angle)
## (the stack rises and falls with those two sliders, and the hero with it). The hero pushes the eraser off the top.
##   on the ramp:  a = g (sin θ − μ cos θ)      on the desk:  a = − μ g      (the same μ: rubber on wood)
##   it never moves if push = 0 and tan θ ≤ μ + 0.01 (static friction holds it); it stops where its speed reaches 0.
##   With no loss at the ramp's foot it stops at  x = edge + h / μ + v0² / (2 μ g),  h = L sin θ: mass cancels.
##
## Params (ids): angle (°), mu (μ, no unit), push (m/s, the push off the top), length (m, the ramp), mass (kg, locked:
## it changes nothing). world: { width, height, gravity, stack { x1 }, mark { x0, x1 }, wall { x, h, thick } }.
## Outcome codes: "mark" (win: its middle stops in x0..x1), "short" (stops before the mark, on the ramp or the desk),
## "long" (past the mark, or up against the ruler gate), "stuck" (never moves).
##
## Props (res://art/props, 32 art px per metre; plain shapes until they exist):
##   eraser.png       13 × 6 px   an eraser seen from the side (0.4 × 0.2 m), its bottom middle is the contact point;
##                                drawn turned along the ramp
##   ramp_ruler.png  128 × 4 px   a wooden ruler lying flat, seen edge-on (4 m × 0.12 m); drawn turned and cut to
##                                the ramp's length from its top end
##   chalk_mark.png   24 × 5 px   a chalk smear on the desk top with two short ticks at its ends (the mark,
##                                stretched to x0..x1); its bottom row is the desk line

const ERASER := Vector2(0.4, 0.2)      # m
const RAMP_THICK := 0.12               # m, the ruler's edge
const STUCK_WAIT := 0.6                # s shown before "stuck" ends the run
const STATIC_EXTRA := 0.01            # static friction is this much above μ: at tan θ ≈ μ it stays put, it does not crawl
const COL_ERASER := Color("e8879a")
const COL_RAMP := Color("c9a46a")

var on_ramp := true
var s := 0.0                           # m along the ramp from its top (on the ramp), or x on the desk
var v := 0.0                           # m/s along the path
var stuck := false


func angle() -> float:
	return deg_to_rad(float(p.get("angle", 30.0)))


func length() -> float:
	return float(p.get("length", 2.0))


func mu() -> float:
	return float(p.get("mu", 0.3))


## the ramp leans on the stack: its height is the ramp's top
func stack_h() -> float:
	return length() * sin(angle())


func stack_heights() -> Array:
	var out: Array = []
	var a_pr: Dictionary = _param("angle")
	var l_pr: Dictionary = _param("length")
	for a in _grid(a_pr):
		for l in _grid(l_pr):
			out.append(float(l) * sin(deg_to_rad(float(a))))
	out.sort()
	return out


func _param(id: String) -> Dictionary:
	for pr in level.get("params", []):
		if pr["id"] == id:
			return pr
	return {}


func _grid(pr: Dictionary) -> Array:
	if pr.is_empty():
		return [0.0]
	if pr.get("locked", false):
		return [float(pr["start"])]
	var out: Array = []
	var x := float(pr["min"])
	while x <= float(pr["max"]) + 1e-6:
		out.append(x)
		x += float(pr["step"])
	return out


func ramp_top() -> Vector2:
	return Vector2(ledge_end(), stack_h())


func ramp_foot() -> Vector2:
	return ramp_top() + Vector2(cos(angle()), -sin(angle())) * length()


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	on_ramp = true
	s = ERASER.x * 0.5                # it starts whole on the ramp, its back end at the stack's edge
	v = float(p.get("push", 0.0))
	stuck = v <= 0.0 and tan(angle()) <= mu() + STATIC_EXTRA
	pos = ramp_top() + Vector2(cos(angle()), -sin(angle())) * s
	trail = PackedVector2Array([pos])


func step() -> void:
	if done:
		return
	var g := gravity()
	var a := angle()
	t += DT
	steps += 1
	if stuck:
		if t >= STUCK_WAIT:
			_end("stuck")
		return
	var acc := g * (sin(a) - mu() * cos(a)) if on_ramp else -mu() * g
	var nv := v + acc * DT
	if nv <= 0.0 and acc < 0.0:
		v = 0.0                          # friction stops it; it never pushes it back up
		_end("")
		return
	v = nv
	s += v * DT
	if on_ramp and s >= length():
		var over := s - length()
		on_ramp = false
		s = ramp_foot().x + over         # no loss at the foot: the speed carries on along the desk
	pos = ramp_top() + Vector2(cos(a), -sin(a)) * s if on_ramp else Vector2(s, 0.0)
	add_trail()
	var w: Dictionary = world.get("wall", {})
	if not on_ramp and not w.is_empty() and pos.x + ERASER.x * 0.5 >= float(w.x):
		pos.x = float(w.x) - ERASER.x * 0.5
		v = 0.0
		_end("long")


func _end(code: String) -> void:
	trail.append(pos)
	var m: Dictionary = world.get("mark", {})
	var mid := (float(m.get("x0", 0.0)) + float(m.get("x1", 0.0))) * 0.5
	miss = pos.x - mid
	if code == "":
		if not on_ramp and pos.x >= float(m.x0) and pos.x <= float(m.x1):
			finish(true, "mark")
			return
		code = "short" if pos.x < float(m.x0) else "long"
	finish(false, code)


func draw_props(view, running: bool) -> void:
	var gy: float = view.m2p(Vector2.ZERO).y
	# the chalk mark on the desk top
	var m: Dictionary = world.get("mark", {})
	if not m.is_empty():
		var x0: float = view.m2p(Vector2(float(m.x0), 0)).x
		var x1: float = view.m2p(Vector2(float(m.x1), 0)).x
		var mt := _tex("chalk_mark")
		if mt != null:
			view.draw_texture_rect(mt, Rect2(x0, gy - mt.get_height() + 1, x1 - x0, mt.get_height()), false)
		else:
			view.draw_rect(Rect2(x0, gy - 1, x1 - x0, 2), COL_CHALK)
			view.draw_rect(Rect2(x0, gy - 4, 1, 4), COL_CHALK)
			view.draw_rect(Rect2(x1 - 1, gy - 4, 1, 4), COL_CHALK)
	# the ramp: a ruler from the stack's edge down to the desk (as shown: the stack eases, the ramp with it)
	var a := angle()
	var top := Vector2(ledge_end(), shown_stack_h(view))
	var u := Vector2(cos(a), -sin(a))
	var foot := top + u * length()
	var rt := _tex("ramp_ruler")
	if rt != null:
		var c: Vector2 = view.m2p(top)
		view.draw_set_transform(c, a, Vector2.ONE)
		view.draw_texture_rect_region(rt, Rect2(0, 0, view.mlen(length()), rt.get_height()),
			Rect2(0, 0, minf(view.mlen(length()), rt.get_width()), rt.get_height()))
		view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var n := Vector2(-u.y, u.x)
		var pts := PackedVector2Array([view.m2p(top), view.m2p(foot), view.m2p(foot - n * RAMP_THICK), view.m2p(top - n * RAMP_THICK)])
		view.draw_colored_polygon(pts, COL_RAMP)
	draw_trail(view, running)
	# the eraser: turned along the ramp while on it, flat on the desk
	var lift := top - ramp_top()             # it rides the easing stack in the preview
	var at := pos + (lift if on_ramp else Vector2.ZERO)
	var tilt := -a if on_ramp else 0.0
	var et := _tex("eraser")
	if et != null:
		var up := Vector2(-sin(tilt), cos(tilt)) * ERASER.y * 0.5
		draw_sprite(view, et, at + up, tilt)
	else:
		draw_tilted_box(view, at, ERASER.x, ERASER.y, tilt, COL_ERASER)
	# the push before the run: an arrow down the ramp, its length = push
	if not running and float(p.get("push", 0.0)) > 0.0:
		var tip := at + u * float(p.get("push", 0.0)) * 0.3 + Vector2(0, 0.3)
		view.draw_line(view.m2p(at + Vector2(0, 0.3)), view.m2p(tip), COL_AIM, -1.0)
