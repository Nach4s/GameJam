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
	rain = bool(preload("res://scripts/locations.gd").row(name).get("rain", false))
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
	elif bg_name == "freightyard":
		_freightyard(c, t)
	elif bg_name == "junkyard":
		_junkyard(c, t)
	elif bg_name == "sortingplant":
		_sortingplant(c, t)
	elif bg_name == "launchshaft":
		_launchshaft(c, t)
	elif bg_name == "tether":
		_tether(c, t)
	elif bg_name == "station":
		_station(c, t)
	if rain:
		_rain(c, t, _far, RAIN_FAR, 0.12, false)


## a hash of an integer to 0..1: steady per-event randomness that needs no state
static func _h(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + 4.1) * 43758.5453, 1.0)


## the freight yard: cars' lights on the far road, the gantry's trolley with its hook, the signal, moths at the
## floodlights (one of which falters now and then), the stack's aviation lamp
func _freightyard(c: CanvasItem, t: float) -> void:
	# headlights and tail lights along the far road through the city (y 238), both ways
	for i in 5:
		var sp := 26.0 + _h(i) * 18.0
		var dir := 1.0 if i % 2 == 0 else -1.0
		var x := fposmod(_h(i + 10) * 700.0 + t * sp * dir, 700.0) - 30.0
		var y := 238.0 + float(i % 2)
		c.draw_rect(Rect2(floorf(x), y, 2, 1), Color("ffe0a0") if dir > 0 else Color("e63946"))
		c.draw_rect(Rect2(floorf(x) - 4.0 * dir, y, 1, 1), Color(1.0, 0.85, 0.5, 0.35))
	# the gantry's trolley: across the beam and back every 16 s, easing at the ends; the hook a little behind it
	var u := 0.5 - 0.5 * cos(t / 16.0 * TAU)
	var tx := floorf(236.0 + u * 170.0)
	var sway := sin(t / 16.0 * TAU) * -3.0
	c.draw_rect(Rect2(tx - 6, 104, 13, 4), Color("3e3428"))
	c.draw_rect(Rect2(tx - 6, 104, 13, 1), Color("6a5420"))
	var hy := 150.0 + sin(t * 0.7) * 2.0
	c.draw_line(Vector2(tx, 108), Vector2(tx + sway, hy), Color("1e181c"), 1.0)
	c.draw_rect(Rect2(floorf(tx + sway) - 3, floorf(hy), 7, 3), Color("2c2428"))
	c.draw_rect(Rect2(floorf(tx + sway) - 1, floorf(hy) + 3, 3, 3), Color("3e3438"))
	# the signal: green, then red for 3 s of every 11
	var red := fposmod(t, 11.0) > 8.0
	c.draw_rect(Rect2(495, 209, 5, 4), Color("e63946") if red else Color("4ade80"))
	c.draw_circle(Vector2(497.5, 211), 7.0, Color(0.9, 0.25, 0.3, 0.06) if red else Color(0.3, 0.9, 0.5, 0.05))
	# the left floodlight falters: a few short dips every ~9 s
	var k := int(t / 9.0)
	var ph := fposmod(t, 9.0) - _h(k) * 5.0
	if ph > 0.0 and ph < 0.6 and fposmod(ph * 13.0, 1.0) < 0.5:
		c.draw_rect(Rect2(38, 40, 37, 10), Color(0.1, 0.07, 0.05, 0.55))
	# moths round both floodlights
	for i in 8:
		var cx := 56.0 if i < 4 else 575.0
		var cy := 48.0 if i < 4 else 41.0
		var a := t * (1.6 + _h(i) * 1.4) + _h(i + 3) * TAU
		var r := 9.0 + _h(i + 6) * 10.0
		c.draw_rect(Rect2(floorf(cx + cos(a) * r), floorf(cy + 6.0 + sin(a * 1.7) * r * 0.45), 1, 1), Color(1.0, 0.86, 0.6, 0.8))
	# the stack's aviation lamp: a slow blink
	if fposmod(t, 2.0) > 1.0:
		c.draw_rect(Rect2(135, 68, 6, 4), Color("2a2026"))


