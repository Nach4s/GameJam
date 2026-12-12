extends "res://scripts/sims/desk_base.gd"
## Momentum, a collision: the hero flicks a coin along a notebook lying on the desk; it hits a second coin, and that one
## must stop in the marked cell.
##
##   both slide with kinetic friction: a = − μ g (the mass cancels)
##   coin 1 reaches coin 2 with  v1² = v² − 2 μ g d   (d: the gap; if v1 ≤ 0 it stops short: "miss")
##   the hit, momentum kept and the speed apart = e × the speed together (e: restitution, 0 = sticky, 1 = elastic):
##     u2 = (1 + e) m1 v1 / (m1 + m2)        u1 = (m1 − e m2) v1 / (m1 + m2)
##   coin 2 then stops  u2² / (2 μ g)  further on. With the same μ coin 1 (slower) never catches it again.
##
## Params (ids): m1 (g), m2 (g), speed (m/s, the flick), e (restitution), mu (μ, locked).
## world: { width, height, gravity, stack { x1, h }, coin1_x, coin2_x (m: the centres at the start),
##          notebook { x0, x1 }, cell { x0, x1 } (the target cell, on the notebook), wall { x, h, thick } }
## Outcome codes: "cell" (win: coin 2's centre stops in the cell), "short" (coin 2 stops before it), "long" (past it,
## or up against the ruler gate), "miss" (coin 1 never reaches coin 2).
##
## Props (res://art/props, 32 art px per metre; plain shapes until they exist):
##   coin_big.png     10 × 4 px   a coin lying flat seen nearly edge-on (shiny rim), for the heavier coin (≥ 6 g)
##   coin_small.png    8 × 3 px   the same, smaller, for a lighter coin
##   notebook.png    160 × 8 px   a squared notebook lying open on the desk, seen at a slant: a strip of paper with
##                                 the grid (one cell = 16 px = 0.5 m); stretched to notebook x0..x1, bottom row on
##                                 the desk line
##   cell_mark.png    16 × 8 px   a red pencil circle round one cell (drawn over cell x0..x1)

const R := 0.13                        # m, a coin's radius (the hit is when the centres are 2R apart)
const STRIP_H := 0.25                  # m, how tall the slanted notebook is drawn
const CELL := 0.5                      # m, the grid
const COL_COIN1 := Color("d9b44a")
const COL_COIN2 := Color("c0c4cc")
const COL_PAPER := Color("e9e6da")
const COL_GRID := Color(0.35, 0.5, 0.8, 0.6)
const COL_CELL := Color("d0463c")

var x1 := 0.0                          # coin centres, m
var x2 := 0.0
var v1 := 0.0                          # m/s
var v2 := 0.0
var hit := false


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	x1 = float(world.get("coin1_x", 2.0))
	x2 = float(world.get("coin2_x", 3.0))
	v1 = float(p.get("speed", 2.0))
	v2 = 0.0
	hit = false
	pos = Vector2(x2, STRIP_H * 0.4)
	trail = PackedVector2Array([pos])


func _slide(x: float, v: float, dec: float) -> Array:
	if v <= 0.0:
		return [x, 0.0]
	var nv := v - dec * DT
	if nv <= 0.0:
		return [x, 0.0]
	return [x + nv * DT, nv]


func step() -> void:
	if done:
		return
	t += DT
	steps += 1
	var dec := float(p.get("mu", 0.3)) * gravity()
	if v1 < 0.0:
		v1 = _back(v1, dec)
	else:
		var a := _slide(x1, v1, dec)
		x1 = a[0]
		v1 = a[1]
	var b := _slide(x2, v2, dec)
	x2 = b[0]
	v2 = b[1]
	if not hit and x1 >= x2 - 2.0 * R:
		x1 = x2 - 2.0 * R
		var m1 := float(p.get("m1", 5.0))
		var m2 := float(p.get("m2", 5.0))
		var e := float(p.get("e", 0.5))
		var u := v1
		v2 = (1.0 + e) * m1 * u / (m1 + m2)
		v1 = (m1 - e * m2) * u / (m1 + m2)
		hit = true
	if not hit and v1 <= 0.0:
		_end("miss")
		return
	if hit and v1 > 0.0 and x1 > x2 - 2.0 * R:
		x1 = x2 - 2.0 * R                 # e = 0: they ride together
	pos = Vector2(x2, STRIP_H * 0.4)
	add_trail()
	var w: Dictionary = world.get("wall", {})
	if not w.is_empty() and x2 + R >= float(w.x):
		x2 = float(w.x) - R
		pos.x = x2
		_end("long")
		return
	if hit and v2 <= 0.0 and v1 == 0.0:
		_end("")


