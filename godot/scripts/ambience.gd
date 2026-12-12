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
	for hk in [[305.0, 57.0, 112.0, 4.0, 3.2, Color("1e1a1e"), Color("3e3a3c"), 1.0], [600.0, 91.0, 92.0, 3.0, 4.0, Color("2a2830"), Color("4a4448"), 0.7]]:
		var a: float = sin(t / float(hk[4]) * TAU) * float(hk[3]) / float(hk[2])
		var end := Vector2(float(hk[0]) + sin(a) * float(hk[2]), float(hk[1]) + cos(a) * float(hk[2]))
		c.draw_line(Vector2(hk[0], hk[1]), end, hk[5], 1.0)
		var s: float = hk[7]
		c.draw_rect(Rect2(floorf(end.x - 3 * s), floorf(end.y), ceilf(7 * s), ceilf(2 * s)), hk[6])
		c.draw_rect(Rect2(floorf(end.x - 1), floorf(end.y + 2 * s), 2, ceilf(3 * s)), hk[6])
		c.draw_rect(Rect2(floorf(end.x - 2), floorf(end.y + 4 * s), 3, 1), hk[6])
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


## the launch shaft: beacons sweeping, a lift cage riding the left tower, a chaser light round both ledges, sparks
## dripping from the cable bundles, vents breathing through the deck
func _launchshaft(c: CanvasItem, t: float) -> void:
	for b in [[73.0, 82.0, 0.0], [571.0, 82.0, 0.5], [73.0, 183.0, 0.25], [571.0, 183.0, 0.75]]:
		var p := fposmod(t / 1.4 + float(b[2]), 1.0)
		var k := maxf(0.0, cos(p * TAU))
		c.draw_circle(Vector2(b[0], b[1]), 10.0 + 8.0 * k, Color(0.9, 0.2, 0.25, 0.1 * k))
		c.draw_rect(Rect2(float(b[0]) - 5, float(b[1]) - 3, 10, 7), Color("ff8a92") if k > 0.6 else Color("e63946"))
	var u := 0.5 - 0.5 * cos(t / 20.0 * TAU)
	var cy := floorf(40.0 + u * 230.0)
	c.draw_rect(Rect2(71, cy, 11, 14), Color("3a2e2e"))
	c.draw_rect(Rect2(72, cy + 2, 9, 5), Color("ffb060"))
	c.draw_line(Vector2(76, 18), Vector2(76, cy), Color("161012"), 1.0)
	for ly in [99.0, 204.0]:
		var lx := floorf(fposmod(t * 160.0 + ly, 760.0) - 60.0)
		c.draw_rect(Rect2(lx, ly, 6, 2), Color("ffd090"))
		c.draw_rect(Rect2(lx - 8, ly, 8, 2), Color(1.0, 0.55, 0.2, 0.4))
	for i in 7:
		var p := fposmod(t / 1.6 + _h(i) , 1.0)
		var sx := floorf(90.0 + _h(i + 30) * 460.0)
		var sy := floorf(60.0 + _h(i + 50) * 20.0 + p * p * 250.0)
		c.draw_rect(Rect2(sx, sy, 1, 2), Color("ffd090") if p < 0.4 else Color("a8401a"))
	for v in [[150.0, 0.0], [490.0, 2.2]]:
		var a := fposmod(t / 4.4 + float(v[1]) / 4.4, 1.0)
		if a < 0.6:
			var q := a / 0.6
			for j in 3:
				c.draw_circle(Vector2(float(v[0]) + j * 4 - 4, 306.0 - q * 50.0 - j * 6), 3.0 + q * 8.0, Color(0.85, 0.7, 0.6, 0.14 * (1.0 - q)))


