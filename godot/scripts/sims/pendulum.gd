extends "res://scripts/sims/desk_base.gd"
## Oscillations, a pendulum: a weight on a thread hangs from a hook; the hero pulls it aside and lets go, scissors cut
## the thread when it swings through the cut angle, and the weight flies on into a cup.
##
##   the swing, exact (not the small-angle sine):  θ'' = − (g / L) sin θ      θ from the vertical, + to the right
##   it starts at θ = − release angle (to the left, towards the stack), at rest; the thread is cut on the first swing
##   to the right when θ reaches the cut angle. The weight then flies off along the tangent,
##     v = L θ' (cos θ, sin θ),  with g and no air drag. Mass cancels everywhere.
##
## Params (ids): length (m, the thread), release (°), cut (°, + right of the vertical), mass (kg, changes nothing),
## g (m/s², locked). world: { width, height, stack { x1, h }, pivot [x, y] (m, the hook), cup { x0, x1, h },
##                           wall { x, h, thick } }
## Outcome codes: "cup" (win: falls in through the cup's top), "short" (lands before it), "long" (past it), "wall" (hits
## the ruler gate), "nocut" (the weight turns back before it reaches the cut angle: the scissors never close).
##
## Props (res://art/props, 32 art px per metre; plain shapes until they exist):
##   weight.png    10 × 12 px  a brass weight with a hook on top (its middle is the weight's centre)
##   hook.png      24 × 10 px  a hatched bracket on the page's top with a hook under it (the hook's tip at its bottom
##                             middle = the pivot)
##   scissors.png  32 × 16 px  scissors, two frames of 16 × 16: open, closed; drawn at the cut point on the thread
##   cup.png       the pencil cup of level 1 (its body CUP_BODY px over x0..x1)

const COL_THREAD := Color(0.9, 0.9, 0.85, 0.9)
const COL_WEIGHT := Color("c9a03c")
const COL_SCISSORS := Color("b8c2d0")
const COL_CUP := Color("d8b36a")
const BOB_R := 0.15                    # m, drawn
const CUP_BODY := Vector2(26, 19)      # px: the cup's body in cup.png (as projectile.gd)

var theta := 0.0                       # rad
var omega := 0.0                       # rad/s
var cut := false
var cut_at := Vector2.ZERO             # where the thread was cut (m)
var vel := Vector2.ZERO
var swung_right := false


func g() -> float:
	return float(p.get("g", world.get("gravity", 9.8)))


func pivot() -> Vector2:
	var pv: Array = world.get("pivot", [4.5, 6.0])
	return Vector2(float(pv[0]), float(pv[1]))


func length() -> float:
	return float(p.get("length", 2.0))


func cut_angle() -> float:
	return deg_to_rad(float(p.get("cut", 0.0)))


func bob_at(th: float) -> Vector2:
	return pivot() + Vector2(sin(th), -cos(th)) * length()


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	theta = -deg_to_rad(float(p.get("release", 30.0)))
	omega = 0.0
	cut = false
	swung_right = false
	pos = bob_at(theta)
	trail = PackedVector2Array([pos])


func step() -> void:
	if done:
		return
	t += DT
	steps += 1
	if not cut:
		_swing()
	else:
		var prev := pos
		vel += Vector2(0.0, -g()) * DT
		pos += vel * DT
		_check(prev)
	add_trail()


func _swing() -> void:
	var prev := theta
	omega += -(g() / length()) * sin(theta) * DT
	theta += omega * DT
	if omega > 0.0:
		swung_right = true
	var c := cut_angle()
	if omega > 0.0 and prev < c and theta >= c:
		# the scissors close: the weight leaves along the tangent at the cut angle
		theta = c
		cut = true
		pos = bob_at(c)
		cut_at = pos
		vel = Vector2(cos(c), sin(c)) * length() * omega
		trail.append(pos)
		return
	pos = bob_at(theta)
	if swung_right and omega <= 0.0:
		_end("nocut")


func _check(prev: Vector2) -> void:
	var w: Dictionary = world.get("wall", {})
	if not w.is_empty():
		var wx := float(w.x)
		if pos.x >= wx and pos.x <= wx + float(w.get("thick", 0.3)) and pos.y <= float(w.h):
			_end("wall")
			return
	var b: Dictionary = world.get("cup", {})
	var bh := float(b.get("h", 0.6))
	if prev.y > bh and pos.y <= bh:
		var f := (prev.y - bh) / maxf(prev.y - pos.y, 1e-6)
		var x := lerpf(prev.x, pos.x, f)
		if x >= float(b.x0) and x <= float(b.x1):
			pos = Vector2(x, bh)
			_end("cup")
			return
	if pos.y <= 0.0:
		pos.y = 0.0
		_end("short" if pos.x < float(b.x0) else "long")
		return
	if pos.x > bounds().size.x + 1.0:
		_end("long")