## the scrapyard: both cranes' hooks swinging on their cables, crows crossing, dust along the ground, a welder's
## flashes and sparks at the bales, the sign's tube stuttering now and then
func _junkyard(c: CanvasItem, t: float) -> void:
	# the big crane's hook: a pendulum under the trolley; the far one smaller and slower
	for hk in [[305.0, 57.0, 84.0, 3.0, 3.2, Color("1a161a"), Color("6a5a4c"), 1.0], [600.0, 91.0, 68.0, 2.0, 4.0, Color("2a2830"), Color("5a4e46"), 0.7]]:
		var a: float = sin(t / float(hk[4]) * TAU) * float(hk[3]) / float(hk[2])
		var end := Vector2(float(hk[0]) + sin(a) * float(hk[2]), float(hk[1]) + cos(a) * float(hk[2]))
		# the cable: one whole px per row (a thin line at a fractional x breaks into dashes on the art grid)
		var top := Vector2(hk[0], hk[1])
		for y in range(int(top.y), int(end.y)):
			var x := floorf(lerpf(top.x, end.x, (float(y) - top.y) / (end.y - top.y)))
			c.draw_rect(Rect2(x, y, 1, 1), hk[5])
		# the block and the hook, lit along the top so they read against the grey sky
		var s: float = hk[7]
		var bx := floorf(end.x)
		var by := floorf(end.y)
		var w := 3.0 if s < 1.0 else 4.0
		c.draw_rect(Rect2(bx - w, by, w * 2 + 1, 5.0 * s + 1), hk[6])
		c.draw_rect(Rect2(bx - w, by, w * 2 + 1, 1), Color(hk[6]).lightened(0.35))
		c.draw_rect(Rect2(bx - w, by + 5.0 * s, w * 2 + 1, 1), Color(hk[5]))
		var hy := by + 5.0 * s + 1
		c.draw_rect(Rect2(bx, hy, 1, 3), hk[6])
		c.draw_rect(Rect2(bx - 2, hy + 3, 3, 1), hk[6])
		c.draw_rect(Rect2(bx - 2, hy + 1, 1, 2), hk[6])
	# crows: three, crossing high from the right every ~14 s, wings up and down
	for i in 3:
		var p := fposmod(t / 14.0 + _h(i) * 0.6, 1.0)
		var bx := floorf(680.0 - p * 760.0 + i * 14.0)
		var by := floorf(70.0 + i * 9.0 + sin(t * 1.3 + i) * 4.0)
		var up := fposmod(t * 3.0 + i * 0.3, 1.0) < 0.5
		var col := Color("1c1a20")
		c.draw_rect(Rect2(bx, by, 2, 1), col)
		c.draw_rect(Rect2(bx - 2, by - (1 if up else -1), 2, 1), col)
		c.draw_rect(Rect2(bx + 2, by - (1 if up else -1), 2, 1), col)
	# dust: grit carried along the ground by the wind, left to right
	for i in 26:
		var sp := 40.0 + _h(i) * 50.0
		var dx := fposmod(_h(i + 40) * 680.0 + t * sp, 680.0) - 20.0
		var dy := 300.0 - _h(i + 80) * 60.0 + sin(t * 2.0 + i) * 2.0
		c.draw_rect(Rect2(floorf(dx), floorf(dy), 1, 1), Color(0.75, 0.62, 0.5, 0.35 + _h(i + 5) * 0.3))
	# the welder at the bales: bursts of a few flashes, sparks falling from the joint
	var k := int(t / 2.5)
	var ph := fposmod(t, 2.5)
	var wx := 252.0
	var wy := 262.0
	if _h(k) > 0.35 and ph < 0.9:
		if fposmod(ph * 17.0 + _h(k + 1), 1.0) < 0.45:
			c.draw_circle(Vector2(wx, wy), 9.0, Color(0.6, 0.85, 1.0, 0.12))
			c.draw_rect(Rect2(wx - 1, wy - 1, 3, 3), Color("e8f8ff"))
		for s in 6:
			var age := fposmod(ph * 1.7 + _h(s + k * 7), 1.0) * 0.6
			var vx := (_h(s + 20 + k) - 0.5) * 50.0
			var sx := wx + vx * age
			var sy := wy - 12.0 * age + 140.0 * age * age
			c.draw_rect(Rect2(floorf(sx), floorf(sy), 1, 1), Color("ffd890") if age < 0.3 else Color("c86a2a"))
	# the sign's tube stutters for a moment every ~13 s
	if fposmod(t, 13.0) > 12.6 and fposmod(t * 20.0, 1.0) < 0.5:
		c.draw_rect(Rect2(380, 113, 112, 30), Color(0.04, 0.12, 0.15, 0.6))


