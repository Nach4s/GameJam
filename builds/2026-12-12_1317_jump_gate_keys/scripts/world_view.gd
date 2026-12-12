extends Node2D
## Draws a level's sim in metres on the art-pixel grid: a backdrop page (or a plain fill and a metre grid),
## the ghost of the last try, then the sim itself (sim.draw).
##
## main.gd puts this node in a SubViewport of ART_SIZE art px that is shown x2 with nearest filtering,
## so every position here is a whole art pixel: one art px = 2 screen px. Sprites are drawn 1:1.

const ART_SIZE := Vector2i(410, 340)  # the field in art px (820x680 on screen)
const PPM := 32                       # art px per metre: a 12 x 7 m world is 384 x 224 art px
const GROUND_PX := 52                 # art px below the world's y = 0 (the ground and what is under it)

const COL_BG := Color("161a24")
const COL_GRID := Color(1, 1, 1, 0.06)
const COL_GRID_TEXT := Color(1, 1, 1, 0.3)
const COL_GHOST := Color(1, 1, 1, 0.22)

var area := Rect2(Vector2.ZERO, Vector2(ART_SIZE))
var sim = null                        # a sim (scripts/sims), untyped: its methods are its own
var running := false
var ghost := PackedVector2Array()     # metres
var wall_h := NAN                     # the wall height as drawn while it sinks (metres); NAN = the level's
var ledge_h := NAN                    # the ledge height as drawn while it eases (metres); NAN = the param
var hide_body := false               # true while the body is still in the thrower's hand
var backdrop: Texture2D = null        # a page for the whole field, ART_SIZE px; null = plain fill and grid

var _scale := float(PPM)              # art px per metre
var _origin := Vector2.ZERO           # art px of the world point (0, 0)


## metres (y up) -> art px, snapped to whole pixels
func m2p(m: Vector2) -> Vector2:
	return (_origin + Vector2(m.x, -m.y) * _scale).round()


## the field's left and right edges in metres
func left_m() -> float:
	return (area.position.x - _origin.x) / _scale


func right_m() -> float:
	return (area.end.x - _origin.x) / _scale


func mlen(m: float) -> float:
	return roundf(m * _scale)


func _fit() -> void:
	if sim == null:
		return
	var b: Rect2 = sim.bounds()
	_scale = float(PPM)
	if b.size.x * _scale > area.size.x or b.size.y * _scale > area.size.y - GROUND_PX:
		_scale = float(PPM / 2)       # a world too big for the field: half scale, still whole px
		push_warning("world %s m does not fit at %d px/m" % [b.size, PPM])
	var left := roundf((area.size.x - b.size.x * _scale) * 0.5)
	_origin = Vector2(left - b.position.x * _scale, area.end.y - GROUND_PX + b.position.y * _scale)


func show_sim(s, is_running: bool) -> void:
	sim = s
	running = is_running
	_fit()
	queue_redraw()


func _draw() -> void:
	if backdrop != null:
		draw_texture(backdrop, area.position)
	else:
		draw_rect(area, COL_BG)
	if sim == null:
		return
	if backdrop == null:
		var b: Rect2 = sim.bounds()
		for i in range(int(ceil(b.size.x)) + 1):
			var x := b.position.x + i
			draw_line(m2p(Vector2(x, 0)), m2p(Vector2(x, b.size.y)), COL_GRID, -1.0)
		for j in range(int(ceil(b.size.y)) + 1):
			draw_line(m2p(Vector2(b.position.x, j)), m2p(Vector2(b.end.x, j)), COL_GRID, -1.0)
	if ghost.size() > 1:
		var px := PackedVector2Array()
		for q in ghost:
			px.append(m2p(q))
		draw_polyline(px, COL_GHOST, -1.0)
	sim.draw(self, running)
