extends Node2D
## Draws a level's sim in metres inside a pixel area: a metre grid, the ghost of the last try, then the sim
## itself (sim.draw). Later the grid and flat shapes can give way to art (pixelcore backdrops as PNG).

const COL_BG := Color("161a24")
const COL_GRID := Color(1, 1, 1, 0.06)
const COL_GRID_TEXT := Color(1, 1, 1, 0.3)
const COL_GHOST := Color(1, 1, 1, 0.22)

var area := Rect2(20, 20, 820, 680)   # where the world is drawn, px
var sim = null                        # a sim (scripts/sims), untyped: its methods are its own
var running := false
var ghost := PackedVector2Array()     # metres

var _scale := 60.0                    # px per metre
var _origin := Vector2.ZERO           # px of the world point (0, 0)


## metres (y up) -> px
func m2p(m: Vector2) -> Vector2:
	return _origin + Vector2(m.x, -m.y) * _scale


func mlen(m: float) -> float:
	return m * _scale


func _fit() -> void:
	if sim == null:
		return
	var b: Rect2 = sim.bounds()
	var pad := 30.0
	_scale = minf((area.size.x - 2 * pad) / b.size.x, (area.size.y - 2 * pad) / b.size.y)
	var used := b.size * _scale
	var left := area.position.x + (area.size.x - used.x) * 0.5
	var bottom := area.position.y + area.size.y - pad - (area.size.y - 2 * pad - used.y) * 0.5
	_origin = Vector2(left - b.position.x * _scale, bottom + b.position.y * _scale)


func show_sim(s, is_running: bool) -> void:
	sim = s
	running = is_running
	_fit()
	queue_redraw()


func _draw() -> void:
	draw_rect(area, COL_BG)
	if sim == null:
		return
	var b: Rect2 = sim.bounds()
	var font := ThemeDB.fallback_font
	for i in range(int(ceil(b.size.x)) + 1):
		var x := b.position.x + i
		draw_line(m2p(Vector2(x, 0)), m2p(Vector2(x, b.size.y)), COL_GRID, 1.0)
		draw_string(font, m2p(Vector2(x, 0)) + Vector2(-4, 26), "%d" % int(x), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_GRID_TEXT)
	for j in range(int(ceil(b.size.y)) + 1):
		draw_line(m2p(Vector2(b.position.x, j)), m2p(Vector2(b.end.x, j)), COL_GRID, 1.0)
	draw_string(font, area.position + Vector2(8, area.size.y - 8), "1 клетка = 1 м", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_GRID_TEXT)
	if ghost.size() > 1:
		var px := PackedVector2Array()
		for q in ghost:
			px.append(m2p(q))
		draw_polyline(px, COL_GHOST, 1.5)
	sim.draw(self, running)