## the sorting plant: parcels riding the belt, the valley's energy climbing the conduits to the roof, a tube that
## stutters, steam from the hopper's chute
func _sortingplant(c: CanvasItem, t: float) -> void:
	for i in 10:
		var w := 8.0 + floorf(_h(i) * 9.0)
		var h := 5.0 + floorf(_h(i + 20) * 4.0)
		var x := floorf(fposmod(i * 70.0 + t * 30.0, 700.0) - 40.0)
		var col := Color("6a5434") if _h(i + 7) < 0.6 else Color("4a5a50")
		c.draw_rect(Rect2(x, 187.0 - h, w, h), col)
		c.draw_rect(Rect2(x, 187.0 - h, w, 1), col.lightened(0.25))
		c.draw_rect(Rect2(x + floorf(w / 2.0), 187.0 - h, 1, h), col.darkened(0.3))
	for cx in [181.0, 210.0, 389.0]:
		for k in 3:
			var y := floorf(250.0 - fposmod(t * 60.0 + k * 84.0 + cx, 252.0))
			c.draw_rect(Rect2(cx - 1, y, 3, 5), Color("8ae8f8"))
			c.draw_rect(Rect2(cx - 1, y + 5, 3, 4), Color("3aa8c0"))
	var k2 := int(t / 7.0)
	var ph := fposmod(t, 7.0) - _h(k2) * 4.0
	if ph > 0.0 and ph < 0.5 and fposmod(ph * 14.0, 1.0) < 0.5:
		c.draw_rect(Rect2(422, 72, 52, 4), Color(0.1, 0.13, 0.12, 0.8))
	for i in 5:
		var a := fposmod(t / 3.0 + i * 0.2, 1.0)
		c.draw_circle(Vector2(529.0 + sin(a * 5.0 + i) * 3.0 + a * 10.0, 210.0 + a * 4.0 - a * 60.0), 2.0 + a * 6.0, Color(0.75, 0.82, 0.78, 0.16 * (1.0 - a)))


## 3x5 capitals and digits for small signs drawn live (a countdown, a label)
const GLYPH := {
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111",
	"4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001010010010",
	"8": "111101111101111", "9": "111101111001111", "T": "111010010010010", "-": "000000111000000",
	":": "000010000010000", " ": "000000000000000",
}


static func _text(c: CanvasItem, x: float, y: float, s: String, col: Color) -> void:
	for ch in s:
		var g: String = GLYPH.get(ch, GLYPH[" "])
		for k in 15:
			if g[k] == "1":
				c.draw_rect(Rect2(x + k % 3, y + k / 3, 1, 1), col)
		x += 4


