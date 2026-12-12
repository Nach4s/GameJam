extends "res://scripts/sims/sim_base.gd"
## Kinematics: a body launched from a platform must clear a wall and land in a basket.
##
## Parameters it reads (ids in the level JSON): angle (deg), speed (m/s), height (m, the platform),
## mass (kg), drag (air drag coefficient k, kg/m). With drag 0 the mass changes nothing; with drag > 0
## a heavier body flies farther. Quadratic drag: a = g - (k / m) |v| v.
##
## world: { width, height, gravity, launch_x,
##          hand:   [forward, up]            (optional, m: the thrower's hand from his feet; the body starts at
##                                            launch_x, height + up, and the hero stands at launch_x - forward)
##          wall:   { x, h, thick }          (optional)
##          basket: { x0, x1, h } }
## Outcome codes: "basket" (win), "wall", "short", "long", "timeout".

const COL_GROUND := Color("3b3f4a")
const COL_WALL := Color("8a5a36")
const COL_BASKET := Color("d8b36a")
const COL_BODY := Color("f2e6c9")
const COL_TRAIL := Color(0.95, 0.85, 0.55, 0.9)
const COL_AIM := Color(0.6, 0.85, 1.0, 0.8)
const BOOKS := 8                       # book0..book7, top of the stack first
const BOOK_JITTER := [0, -2, 1, -3, 0, -1, 2, -2, 1, -1]   # px: the books's right ends do not line up
const CUP_BODY := Vector2(26, 19)      # px: the cup's body in cup.png (26 × 19 at its bottom middle) = the basket
const BALLS := [9, 11, 13]             # px: ball<d>.png, 4 tumble frames of 16 px
static var _TEX := {}

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var trail := PackedVector2Array()


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	var a := deg_to_rad(float(p.get("angle", 45.0)))
	var hand: Array = world.get("hand", [0.0, 0.0])
	pos = Vector2(float(world.get("launch_x", 0.5)), float(p.get("height", 0.0)) + float(hand[1]))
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
	var gy: float = view.m2p(Vector2.ZERO).y
	var lx := float(world.get("launch_x", 0.5))
	var h := float(p.get("height", 0.0))
	var shown_h := h                    # the ledge as drawn: main.gd eases it to a new height (view.ledge_h)
	if world.has("hand") and not is_nan(view.ledge_h):
		shown_h = view.ledge_h
	# platform: with a thrower (world.hand) a stack of books from past the page edge to under his feet, the top book
	# at the ledge height; the stack goes on down behind the desk, so it eases up and down whole
	if world.has("hand") and shown_h > 0.0:
		var top_y: float = view.m2p(Vector2(0, shown_h)).y
		var right: float = view.m2p(Vector2(ledge_end(), 0)).x
		if _tex("book0") != null:
			var y := top_y
			var i := 0
			while y < gy and i < 64:
				var bt: Texture2D = _tex("book%d" % (i % BOOKS))
				view.draw_texture(bt, Vector2(right + BOOK_JITTER[i % BOOK_JITTER.size()] - bt.get_width(), y))
				y += bt.get_height()
				i += 1
		else:
			view.draw_rect(Rect2(view.area.position.x, top_y, right - view.area.position.x, gy - top_y), COL_GROUND.lightened(0.15))
	elif h > 0.0:
		var top: Vector2 = view.m2p(Vector2(lx - 0.35, h))
		view.draw_rect(Rect2(top, Vector2(view.mlen(0.7), view.mlen(h))), COL_GROUND.lightened(0.15))
	# the desk: its top board is the ground line, over the foot of the stack
	var desk := _tex("desk")
	if desk != null:
		view.draw_texture_rect_region(desk, Rect2(view.area.position.x, gy, view.area.size.x, view.area.end.y - gy),
			Rect2(0, 0, minf(desk.get_width(), view.area.size.x), minf(desk.get_height(), view.area.end.y - gy)))
	else:
		view.draw_rect(Rect2(view.area.position.x, gy, view.area.size.x, view.mlen(0.6)), COL_GROUND)
	# wall: a ruler standing on end, its top end up (the rest is under the desk)
	var w: Dictionary = world.get("wall", {})
	if not w.is_empty():
		var top_left: Vector2 = view.m2p(Vector2(float(w["x"]), float(w["h"])))
		var size := Vector2(view.mlen(float(w.get("thick", 0.3))), view.mlen(float(w["h"])))
		var ruler := _tex("ruler")
		if ruler != null:
			var src_h := minf(size.y, ruler.get_height())
			view.draw_texture_rect_region(ruler, Rect2(top_left, size), Rect2(0, 0, ruler.get_width(), src_h))
		else:
			view.draw_rect(Rect2(top_left, size), COL_WALL)
	# aim arrow (before launch): direction = angle, length = speed
	if not running:
		var a := deg_to_rad(float(p.get("angle", 45.0)))
		var tip := pos + Vector2(cos(a), sin(a)) * float(p.get("speed", 10.0)) * 0.12
		var lift := Vector2(0, shown_h - h)  # the arrow rides with the hand while the ledge eases
		view.draw_line(view.m2p(pos + lift), view.m2p(tip + lift), COL_AIM, -1.0)
	# trail and body
	if running and trail.size() > 1:
		var px := PackedVector2Array()
		for q in trail:
			px.append(view.m2p(q))
		px.append(view.m2p(pos))
		view.draw_polyline(px, COL_TRAIL, -1.0)
	if not view.hide_body:
		_draw_body(view, running)
	# the cup in front of the body: a ball that lands sinks into it
	# basket: a pencil cup, its body (CUP_BODY px at the bottom middle of the sprite) over x0..x1, h
	var b: Dictionary = world.get("basket", {})
	if not b.is_empty():
		var x0 := float(b["x0"])
		var x1 := float(b["x1"])
		var bh := float(b.get("h", 0.5))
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
			view.draw_polyline(pts, COL_BASKET, -1.0)


