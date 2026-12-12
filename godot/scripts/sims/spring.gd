extends "res://scripts/sims/desk_base.gd"
## Energy, a spring: the spring out of a pen, lying on the stack of books and tilted up, shoots a ball onto the top of a
## pencil case standing on the desk.
##
##   the spring's energy goes into the ball's speed and into lifting it along the spring's stroke:
##     ½ k x² = ½ m v² + m g x sin θ     →     v = √(k x² / m − 2 g x sin θ)      (no speed if that is ≤ 0)
##   then free flight with g (no air drag); the ball sticks where it lands (a paper ball does not bounce).
##
## Params (ids): k (N/m), x (cm, the compression), mass (g), angle (°), shelf (m, the case's height; locked).
## world: { width, height, gravity, stack { x1, h }, case { x0, x1 } (its top = the shelf param), wall { x, h, thick } }
## Outcome codes: "shelf" (win: lands on the case's top), "short" (hits the desk before it, or its side), "long" (lands
## past it, or hits the ruler gate), "weak" (the spring cannot even push the ball out).
##
## Props (res://art/props, 32 art px per metre; plain shapes until they exist):
##   pen.png           24 × 6 px   a ballpoint pen's lower half, open, seen from the side; the spring sticks out of its
##                                 right end (0.6 m, drawn turned by the angle, its back end on the stack's top corner)
##   spring.png        12 × 6 px   the pen's coil spring, uncompressed (drawn squeezed along its length by x)
##   ball9/11/13.png   the paper balls of level 1 (16 px tumble frames)
##   pencil_case.png   48 × 26 px  a zipped pencil case standing on the desk (1.5 m × 0.8 m), its top flat (the shelf);
##                                 stretched to case x0..x1 and the shelf height

const BALL_R := 0.15                   # m (only drawn: the ball is a point in the physics)
const SPRING_LEN := 0.4                # m, uncompressed
const PEN_LEN := 0.6                   # m, the pen's body: from the stack's edge, tilted up by the angle
const PEN_LIFT := 0.08                 # m, the pen's axis over the top book
const WEAK_WAIT := 0.6                 # s shown before "weak" ends the run
const COL_CASE := Color("4f7cc0")
const COL_PEN := Color("3a6fd8")
const COL_SPRING := Color("c8c8d0")
const COL_BALL := Color("f2e6c9")
const BALLS := [9, 11, 13]

var vel := Vector2.ZERO
var weak := false


func angle() -> float:
	return deg_to_rad(float(p.get("angle", 45.0)))


func shelf_h() -> float:
	return float(p.get("shelf", 0.8))


## the pen's back end: on the stack's top right corner, where it rests
func tail() -> Vector2:
	return Vector2(ledge_end(), stack_h() + PEN_LIFT)


## the spring's mouth, uncompressed: the ball leaves from here
func muzzle() -> Vector2:
	return tail() + Vector2(cos(angle()), sin(angle())) * (PEN_LEN + SPRING_LEN)


## the launch speed from the energy balance, m/s (0: the spring is too weak)
func launch_speed() -> float:
	var k := float(p.get("k", 200.0))
	var x := float(p.get("x", 5.0)) / 100.0
	var m := maxf(float(p.get("mass", 20.0)) / 1000.0, 1e-6)
	var v2 := k * x * x / m - 2.0 * gravity() * x * sin(angle())
	return sqrt(v2) if v2 > 0.0 else 0.0


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	pos = muzzle()
	var v0 := launch_speed()
	weak = v0 <= 0.0
	vel = Vector2(cos(angle()), sin(angle())) * v0
	trail = PackedVector2Array([pos])


func step() -> void:
	if done:
		return
	t += DT
	steps += 1
	if weak:
		if t >= WEAK_WAIT:
			_end("weak")
		return
	var prev := pos
	vel += Vector2(0.0, -gravity()) * DT
	pos += vel * DT
	add_trail()
	_check(prev)


func _check(prev: Vector2) -> void:
	var c: Dictionary = world.get("case", {})
	var x0 := float(c.get("x0", 0.0))
	var x1 := float(c.get("x1", 0.0))
	var top := shelf_h()
	# its top, crossed going down
	if prev.y > top and pos.y <= top:
		var f := (prev.y - top) / maxf(prev.y - pos.y, 1e-6)
		var x := lerpf(prev.x, pos.x, f)
		if x >= x0 and x <= x1:
			pos = Vector2(x, top)
			_end("shelf")
			return
	# its left side, crossed going right below the top
	if prev.x < x0 and pos.x >= x0 and pos.y < top:
		pos.x = x0
		_end("short")
		return
	var w: Dictionary = world.get("wall", {})
	if not w.is_empty() and pos.x >= float(w.x) and pos.y <= float(w.h):
		pos.x = float(w.x)
		_end("long")
		return
	if pos.y <= 0.0:
		pos.y = 0.0
		_end("short" if pos.x < x0 else "long")
		return
	if pos.x > bounds().size.x + 1.0:
		_end("long")