func _end(code: String) -> void:
	trail.append(pos)
	var b: Dictionary = world.get("cup", {})
	miss = pos.x - (float(b.get("x0", 0.0)) + float(b.get("x1", 0.0))) * 0.5
	finish(code == "cup", code)


func prop_solids(_open: bool) -> Array:
	var b: Dictionary = world.get("cup", {})
	if b.is_empty():
		return []
	return [{ id = "cup", x0 = float(b.x0), x1 = float(b.x1), top = float(b.get("h", 0.6)), climb = false }]


func draw_props(view, running: bool) -> void:
	var gy: float = view.m2p(Vector2.ZERO).y
	var pv := pivot()
	# the hook
	var hk := _tex("hook")
	if hk != null:
		view.draw_texture(hk, view.m2p(pv) - Vector2(hk.get_width() * 0.5, hk.get_height()).round())
	else:
		var a: Vector2 = view.m2p(pv + Vector2(-0.4, 0.15))
		view.draw_rect(Rect2(a, Vector2(view.mlen(0.8), 2)), COL_THREAD)
		for i in 5:
			view.draw_line(a + Vector2(i * 5 + 2, 0), a + Vector2(i * 5 + 6, -4), COL_THREAD, -1.0)
		view.draw_line(a + Vector2(view.mlen(0.4), 2), view.m2p(pv), COL_THREAD, -1.0)
	# the cut angle: a faint ray from the hook, the scissors where it meets the thread's arc
	var c := cut_angle()
	var cut_pt := bob_at(c) if not cut else cut_at
	if not running:
		view.draw_line(view.m2p(pv), view.m2p(pv + Vector2(sin(c), -cos(c)) * (length() + 0.3)), Color(1, 1, 1, 0.18), -1.0)
	# the thread: to the weight while it swings; once cut, the stub left on the hook
	var thread_end := pos if not cut else pv + (cut_at - pv) * 0.6
	view.draw_line(view.m2p(pv), view.m2p(thread_end), COL_THREAD, -1.0)
	var sc := _tex("scissors")
	var sc_at := pv + (cut_pt - pv) * 0.6
	if sc != null:
		view.draw_texture_rect_region(sc, Rect2(view.m2p(sc_at) - Vector2(8, 8), Vector2(16, 16)),
			Rect2(16 if cut else 0, 0, 16, 16))
	else:
		var sp: Vector2 = view.m2p(sc_at)
		var open := 0.0 if cut else 3.0
		view.draw_line(sp + Vector2(-6, -open), sp + Vector2(4, 0), COL_SCISSORS, -1.0)
		view.draw_line(sp + Vector2(-6, open), sp + Vector2(4, 0), COL_SCISSORS, -1.0)
	draw_trail(view, running)
	# the weight
	var wt := _tex("weight")
	if wt != null:
		draw_sprite(view, wt, pos)
	else:
		view.draw_circle(view.m2p(pos), view.mlen(BOB_R), COL_WEIGHT)
	# the cup in front of the weight: one that lands sinks into it
	var b: Dictionary = world.get("cup", {})
	if not b.is_empty():
		var x0 := float(b.x0)
		var x1 := float(b.x1)
		var bh := float(b.get("h", 0.6))
		var cup := _tex("cup")
		if cup != null:
			var sx: float = (view.m2p(Vector2(x1, 0)).x - view.m2p(Vector2(x0, 0)).x) / CUP_BODY.x
			var sy: float = view.mlen(bh) / CUP_BODY.y
			var cw := roundf(cup.get_width() * sx)
			var ch := roundf(cup.get_height() * sy)
			view.draw_texture_rect(cup, Rect2(view.m2p(Vector2(x0, 0)).x - roundf((cup.get_width() - CUP_BODY.x) * 0.5 * sx), gy - ch, cw, ch), false)
		else:
			var pts := PackedVector2Array([view.m2p(Vector2(x0, bh)), view.m2p(Vector2(x0 + 0.05, 0)),
				view.m2p(Vector2(x1 - 0.05, 0)), view.m2p(Vector2(x1, bh))])
			view.draw_polyline(pts, COL_CUP, -1.0)