## coin 1 bounced back (m1 < e m2): it slides back to the left and stops on its own
func _back(v: float, dec: float) -> float:
	var nv := v + dec * DT
	if nv >= 0.0:
		return 0.0
	x1 += nv * DT
	return nv


func _end(code: String) -> void:
	trail.append(pos)
	var c: Dictionary = world.get("cell", {})
	miss = x2 - (float(c.get("x0", 0.0)) + float(c.get("x1", 0.0))) * 0.5
	if code == "":
		if x2 >= float(c.x0) and x2 <= float(c.x1):
			finish(true, "cell")
			return
		code = "short" if x2 < float(c.x0) else "long"
	finish(false, code)


func draw_props(view, running: bool) -> void:
	var gy: float = view.m2p(Vector2.ZERO).y
	var nb: Dictionary = world.get("notebook", {})
	if not nb.is_empty():
		var l: float = view.m2p(Vector2(float(nb.x0), 0)).x
		var r: float = view.m2p(Vector2(float(nb.x1), 0)).x
		var h: float = view.mlen(STRIP_H)
		var nt := _tex("notebook")
		if nt != null:
			view.draw_texture_rect(nt, Rect2(l, gy - nt.get_height(), r - l, nt.get_height()), false)
		else:
			view.draw_rect(Rect2(l, gy - h, r - l, h), COL_PAPER)
			var x := float(nb.x0)
			while x <= float(nb.x1) + 1e-6:
				var px: float = view.m2p(Vector2(x, 0)).x
				view.draw_line(Vector2(px, gy - h), Vector2(px, gy), COL_GRID, -1.0)
				x += CELL
			view.draw_line(Vector2(l, gy - h * 0.5), Vector2(r, gy - h * 0.5), COL_GRID, -1.0)
	var c: Dictionary = world.get("cell", {})
	if not c.is_empty():
		var l: float = view.m2p(Vector2(float(c.x0), 0)).x
		var r: float = view.m2p(Vector2(float(c.x1), 0)).x
		var ct := _tex("cell_mark")
		if ct != null:
			view.draw_texture_rect(ct, Rect2(l, gy - ct.get_height(), r - l, ct.get_height()), false)
		else:
			view.draw_rect(Rect2(l, gy - view.mlen(STRIP_H), r - l, view.mlen(STRIP_H)), COL_CELL, false, 1.0)
	draw_trail(view, running)
	_draw_coin(view, x1, float(p.get("m1", 5.0)), COL_COIN1)
	_draw_coin(view, x2, float(p.get("m2", 5.0)), COL_COIN2)
	if not running:
		var at := Vector2(x1, 0.35)
		view.draw_line(view.m2p(at), view.m2p(at + Vector2(float(p.get("speed", 2.0)) * 0.25, 0)), COL_AIM, -1.0)


## a coin lying on the notebook, seen nearly edge-on; its size follows its mass (only drawn)
func _draw_coin(view, x: float, m: float, col: Color) -> void:
	var tex := _tex("coin_big" if m >= 6.0 else "coin_small")
	var c := Vector2(x, STRIP_H * 0.4)
	if tex != null:
		draw_sprite(view, tex, c)
	else:
		var rr := R * (0.8 + 0.04 * m)
		var ctr: Vector2 = view.m2p(c)
		var w: float = view.mlen(rr) * 2.0
		view.draw_rect(Rect2(ctr.x - w * 0.5, ctr.y - 1, w, 3), col)
		view.draw_rect(Rect2(ctr.x - w * 0.5 + 1, ctr.y - 2, w - 2, 1), col.lightened(0.35))