## the tether: climber pods riding up it, the gravity emitters' fields falling as violet motes, stars twinkling, a
## satellite crossing
func _tether(c: CanvasItem, t: float) -> void:
	for k in 2:
		var y := floorf(308.0 - fposmod(t * 32.0 + k * 160.0, 330.0))
		c.draw_rect(Rect2(397, y, 9, 11), Color("3e4658"))
		c.draw_rect(Rect2(398, y + 2, 7, 3), Color("8ae8f8"))
		c.draw_circle(Vector2(401.5, y + 4), 7.0, Color(0.5, 0.9, 1.0, 0.08))
	for e in [154.0, 499.0]:
		for i in 14:
			var p := fposmod(t / 2.6 + _h(i + int(e)), 1.0)
			var mx := floorf(e + _h(i + 90 + int(e)) * 26.0)
			c.draw_rect(Rect2(mx, floorf(45.0 + p * 230.0), 1, 2), Color(0.65, 0.45, 1.0, 0.75 * (1.0 - p)))
	for i in 12:
		var x := floorf(_h(i + 200) * 640.0)
		var y := floorf(40.0 + _h(i + 300) * 120.0)
		if fposmod(t * 0.7 + _h(i + 400), 1.0) < 0.12:
			c.draw_rect(Rect2(x - 1, y, 3, 1), Color("d0d8f0"))
			c.draw_rect(Rect2(x, y - 1, 1, 3), Color("d0d8f0"))
	var sp := fposmod(t / 30.0, 1.0)
	c.draw_rect(Rect2(floorf(-10.0 + sp * 660.0), floorf(120.0 - sp * 40.0), 1, 1), Color("ff6a6a") if fposmod(t, 1.0) < 0.2 else Color("a0a8d0"))


## the station: the planet's limb shimmering, the debris belt turning and glinting outside the glass, a shuttle
## easing in to dock, the neon name humming
func _station(c: CanvasItem, t: float) -> void:
	for a in range(0, 90, 1):
		var r := deg_to_rad(float(a))
		var k := maxf(0.0, cos(r - 0.9))
		if k < 0.35:
			continue
		var x := 64.0 + cos(r) * 318.0
		var y := 389.0 - sin(r) * 225.0
		if y < 280.0 and (x < 211.0 or x > 217.0):
			c.draw_rect(Rect2(floorf(x), floorf(y), 1, 1), Color(0.75, 0.88, 1.0, (0.35 + 0.25 * sin(t * 1.3 + a * 0.2)) * k))
	for i in 40:
		var ang := _h(i) * TAU + t * 0.03
		var bx := 320.0 + cos(ang) * 380.0
		var by := 112.0 + sin(ang) * 26.0 + (_h(i + 9) - 0.5) * 10.0
		if by < 26.0 or by > 278.0 or bx < 0.0 or bx > 639.0 or (bx > 209.0 and bx < 219.0) or (bx > 427.0 and bx < 437.0):
			continue
		var glint := fposmod(t * 0.4 + _h(i + 5), 1.0) < 0.06
		c.draw_rect(Rect2(floorf(bx), floorf(by), 1, 1), Color("fff0b0") if glint else Color(0.55, 0.6, 0.75, 0.7))
	var s := fposmod(t / 18.0, 1.0)
	var sx := floorf(620.0 - s * 160.0)
	var sy := floorf(230.0 - s * 170.0)
	if sx < 640.0 and not (sx > 427.0 and sx < 437.0):
		c.draw_rect(Rect2(sx, sy, 3, 1), Color("c8ccd8"))
		c.draw_rect(Rect2(sx + 3, sy, 1, 1), Color("ffffff") if fposmod(t, 0.8) < 0.3 else Color("e63946"))
	if fposmod(t, 9.0) > 8.7 and fposmod(t * 25.0, 1.0) < 0.5:
		c.draw_rect(Rect2(312, 5, 34, 12), Color(0.16, 0.14, 0.18, 0.7))


func draw_front(c: CanvasItem, t: float) -> void:
	if rain:
		_rain(c, t, _near, RAIN_NEAR, 0.16, true)