func _draw_body(view, running: bool) -> void:
	var r := 0.12 + 0.03 * sqrt(float(p.get("mass", 1.0)))
	# a paper ball: the sprite nearest its size, tumbling through its frames as it flies
	var d: float = view.mlen(r) * 2.0
	var best := ""
	for n in BALLS:
		if best == "" or absf(n - d) < absf(int(best.substr(4)) - d):
			best = "ball%d" % n
	var ball := _tex(best)
	if ball != null:
		var f := int(t * 10.0) % 4 if running else 0
		view.draw_texture_rect_region(ball, Rect2(view.m2p(pos) - Vector2(8, 8), Vector2(16, 16)), Rect2(f * 16, 0, 16, 16))
	else:
		view.draw_circle(view.m2p(pos), view.mlen(r), COL_BODY)


## a prop sprite from res://art/props (cut out of art/props by tools/cutout.gd), or null: then the plain shapes
func _tex(name: String) -> Texture2D:
	if not _TEX.has(name):
		var path := "res://art/props/%s.png" % name
		_TEX[name] = load(path) if ResourceLoader.exists(path) else null
	return _TEX[name]


## The way off the page after a win, as hero.gd run_route legs: down from the ledge, over or up the wall, over the
## basket, off the right edge (exit_x).
func exit_route(exit_x: float) -> Array:
	var legs: Array = []
	var h := float(p.get("height", 0.0))
	if world.has("hand") and h > 0.0:
		legs.append({ walk = ledge_end() - 0.15 })
		legs.append({ hop = Vector2(ledge_end() + 0.55, 0.0), clear = 0.25 })
	var w: Dictionary = world.get("wall", {})
	if not w.is_empty():
		var wx := float(w.x)
		var wh := float(w.h)
		var th := float(w.get("thick", 0.3))
		if wh > 1.0:                       # too high to hop: climb it, then jump down the far side
			legs.append({ climb = wx, top = wh, over = wx + th * 0.5 })
			legs.append({ hop = Vector2(wx + th + 0.6, 0.0), clear = 0.3 })
		else:
			legs.append({ walk = wx - 0.5 })
			legs.append({ hop = Vector2(wx + th + 0.5, 0.0), clear = wh + 0.35 })
	var b: Dictionary = world.get("basket", {})
	if not b.is_empty():
		legs.append({ walk = float(b.x0) - 0.45 })
		legs.append({ hop = Vector2(float(b.x1) + 0.45, 0.0), clear = float(b.get("h", 0.5)) + 0.35 })
	legs.append({ walk = exit_x })
	return legs


## The right end of the ledge under the thrower, metres.
func ledge_end() -> float:
	return feet().x + 0.35


## Where the thrower stands (metres): his feet. Without world.hand: the launch point on the platform.
func feet() -> Vector2:
	var hand: Array = world.get("hand", [0.0, 0.0])
	return Vector2(float(world.get("launch_x", 0.5)) - float(hand[0]), float(p.get("height", 0.0)))


## The path of this run in metres, kept by the game as the ghost of the last try.
func ghost() -> PackedVector2Array:
	var g := trail.duplicate()
	g.append(pos)
	return g
