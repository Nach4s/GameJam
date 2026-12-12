extends "res://scripts/sims/sim_base.gd"
## The frame every desk experiment after level 1 shares (levels 2+): the stack of books on the left, where the hero
## stands to start the experiment, the desk, and the ruler gate on the right (world.wall), closed until the level is
## solved. A sim extends this and adds its own physics (setup / step) and props (draw_props).
##
## world keys read here:
##   width, height (m, the world box; at most 12 × 7), gravity (m/s², 9.8 unless a sim reads a param),
##   stack: { x1 (m, the stack's right edge; the hero stands 0.35 m left of it), h (m, its height when the level
##            has no "height" param and the sim does not derive one) },
##   wall:  { x, h, thick } (m: the ruler gate; main.gd sinks it to OPEN_WALL_H once the level is solved).
##
## The stack, the desk and the ruler are drawn by world_view.gd (draw_stack, draw_desk, draw_ruler) as in level 1;
## the plain fallbacks here are only for a view without them.
## Every sim loads its own props through _tex(name) and falls back to plain shapes while a PNG is missing.

const COL_GROUND := Color("3b3f4a")
const COL_WALL := Color("8a5a36")
const COL_TRAIL := Color(0.95, 0.85, 0.55, 0.9)
const COL_AIM := Color(0.6, 0.85, 1.0, 0.8)
const COL_CHALK := Color(0.95, 0.95, 0.9, 0.9)
const COL_INK := Color("2b3550")
const BOOKS := 8                       # book0..book7, top of the stack first
const BOOK_JITTER := [0, -2, 1, -3, 0, -1, 2, -2, 1, -1]
const TRAIL_EVERY := 6                 # steps between trail points
static var _TEX := {}

var pos := Vector2.ZERO                # the moving body, metres (the ghost follows it)
var trail := PackedVector2Array()
var miss := 0.0                        # m: signed distance from the target's middle when the run ends (solve_level ranks by it)


# ---------------------------------------------------------------- the frame main.gd and hero.gd rely on

## The stack's height (m) for the current params: a "height" param if the level has one, else world.stack.h.
## A sim whose stack follows other params (level 2: the ramp leans on it) overrides this.
func stack_h() -> float:
	if p.has("height"):
		return float(p["height"])
	return float(world.get("stack", {}).get("h", 1.0))


## Every stack height the player can set (tools/test_levels.gd checks the closed gate from each).
func stack_heights() -> Array:
	return [stack_h()]


## Where the hero stands to start the experiment: on the stack, 0.35 m left of its edge.
func feet() -> Vector2:
	return Vector2(float(world.get("stack", {}).get("x1", 1.5)) - 0.35, stack_h())


func ledge_end() -> float:
	return feet().x + 0.35


## The solid things the hero walks on and runs into: [{ id, x0, x1, top, climb }], all standing on the desk.
## ledge, wall_h: the heights as shown now (they ease); NAN = the level's own. open: the level is solved.
func solids(ledge: float, wall_h: float, open: bool) -> Array:
	var out: Array = []
	var h := stack_h() if is_nan(ledge) else ledge
	if h > 0.0:
		out.append({ id = "stack", x0 = ledge_end() - STACK_W, x1 = ledge_end(), top = h, climb = true })
	var w: Dictionary = world.get("wall", {})
	if not w.is_empty():
		var wx := float(w.x)
		out.append({ id = "wall", x0 = wx, x1 = wx + float(w.get("thick", 0.3)),
			top = float(w.h) if is_nan(wall_h) else wall_h, climb = open })
	out.append_array(prop_solids(open))
	return out


## The sim's own solid props (a pencil case, a cup …). Override.
func prop_solids(_open: bool) -> Array:
	return []


func ghost() -> PackedVector2Array:
	var g := trail.duplicate()
	g.append(pos)
	return g


func gravity() -> float:
	return float(world.get("gravity", 9.8))


func add_trail() -> void:
	if steps % TRAIL_EVERY == 0:
		trail.append(pos)


# ---------------------------------------------------------------- drawing

