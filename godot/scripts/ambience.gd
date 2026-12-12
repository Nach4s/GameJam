extends RefCounted
## The fast life of a background, drawn by the game every frame (60 fps) over the baked 12 fps loop: rain at two
## depths, and per background its own movers (the floodplain: the corporate drone, pulses climbing the tether to the
## ring, the billboard's scan bar). Everything is in art px of the 640x360 field and a pure function of the time t,
## so it never drifts and needs no state. The baked loop leaves these out (art/bg_floodplain: index.html?fast=0).
##
##   var amb := Ambience.new("floodplain")
##   amb.draw_back(canvas, t)     after the backdrop, before the level
##   amb.draw_front(canvas, t)    over the level and the hero (the near rain)

const GROUND_Y := 308.0              # the walking line: drops end here and splash
const W := 640.0
const H := 360.0

const RAIN_FAR := Color("3e4c6c")
const RAIN_NEAR := Color("5a6a8e")
const SPLASH := Color("7486ac")
const CYAN := Color("8ae8f8")
const CYAN_DIM := Color("3aa8c0")
const DRONE_BODY := Color("34405c")
const DRONE_TOP := Color("6a7ca2")
const DRONE_WING := Color("4a5a7e")

var bg_name := ""
var rain := false
var _far: Array = []                 # [x0, y0, speed, length] per drop
var _near: Array = []


func _init(name: String = "") -> void:
	bg_name = name
	rain = name == "floodplain"
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 90:
		_far.append([rng.randf() * W, rng.randf() * H, rng.randf_range(230.0, 290.0), rng.randi_range(3, 4)])
	for i in 45:
		_near.append([rng.randf() * W, rng.randf() * H, rng.randf_range(380.0, 460.0), rng.randi_range(5, 7)])


## a sheet of drops falling with a slight slant; near drops splash on the walking line
func _rain(c: CanvasItem, t: float, drops: Array, col: Color, slant: float, splash: bool) -> void:
	var span := GROUND_Y + 24.0
	for d in drops:
		var fall: float = float(d[2]) * t
		var y := fposmod(float(d[1]) + fall, span) - 16.0
		var x := floorf(fposmod(float(d[0]) - fall * slant, W + 20.0) - 10.0)
		var top := floorf(y)
		var len: float = float(d[3])
		if top > GROUND_Y - 1.0:
			continue
		var bot := minf(top + len, GROUND_Y - 1.0)
		c.draw_rect(Rect2(x, top, 1, bot - top + 1.0), col)
		if splash and top + len >= GROUND_Y - 1.0:
			c.draw_rect(Rect2(x - 2, GROUND_Y - 2, 1, 1), SPLASH)
			c.draw_rect(Rect2(x + 2, GROUND_Y - 2, 1, 1), SPLASH)
			c.draw_rect(Rect2(x - 1, GROUND_Y - 1, 3, 1), col)


func draw_back(c: CanvasItem, t: float) -> void:
	if bg_name == "floodplain":
		# the billboard's scan bar, once every 4 s, top to bottom of its face
		var sy := 108.0 + floorf(fposmod(t / 4.0, 1.0) * 40.0)
		c.draw_rect(Rect2(411, sy, 139, 1), Color(0.55, 0.92, 1.0, 0.22))
		# pulses climbing the tether to the ring, one every second
		for k in 2:
			var p := fposmod(t / 2.0 + k * 0.5, 1.0)
			var y := floorf(216.0 - p * 154.0)
			c.draw_rect(Rect2(566, y, 2, 3), CYAN)
			c.draw_rect(Rect2(566, y + 3, 2, 3), CYAN_DIM)
		# the corporate drone, a slow loop over the floodplain, its belly lamp blinking
		var a := t / 8.0 * TAU
		var dx := floorf(350.0 + cos(a) * 46.0)
		var dy := floorf(58.0 + sin(a) * 9.0 + sin(t * 2.0) * 1.5)
		c.draw_circle(Vector2(dx, dy + 5), 6.0, Color(0.3, 0.85, 0.95, 0.035))
		c.draw_rect(Rect2(dx - 5, dy, 11, 3), DRONE_BODY)
		c.draw_rect(Rect2(dx - 4, dy, 9, 1), DRONE_TOP)
		c.draw_rect(Rect2(dx - 8, dy - 1, 4, 1), DRONE_WING)
		c.draw_rect(Rect2(dx + 5, dy - 1, 4, 1), DRONE_WING)
		c.draw_rect(Rect2(dx - 1, dy + 3, 3, 1), CYAN if fposmod(t, 1.0) < 0.5 else CYAN_DIM)
	if rain:
		_rain(c, t, _far, RAIN_FAR, 0.12, false)


func draw_front(c: CanvasItem, t: float) -> void:
	if rain:
		_rain(c, t, _near, RAIN_NEAR, 0.16, true)