func _end(code: String) -> void:
	trail.append(pos)
	var c: Dictionary = world.get("case", {})
	miss = pos.x - (float(c.get("x0", 0.0)) + float(c.get("x1", 0.0))) * 0.5
	finish(code == "shelf", code)


func prop_solids(_open: bool) -> Array:
	var c: Dictionary = world.get("case", {})
	if c.is_empty():
		return []
	return [{ id = "case", x0 = float(c.x0), x1 = float(c.x1), top = shelf_h(), climb = false }]


func draw_props(view, running: bool) -> void:
	var gy: float = view.m2p(Vector2.ZERO).y
	var lift := Vector2(0, shown_stack_h(view) - stack_h())   # the launcher rides the easing stack
	var a := angle()
	var u := Vector2(cos(a), sin(a))
	# the pen rests on the stack's top corner, tilted up: its front end is the spring's base
	var squeeze := 0.0 if running else float(p.get("x", 5.0)) / 100.0 * 4.0   # shown 4× so a few cm read
	var spring_len := maxf(SPRING_LEN - squeeze, 0.08)
	var back := tail() + lift
	var base := back + u * PEN_LEN
	var pen := _tex("pen")
	if pen != null:
		draw_sprite(view, pen, back + u * PEN_LEN * 0.5, a)
	else:
		draw_tilted_box(view, back + u * PEN_LEN * 0.5 + Vector2(u.y, -u.x) * 0.06, PEN_LEN, 0.12, a, COL_PEN)
	var sp := _tex("spring")
	if sp != null:
		var c: Vector2 = view.m2p(base)
		view.draw_set_transform(c, -a, Vector2.ONE)
		view.draw_texture_rect(sp, Rect2(0, -sp.get_height() * 0.5, view.mlen(spring_len), sp.get_height()), false)
		view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var n := Vector2(-u.y, u.x) * 0.06
		var pts := PackedVector2Array()
		var coils := 8
		for i in coils + 1:
			var side := 0.0 if i == 0 or i == coils else (1.0 if i % 2 == 1 else -1.0)
			var q := base + u * spring_len * i / coils + n * side
			pts.append(view.m2p(q))
		view.draw_polyline(pts, COL_SPRING, -1.0)
	# the pencil case, its top the shelf
	var cs: Dictionary = world.get("case", {})
	if not cs.is_empty():
		var tl: Vector2 = view.m2p(Vector2(float(cs.x0), shelf_h()))
		var br: Vector2 = view.m2p(Vector2(float(cs.x1), 0))
		var ct := _tex("pencil_case")
		if ct != null:
			view.draw_texture_rect(ct, Rect2(tl, Vector2(br.x - tl.x, gy - tl.y)), false)
		else:
			view.draw_rect(Rect2(tl, Vector2(br.x - tl.x, gy - tl.y)), COL_CASE)
			view.draw_line(tl + Vector2(2, 2), Vector2(br.x - 2, tl.y + 2), COL_CASE.lightened(0.4), -1.0)
	draw_trail(view, running)
	# aim before the run: direction = angle, length = the launch speed
	var at := pos if running else base + u * spring_len   # before the run: on the squeezed spring's tip
	if not running:
		view.draw_line(view.m2p(at), view.m2p(at + u * launch_speed() * 0.12), COL_AIM, -1.0)
	_draw_ball(view, at, running)


func _draw_ball(view, at: Vector2, running: bool) -> void:
	var d: float = view.mlen(BALL_R) * 2.0
	var best := 0
	for n in BALLS:
		if best == 0 or absf(n - d) < absf(best - d):
			best = n
	var ball := _tex("ball%d" % best)
	var centre := at + Vector2(0, BALL_R * 0.5)
	if ball != null:
		var f := int(t * 10.0) % 4 if running and not done else 0
		view.draw_texture_rect_region(ball, Rect2(view.m2p(centre) - Vector2(8, 8), Vector2(16, 16)), Rect2(f * 16, 0, 16, 16))
	else:
		view.draw_circle(view.m2p(centre), view.mlen(BALL_R), COL_BALL)