## a little worker: a 2 px head, a body, legs that take turns; lit = the side toward the light
static func _worker(c: CanvasItem, x: float, feet: float, t: float, walking: bool, col: Color, lit: Color) -> void:
	x = floorf(x)
	c.draw_rect(Rect2(x, feet - 10, 2, 2), lit)
	c.draw_rect(Rect2(x - 1, feet - 8, 4, 4), col)
	c.draw_rect(Rect2(x + 2, feet - 8, 1, 3), lit)
	var step := walking and fposmod(t * 4.0, 1.0) < 0.5
	c.draw_rect(Rect2(x - (1 if step else 0), feet - 4, 1, 4), col)
	c.draw_rect(Rect2(x + (2 if step else 1), feet - 4, 1, 4), col)


## a soft blob of light or vapour: a few stacked translucent discs
static func _glow(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	for k in 3:
		c.draw_circle(p, r * (1.0 - k * 0.3), Color(col.r, col.g, col.b, col.a * (0.5 + k * 0.25)))


## the launch shaft: the cargo rocket venting from its arms, the exhaust breathing under the deck, beacon beams
## sweeping the wall, a lift with cargo climbing to the mouth, two workers on the arms, a countdown, welding sparks
func _launchshaft(c: CanvasItem, t: float) -> void:
	# the exhaust under the deck: a wide warm glow that breathes, hot slits that flare
	var br := 0.75 + 0.25 * sin(t * 1.7) + 0.08 * sin(t * 7.3)
	for k in 4:
		var w := 230.0 - k * 45.0
		c.draw_rect(Rect2(320 - w / 2, 300 - k * 3, w, 8 + k * 3), Color(1.0, 0.45, 0.15, 0.05 * br))
	for i in 18:
		var x := floorf(200.0 + _h(i) * 240.0)
		if fposmod(t * 1.3 + _h(i + 50), 1.0) < 0.35:
			c.draw_rect(Rect2(x, 314 + (i % 5) * 9, 3, 1), Color("ffd090"))
	# beacon beams: two wide cones sweeping the far wall
	for b in [[73.0, 82.0, 0.0], [566.0, 82.0, 0.5]]:
		var a := sin(t / 4.0 * TAU + float(b[2]) * PI) * 0.9 + (0.0 if float(b[0]) < 300.0 else PI)
		var o := Vector2(b[0], b[1])
		var d1 := Vector2(cos(a - 0.12), sin(a - 0.12)) * 300.0
		var d2 := Vector2(cos(a + 0.12), sin(a + 0.12)) * 300.0
		c.draw_colored_polygon(PackedVector2Array([o, o + d1, o + d2]), Color(1.0, 0.25, 0.25, 0.07))
	for b in [[73.0, 82.0, 0.0], [566.0, 82.0, 0.5], [73.0, 183.0, 0.25], [566.0, 183.0, 0.75]]:
		var p := fposmod(t / 1.4 + float(b[2]), 1.0)
		var k := maxf(0.0, cos(p * TAU))
		_glow(c, Vector2(b[0], b[1]), 8.0 + 8.0 * k, Color(1.0, 0.25, 0.3, 0.12 * k))
		c.draw_rect(Rect2(float(b[0]) - 5, float(b[1]) - 3, 10, 7), Color("ff8a92") if k > 0.6 else Color("e63946"))
	# vapour venting from the umbilicals at the rocket: big soft puffs rising and spreading
	for v in [[286.0, 112.0, 0.0], [354.0, 155.0, 1.3], [286.0, 213.0, 2.1]]:
		for j in 5:
			var a := fposmod(t / 3.0 + float(v[2]) / 3.0 + j * 0.2, 1.0)
			var side := -1.0 if float(v[0]) < 320.0 else 1.0
			_glow(c, Vector2(float(v[0]) + side * (4.0 + a * 26.0), float(v[1]) - a * 30.0), 3.0 + a * 12.0, Color(0.9, 0.85, 0.82, 0.16 * (1.0 - a)))
	# frost flakes falling off the cold tank
	for i in 10:
		var p := fposmod(t / 2.2 + _h(i + 70), 1.0)
		var x := floorf(284.0 + _h(i + 90) * 72.0 + sin(t + i) * 2.0)
		c.draw_rect(Rect2(x, floorf(130.0 + p * 170.0), 1, 2), Color(0.9, 0.95, 1.0, 0.7 * (1.0 - p)))
	# the lift on the left tower, a crate in it, climbing to the mouth and dropping back
	var u := fposmod(t / 14.0, 1.0)
	var cy := floorf(290.0 - (u / 0.8) * 270.0) if u < 0.8 else floorf(20.0 + (u - 0.8) / 0.2 * 270.0)
	c.draw_line(Vector2(74, 18), Vector2(74, cy), Color("161012"), 1.0)
	c.draw_rect(Rect2(66, cy, 17, 20), Color("4a3a36"))
	c.draw_rect(Rect2(67, cy + 2, 15, 7), Color("ffb060"))
	if u < 0.8:
		c.draw_rect(Rect2(69, cy + 10, 11, 9), Color("8a6a40"))
		c.draw_rect(Rect2(69, cy + 10, 11, 1), Color("c89a5a"))
	# two workers on the arms: one walks the left upper arm, one checks the right arm with a torch
	var wx := 110.0 + (0.5 - 0.5 * cos(t / 12.0 * TAU)) * 150.0
	_worker(c, wx, 107.0, t, true, Color("1a1416"), Color("ffb060"))
	var wx2 := 470.0 + sin(t / 7.0 * TAU) * 30.0
	_worker(c, wx2, 150.0, t, absf(cos(t / 7.0 * TAU)) > 0.3, Color("1a1416"), Color("ffd8b0"))
	if fposmod(t, 2.0) < 1.6:
		c.draw_colored_polygon(PackedVector2Array([Vector2(wx2 + 3, 143), Vector2(wx2 + 30, 136), Vector2(wx2 + 30, 152)]), Color(1.0, 0.95, 0.7, 0.12))
	# welding on the lower arm at the rocket: flash and a fan of falling sparks
	var k2 := int(t / 3.0)
	var ph := fposmod(t, 3.0)
	if _h(k2 + 3) > 0.3 and ph < 1.0:
		if fposmod(ph * 15.0, 1.0) < 0.5:
			_glow(c, Vector2(280, 214), 10.0, Color(0.6, 0.85, 1.0, 0.15))
			c.draw_rect(Rect2(279, 213, 3, 3), Color("e8f8ff"))
		for s in 8:
			var age := fposmod(ph * 1.5 + _h(s + k2 * 9), 1.0) * 0.8
			var sx := 280.0 + (_h(s + 30 + k2) - 0.6) * 60.0 * age
			var sy := 214.0 - 10.0 * age + 150.0 * age * age
			c.draw_rect(Rect2(floorf(sx), floorf(sy), 2, 1), Color("ffd890") if age < 0.4 else Color("c86a2a"))
	# the countdown by the fins, holding at T-00:10 then starting over (a launch that is always about to happen)
	c.draw_rect(Rect2(392, 226, 38, 11), Color("1a0e10"))
	var left := maxi(10, 59 - int(fposmod(t, 60.0)))
	var blink := left == 10 and fposmod(t, 1.0) < 0.5
	if not blink:
		_text(c, 395, 229, "T-00:%02d" % left, Color("ff4a4a"))


## the tether: a train of climbers riding up with the valley's energy pulsing in the core, far pods on the second
## cable, the gravity fields as violet columns with rings falling through them, the ring's lights chasing, a shuttle
## rising to the ring, the solar wing glinting, the dish blinking, the valley's lights going out one by one
func _tether(c: CanvasItem, t: float) -> void:
	# gravity fields: a violet column under each emitter, rings falling through it
	for e in [154.0, 499.0]:
		c.draw_rect(Rect2(e, 43, 26, 265), Color(0.55, 0.35, 1.0, 0.05))
		c.draw_rect(Rect2(e + 6, 43, 14, 265), Color(0.55, 0.35, 1.0, 0.04))
		for k in 6:
			var y := floorf(43.0 + fposmod(t * 40.0 + k * 44.0, 264.0))
			var a := 0.3 * (1.0 - (y - 43.0) / 265.0) + 0.1
			c.draw_rect(Rect2(e - 1, y, 28, 1), Color(0.75, 0.6, 1.0, a))
			c.draw_rect(Rect2(e + 2, y + 1, 22, 1), Color(0.75, 0.6, 1.0, a * 0.5))
	# energy pulses climbing the tether's core
	for k in 5:
		var y := floorf(308.0 - fposmod(t * 90.0 + k * 66.0, 330.0))
		c.draw_rect(Rect2(400, y, 3, 6), Color("8ae8f8"))
		_glow(c, Vector2(401.5, y + 3), 5.0, Color(0.5, 0.9, 1.0, 0.1))
	# the climbers: a train of three, riding up
	for k in 3:
		var y := floorf(330.0 - fposmod(t * 22.0 + k * 120.0, 380.0))
		c.draw_rect(Rect2(393, y, 17, 14), Color("5a6478"))
		c.draw_rect(Rect2(393, y, 17, 1), Color("9aa4b8"))
		c.draw_rect(Rect2(395, y + 3, 13, 4), Color("ffe8a0"))
		c.draw_rect(Rect2(393, y + 14, 17, 2), Color("2a3040"))
		_glow(c, Vector2(401, y - 2), 9.0, Color(1.0, 0.95, 0.7, 0.1))
		if fposmod(t * 2.0 + k, 1.0) < 0.5:
			c.draw_rect(Rect2(409, y + 10, 1, 1), Color("ff5050"))
	# far pods on the second cable
	for k in 3:
		var y := floorf(225.0 - fposmod(t * 12.0 + k * 75.0, 225.0))
		c.draw_rect(Rect2(133, y, 5, 6), Color("4a5468"))
		c.draw_rect(Rect2(134, y + 2, 3, 1), Color("ffe8a0"))
	# the ring's lights chasing round it
	for k in 10:
		var a := t * 0.5 + k * TAU / 10.0
		var p := Vector2(500.0 + cos(a) * 96.0, 92.0 + sin(a) * 16.0)
		c.draw_rect(Rect2(floorf(p.x), floorf(p.y), 2, 2), Color("fff0b0") if sin(a) > 0.0 else Color("a08850"))
	# a shuttle rising from the planet to the ring, its engine glowing
	var s := fposmod(t / 12.0, 1.0)
	if s < 0.85:
		var q := s / 0.85
		var sp := Vector2(lerpf(600.0, 520.0, q), lerpf(270.0, 100.0, q * q * (3.0 - 2.0 * q)))
		c.draw_rect(Rect2(floorf(sp.x) - 4, floorf(sp.y), 9, 4), Color("c8ccd8"))
		c.draw_rect(Rect2(floorf(sp.x) - 4, floorf(sp.y), 9, 1), Color("ffffff"))
		_glow(c, sp + Vector2(0, 7), 5.0, Color(0.6, 0.8, 1.0, 0.25))
	# the solar wing: a glint sweeping across the cells
	var g := fposmod(t / 6.0, 1.0)
	if g < 0.4:
		var gx := 10.0 + g / 0.4 * 140.0
		for y in range(44, 111, 2):
			c.draw_rect(Rect2(floorf(gx + (y - 44) * 0.12), y, 3, 2), Color(0.8, 0.9, 1.0, 0.35))
	# the dish's beacon
	if fposmod(t, 1.5) < 0.2:
		_glow(c, Vector2(569, 53), 4.0, Color(1.0, 0.3, 0.3, 0.4))
		c.draw_rect(Rect2(568, 52, 3, 3), Color("ff5050"))
	# the valley's lights on the night side: they go out one by one, then come back
	var gone := int(fposmod(t / 1.5, 24.0))
	for i in 24:
		var x := floorf(360.0 + _h(i + 600) * 200.0)
		var y := floorf(245.0 + _h(i + 700) * 50.0)
		if i >= gone:
			c.draw_rect(Rect2(x, y, 2, 1), Color("ffc860"))
	# a satellite crossing high, panels and a blinking light
	var sat := fposmod(t / 25.0, 1.0)
	var sx := floorf(-20.0 + sat * 680.0)
	var sy := floorf(150.0 - sat * 60.0)
	c.draw_rect(Rect2(sx - 4, sy, 3, 2), Color("4a6aa8"))
	c.draw_rect(Rect2(sx, sy - 1, 3, 4), Color("b8c0d0"))
	c.draw_rect(Rect2(sx + 4, sy, 3, 2), Color("4a6aa8"))
	if fposmod(t, 1.0) < 0.2:
		c.draw_rect(Rect2(sx + 1, sy - 2, 1, 1), Color("ff6a6a"))
	# twinkles
	for i in 14:
		var x := floorf(_h(i + 200) * 640.0)
		var y := floorf(40.0 + _h(i + 300) * 120.0)
		if fposmod(t * 0.7 + _h(i + 400), 1.0) < 0.12:
			c.draw_rect(Rect2(x - 1, y, 3, 1), Color("d0d8f0"))
			c.draw_rect(Rect2(x, y - 1, 1, 3), Color("d0d8f0"))


## the station: the valley's energy rising in a beam from the planet into the ring, clouds drifting on the planet,
## running lights chasing the ring, shuttles passing the glass, a cleaning drone under the ceiling, the holo-ad's
## scan line, the chandeliers' sparkle
func _station(c: CanvasItem, t: float) -> void:
	var in_disc := func(x: float, y: float) -> bool: return pow((x - 64.0) / 318.0, 2) + pow((y - 389.0) / 225.0, 2) < 0.97
	# clouds drifting across the planet
	for i in 9:
		var y := floorf(180.0 + _h(i + 10) * 95.0)
		var x0 := fposmod(_h(i + 20) * 420.0 + t * (4.0 + _h(i) * 4.0), 420.0) - 40.0
		var len := 20.0 + _h(i + 30) * 40.0
		for x in range(int(x0), int(x0 + len), 1):
			if in_disc.call(float(x), y) and not (x >= 209 and x <= 219):
				c.draw_rect(Rect2(x, y + floorf(sin(x / 10.0 + i) * 1.5), 1, 1), Color(1, 1, 1, 0.35))
	# the energy beam: from the valley on the planet up into the ring, pulses climbing it
	c.draw_rect(Rect2(170, 40, 2, 150), Color(0.4, 0.9, 1.0, 0.18))
	c.draw_rect(Rect2(168, 40, 6, 150), Color(0.4, 0.9, 1.0, 0.05))
	for k in 4:
		var y := floorf(190.0 - fposmod(t * 70.0 + k * 38.0, 150.0))
		c.draw_rect(Rect2(169, y, 4, 7), Color("8ae8f8"))
		_glow(c, Vector2(171, y + 3), 6.0, Color(0.5, 0.9, 1.0, 0.12))
	_glow(c, Vector2(171, 190), 7.0 + sin(t * 3.0) * 2.0, Color(0.5, 0.9, 1.0, 0.2))
	# running lights chasing along the ring overhead
	for k in 8:
		var a := deg_to_rad(186.0 + fposmod(t * 18.0 + k * 21.0, 168.0))
		var p := Vector2(352.0 + cos(a) * 390.0, -18.0 - sin(a) * 70.0)
		if p.y > 24.0:
			c.draw_rect(Rect2(floorf(p.x), floorf(p.y), 2, 2), Color("fff0b0"))
			_glow(c, p, 4.0, Color(1.0, 0.9, 0.6, 0.15))
	# shuttles passing outside: one leaving left, one coming in to dock
	for sh in [[16.0, 140.0, 0.0, -1.0], [22.0, 200.0, 7.0, 1.0]]:
		var q := fposmod((t + float(sh[2])) / float(sh[0]), 1.0)
		var dir: float = sh[3]
		var x := lerpf(680.0, -40.0, q) if dir < 0.0 else lerpf(-40.0, 680.0, q)
		var y := float(sh[1]) - q * 30.0
		c.draw_rect(Rect2(floorf(x), floorf(y), 16, 5), Color("b8bcc8"))
		c.draw_rect(Rect2(floorf(x), floorf(y), 16, 1), Color("f0f0f8"))
		c.draw_rect(Rect2(floorf(x) + 3, floorf(y) + 2, 8, 1), Color("ffe8a0"))
		var tail := floorf(x) + (16.0 if dir < 0.0 else -3.0)
		_glow(c, Vector2(tail + 1, floorf(y) + 2), 5.0, Color(0.6, 0.8, 1.0, 0.3))
		if fposmod(t, 0.8) < 0.3:
			c.draw_rect(Rect2(floorf(x) + (0.0 if dir < 0.0 else 15.0), floorf(y) - 1, 1, 1), Color("ff5050"))
	# the mullions stay in front of what passes outside
	for mx in [211.0, 429.0]:
		c.draw_rect(Rect2(mx, 24, 6, 257), Color("1e1b24"))
		c.draw_rect(Rect2(mx, 24, 1, 257), Color("3a3442"))
	# a cleaning drone drifting under the ceiling, its light sweeping the glass
	var dx := 320.0 + sin(t / 9.0 * TAU) * 220.0
	var dy := 140.0 + sin(t / 3.0 * TAU) * 4.0
	c.draw_rect(Rect2(floorf(dx) - 5, floorf(dy), 11, 4), Color("8a7a5a"))
	c.draw_rect(Rect2(floorf(dx) - 5, floorf(dy), 11, 1), Color("f4d35e"))
	c.draw_rect(Rect2(floorf(dx) - 1, floorf(dy) + 4, 3, 1), Color("3ac8e0") if fposmod(t, 1.0) < 0.5 else Color("1a6070"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(dx, dy + 5), Vector2(dx - 14, dy + 40), Vector2(dx + 14, dy + 40)]), Color(0.5, 0.9, 1.0, 0.06))
	# the holo-ad: a scan line running down it, a rare glitch
	var sl := fposmod(t / 2.5, 1.0)
	c.draw_rect(Rect2(456, floorf(75.0 + sl * 37.0), 152, 1), Color(0.6, 1.0, 1.0, 0.35))
	if fposmod(t, 7.0) > 6.75:
		c.draw_rect(Rect2(458, 88, 148, 4), Color(0.1, 0.2, 0.25, 0.6))
	# the chandeliers' crystals catching the light
	for cx in [102.0, 538.0]:
		for i in 4:
			if fposmod(t * 0.9 + _h(i + int(cx)), 1.0) < 0.15:
				var px := floorf(cx - 10.0 + _h(i + 3 + int(cx)) * 20.0)
				var py := floorf(42.0 + _h(i + 9 + int(cx)) * 18.0)
				c.draw_rect(Rect2(px - 1, py, 3, 1), Color("fff8d8"))
				c.draw_rect(Rect2(px, py - 1, 1, 3), Color("fff8d8"))
	# stars twinkling outside
	for i in 12:
		var x := floorf(240.0 + _h(i + 500) * 390.0)
		var y := floorf(70.0 + _h(i + 520) * 150.0)
		if fposmod(t * 0.6 + _h(i + 540), 1.0) < 0.1 and not in_disc.call(x, y):
			c.draw_rect(Rect2(x - 1, y, 3, 1), Color("d0d8f0"))
			c.draw_rect(Rect2(x, y - 1, 1, 3), Color("d0d8f0"))


func draw_front(c: CanvasItem, t: float) -> void:
	if rain:
		_rain(c, t, _near, RAIN_NEAR, 0.16, true)