## The whole level: stack, desk, the sim's props (draw_props), the ruler gate. Sims override draw_props.
func draw(view, running: bool) -> void:
	draw_stack(view)
	draw_desk(view)
	draw_props(view, running)
	draw_wall(view)


func draw_props(_view, _running: bool) -> void:
	pass


## the stack height as drawn: main.gd eases it to a new height (view.ledge_h)
func shown_stack_h(view) -> float:
	return stack_h() if is_nan(view.ledge_h) else float(view.ledge_h)


func draw_stack(view) -> void:
	if view.has_method("draw_stack"):
		view.draw_stack(ledge_end(), shown_stack_h(view))   # world_view.gd draws it the same for every level
		return
	var gy: float = view.m2p(Vector2.ZERO).y
	var h := shown_stack_h(view)
	if h <= 0.0:
		return
	var top_y: float = view.m2p(Vector2(0, h)).y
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


func draw_desk(view) -> void:
	if view.has_method("draw_desk"):
		view.draw_desk()
		return
	var gy: float = view.m2p(Vector2.ZERO).y
	var desk := _tex("desk")
	if desk != null:
		view.draw_texture_rect_region(desk, Rect2(view.area.position.x, gy, view.area.size.x, view.area.end.y - gy),
			Rect2(0, 0, minf(desk.get_width(), view.area.size.x), minf(desk.get_height(), view.area.end.y - gy)))
	else:
		view.draw_rect(Rect2(view.area.position.x, gy, view.area.size.x, view.mlen(0.6)), COL_GROUND)


## the ruler gate, standing on end; it sinks once the level is solved (view.wall_h)
func draw_wall(view) -> void:
	var w: Dictionary = world.get("wall", {})
	if w.is_empty():
		return
	var wh: float = float(w["h"]) if is_nan(view.wall_h) else float(view.wall_h)
	if view.has_method("draw_ruler"):
		view.draw_ruler(float(w["x"]), float(w.get("thick", 0.3)), wh)
		return
	var top_left: Vector2 = view.m2p(Vector2(float(w["x"]), wh))
	var size := Vector2(view.mlen(float(w.get("thick", 0.3))), view.mlen(wh))
	var ruler := _tex("ruler")
	if ruler != null:
		var src_h := minf(size.y, ruler.get_height())
		view.draw_texture_rect_region(ruler, Rect2(top_left, size), Rect2(0, 0, ruler.get_width(), src_h))
	else:
		view.draw_rect(Rect2(top_left, size), COL_WALL)


func draw_trail(view, running: bool) -> void:
	if not running or trail.size() < 2:
		return
	var px := PackedVector2Array()
	for q in trail:
		px.append(view.m2p(q))
	px.append(view.m2p(pos))
	view.draw_polyline(px, COL_TRAIL, -1.0)


## a box in metres turned by `angle` (radians, counter-clockwise) about its bottom middle `foot`
func draw_tilted_box(view, foot: Vector2, w: float, h: float, angle: float, col: Color) -> void:
	var u := Vector2(cos(angle), sin(angle))
	var n := Vector2(-u.y, u.x)
	var pts := PackedVector2Array([view.m2p(foot - u * w * 0.5), view.m2p(foot + u * w * 0.5),
		view.m2p(foot + u * w * 0.5 + n * h), view.m2p(foot - u * w * 0.5 + n * h)])
	view.draw_colored_polygon(pts, col)


## a sprite centred on `centre` (metres), turned by `angle` (radians, counter-clockwise), drawn 1:1
func draw_sprite(view, tex: Texture2D, centre: Vector2, angle := 0.0) -> void:
	var c: Vector2 = view.m2p(centre)
	view.draw_set_transform(c, -angle, Vector2.ONE)
	view.draw_texture(tex, -(tex.get_size() * 0.5).round())
	view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## a prop sprite from res://art/props, or null: then the plain shapes
func _tex(name: String) -> Texture2D:
	if not _TEX.has(name):
		var path := "res://art/props/%s.png" % name
		_TEX[name] = load(path) if ResourceLoader.exists(path) else null
	return _TEX[name]
