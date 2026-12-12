extends "res://scripts/sims/sim_base.gd"
## Kinematics: a body launched from a platform must clear a wall and land in a basket.
##
## Parameters it reads (ids in the level JSON): angle (deg), speed (m/s), height (m, the platform),
## mass (kg), drag (air drag coefficient k, kg/m). With drag 0 the mass changes nothing; with drag > 0
## a heavier body flies farther. Quadratic drag: a = g - (k / m) |v| v.
##
## world: { width, height, gravity, launch_x,
##          wall:   { x, h, thick }          (optional)
##          basket: { x0, x1, h } }
## Outcome codes: "basket" (win), "wall", "short", "long", "timeout".

const COL_GROUND := Color("3b3f4a")
const COL_WALL := Color("8a5a36")
const COL_BASKET := Color("d8b36a")
const COL_BODY := Color("f2e6c9")
const COL_TRAIL := Color(0.95, 0.85, 0.55, 0.9)
const COL_AIM := Color(0.6, 0.85, 1.0, 0.8)

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var trail := PackedVector2Array()


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	var a := deg_to_rad(float(p.get("angle", 45.0)))
	pos = Vector2(float(world.get("launch_x", 0.5)), float(p.get("height", 0.0)))
	vel = Vector2(cos(a), sin(a)) * float(p.get("speed", 10.0))
	trail = PackedVector2Array([pos])


func step() -> void:
	if done:
		return
	var g := float(world.get("gravity", 9.8))
	var k := float(p.get("drag", 0.0))
	var m := maxf(float(p.get("mass", 1.0)), 0.001)
	var acc := Vector2(0.0, -g) - vel * vel.length() * (k / m)
	var prev := pos
	vel += acc * DT                  # semi-implicit Euler: stable and the same everywhere
	pos += vel * DT
	t += DT
	steps += 1
	if steps % 6 == 0:
		trail.append(pos)
	_check(prev)
	if done:
		trail.append(pos)


func _check(prev: Vector2) -> void:
	var w: Dictionary = world.get("wall", {})
	if not w.is_empty():
		var wx := float(w["x"])
		var th := float(w.get("thick", 0.3))
		if pos.x >= wx and pos.x <= wx + th and pos.y <= float(w["h"]):
			finish(false, "wall")
			return
	var b: Dictionary = world.get("basket", {})
	if not b.is_empty():
		var bh := float(b.get("h", 0.5))
		if prev.y > bh and pos.y <= bh:
			var f := (prev.y - bh) / maxf(prev.y - pos.y, 1e-6)
			var x := lerpf(prev.x, pos.x, f)
			if x >= float(b["x0"]) and x <= float(b["x1"]):
				pos = Vector2(x, bh)
				finish(true, "basket")
				return
	if pos.y <= 0.0:
		pos.y = 0.0
		var target := float(b.get("x0", 0.0)) if not b.is_empty() else 0.0
		finish(false, "short" if pos.x < target else "long")
		return
	if pos.x > bounds().size.x + 1.0:
		finish(false, "long")


func draw(view, running: bool) -> void:
	# ground: the full width of the view's area, never past it
	var gy: float = view.m2p(Vector2.ZERO).y
	view.draw_rect(Rect2(view.area.position.x, gy, view.area.size.x, view.mlen(0.6)), COL_GROUND)
	# platform
	var lx := float(world.get("launch_x", 0.5))
	var h := float(p.get("height", 0.0))
	if h > 0.0:
		var top: Vector2 = view.m2p(Vector2(lx - 0.35, h))
		view.draw_rect(Rect2(top, Vector2(view.mlen(0.7), view.mlen(h))), COL_GROUND.lightened(0.15))
	# wall
	var w: Dictionary = world.get("wall", {})
	if not w.is_empty():
		var top_left: Vector2 = view.m2p(Vector2(float(w["x"]), float(w["h"])))
		view.draw_rect(Rect2(top_left, Vector2(view.mlen(float(w.get("thick", 0.3))), view.mlen(float(w["h"])))), COL_WALL)
	# basket: a U open at the top
	var b: Dictionary = world.get("basket", {})
	if not b.is_empty():
		var x0 := float(b["x0"])
		var x1 := float(b["x1"])
		var bh := float(b.get("h", 0.5))
		var pts := PackedVector2Array([view.m2p(Vector2(x0, bh)), view.m2p(Vector2(x0 + 0.05, 0)),
			view.m2p(Vector2(x1 - 0.05, 0)), view.m2p(Vector2(x1, bh))])
		view.draw_polyline(pts, COL_BASKET, 3.0)
	# aim arrow (before launch): direction = angle, length = speed
	if not running:
		var a := deg_to_rad(float(p.get("angle", 45.0)))
		var tip := pos + Vector2(cos(a), sin(a)) * float(p.get("speed", 10.0)) * 0.12
		view.draw_line(view.m2p(pos), view.m2p(tip), COL_AIM, 2.0)
	# trail and body
	if running and trail.size() > 1:
		var px := PackedVector2Array()
		for q in trail:
			px.append(view.m2p(q))
		px.append(view.m2p(pos))
		view.draw_polyline(px, COL_TRAIL, 2.0)
	var r := 0.12 + 0.03 * sqrt(float(p.get("mass", 1.0)))
	view.draw_circle(view.m2p(pos), view.mlen(r), COL_BODY)


## The path of this run in metres, kept by the game as the ghost of the last try.
func ghost() -> PackedVector2Array:
	var g := trail.duplicate()
	g.append(pos)
	return g
