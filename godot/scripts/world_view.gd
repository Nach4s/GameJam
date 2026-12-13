extends Node2D
## Draws a level's sim in metres on the art-pixel grid: a backdrop page (or a plain fill and a metre grid),
## the ghost of the last try, then the sim itself (sim.draw).
##
## main.gd puts this node in a SubViewport of ART_SIZE art px that is shown x2 with nearest filtering,
## so every position here is a whole art pixel: one art px = 2 screen px. Sprites are drawn 1:1.
##
## A wide level (world wider than the screen) lays its field out on a stage wider than ART_SIZE, from WIDE_PAD left
## of the world's x0 to WIDE_PAD past its end. The camera (set_cam) slides this node left; the backdrop slides at
## parallax of that, its picture repeated mirror-wise so the copies meet without a seam (the level's world may say
## "back_repeat": "tile" for a picture whose ends do meet). A picture wider than the screen is not repeated: it slides
## from its left end to its right end over the stage (its parallax follows from the widths). One-screen levels: cam 0.

const ART_SIZE := Vector2i(640, 360)  # the field in art px: the whole 1280x720 screen at x2
const PPM := 32                       # art px per metre: a 12 x 7 m world is 384 x 224 art px
const GROUND_PX := 52                 # art px below the world's y = 0 (the ground and what is under it)

const COL_BG := Color("161a24")
const DESK_EDGE := Color("57361e")      # the desk's front edge: the window below the field takes it while the desk is drawn
var desk_drawn := false               # the last frame drew the desk (main.gd fills the window below with its edge)
const COL_GRID := Color(1, 1, 1, 0.06)
const COL_GRID_TEXT := Color(1, 1, 1, 0.3)
const COL_GHOST := Color(1, 1, 1, 0.22)

var area := Rect2(Vector2.ZERO, Vector2(ART_SIZE))   # the stage, this node's own px: the screen, or a wide level whole
const SCREEN := Rect2(Vector2.ZERO, Vector2(ART_SIZE))
const WIDE_PAD := 4.0                 # m of stage either side of a wide world (a 12 m world on one screen has 4 m too)
const PARALLAX := 0.4                 # the backdrop moves this much of the camera's way ("parallax" in the level's world)
var parallax := PARALLAX
var back_repeat := "mirror"           # "mirror" | "tile": how the picture repeats along a wide level
var cam := 0.0                        # art px: the stage x at the screen's left edge
var _copies: Array[Node2D] = []       # the backdrop's repeats right of the first, every other one mirrored
const Route := preload("res://scripts/route.gd")
var sim = null                        # a sim (scripts/sims), untyped: its methods are its own
var running := false
var practice = null
var ghost := PackedVector2Array()     # metres
var wall_h := NAN                     # the wall height as drawn while it sinks (metres); NAN = the level's
var ledge_h := NAN                    # the ledge height as drawn while it eases (metres); NAN = the param
var hide_body := false               # true while the body is still in the thrower's hand
const BOOKS := 8                       # art/props book0..book7
const BOOK_JITTER := [0, -2, 1, -3, 0, -1, 2, -2, 1, -1]   # px: the books' right ends do not line up
static var _TEX := {}
var backdrop: Texture2D = null        # a page for the whole field, ART_SIZE px; null = plain fill and grid
const BACKDROP_FPS := 12.0            # a living backdrop: a loop of ART_SIZE frames, res://art/bg/<name>/f_000.png …
var _loop: Array[Texture2D] = []
var _loop_t := 0.0
var _loop_i := -1
var _loop_name := ""
const Ambience := preload("res://scripts/ambience.gd")
var _amb = null                       # the background's fast life (rain, movers), drawn every frame
var _amb_t := 0.0
var _front: Node2D                    # over the level and the hero: the near rain
var _back: Node2D                     # behind the level: the backdrop and its slow life. Not graded: it is lit already
const Locations := preload("res://scripts/locations.gd")
var back_scroll := 0.0                # art px the backdrop is pushed down (the rocket's climb); its wall band repeats above
var back_band := Vector2i(40, 232)     # the rows of the picture that repeat above it (whole 48 px plate rows, two by two)
var back_live := true                  # the location's own movers; off where a level moves the camera itself
var location := ""                    # the row of scripts/locations.gd in use (set by set_background)

var _scale := float(PPM)              # art px per metre
var _origin := Vector2.ZERO           # art px of the world point (0, 0)


## metres (y up) -> art px, snapped to whole pixels
func m2p(m: Vector2) -> Vector2:
	return (_origin + Vector2(m.x, -m.y) * _scale).round()


## metres (y up) -> art px, NOT snapped: for a node moved on the physics tick, so the interpolation runs on the
## true place and the viewport snaps it to a pixel afterwards (snapped first, a 0.87 px step comes out 1, 1, 0)
func m2p_exact(m: Vector2) -> Vector2:
	return _origin + Vector2(m.x, -m.y) * _scale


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
	_scale = float(sim.world.get("pixels_per_metre", PPM))
	if b.size.y * _scale > SCREEN.size.y - GROUND_PX:
		_scale = float(PPM / 2)       # a world too tall for the field: half scale, still whole px
		push_warning("world %s m does not fit at %d px/m" % [b.size, PPM])
	var wide := b.size.x * _scale > SCREEN.size.x
	var left := roundf(WIDE_PAD * _scale) if wide else roundf((SCREEN.size.x - b.size.x * _scale) * 0.5)
	area = Rect2(Vector2.ZERO, Vector2(ceilf(b.size.x * _scale) + 2.0 * left, SCREEN.size.y) if wide else SCREEN.size)
	_origin = Vector2(left - b.position.x * _scale, SCREEN.end.y - GROUND_PX + b.position.y * _scale)
	_layout_back()


func is_wide() -> bool:
	return area.size.x > SCREEN.size.x


## the camera: x = the stage px at the screen's left edge, kept on the stage. Not rounded: the viewport snaps the
## field, the hero and the backdrop to whole pixels after it, together (rounded here, the camera and an
## interpolated hero round apart and he wobbles a pixel). teleport: no in-between frames (a level opens)
func set_cam(x: float, teleport := false) -> void:
	cam = clampf(x, 0.0, area.size.x - SCREEN.size.x)
	position.x = -cam
	_back.position.x = cam * (1.0 - parallax)   # on screen: -cam * parallax
	_front.position.x = cam                     # the near rain stays on the screen
	if teleport:
		reset_physics_interpolation()
		for n in [_back, _front] + _copies:
			n.reset_physics_interpolation()


## the backdrop along the stage: its parallax, and the copies of the picture right of the first that the far end needs
func _layout_back() -> void:
	var w: Dictionary = sim.world if sim != null and "world" in sim else {}
	parallax = float(w.get("parallax", PARALLAX))
	back_repeat = String(w.get("back_repeat", "mirror"))
	var need := 0
	if is_wide() and backdrop != null and backdrop.get_width() > SCREEN.size.x:
		parallax = minf(1.0, (backdrop.get_width() - SCREEN.size.x) / (area.size.x - SCREEN.size.x))
	elif is_wide():
		need = int(ceilf((area.size.x - SCREEN.size.x) * parallax / SCREEN.size.x))
	while _copies.size() < need:
		var c := Node2D.new()
		c.name = "Backdrop%d" % (_copies.size() + 1)
		c.draw.connect(_draw_copy.bind(c))
		_back.add_child(c)
		_copies.append(c)
	for i in _copies.size():
		var k := i + 1
		var flip := back_repeat != "tile" and k % 2 == 1   # mirrored: its left edge is the one before's right edge
		_copies[i].position.x = SCREEN.size.x * (k + 1 if flip else k)
		_copies[i].scale.x = -1.0 if flip else 1.0
		_copies[i].visible = i < need
		_copies[i].queue_redraw()
	set_cam(cam)


func _draw_copy(c: Node2D) -> void:
	if backdrop == null:
		c.draw_rect(SCREEN, COL_BG)
		return
	c.draw_texture(backdrop, Vector2.ZERO)
	if _amb != null and back_live:
		# on the rocket level the copies further along hold the launch pad: the player's rocket stands there, so
		# the picture's own cargo rocket stays out of them (the first screen keeps it, seen from the far end)
		_amb.clear_pad = sim != null and String(sim.get_script().resource_path).ends_with("/rocket.gd")
		_amb.draw_back(c, _amb_t)
		_amb.clear_pad = false
	if practice != null and back_repeat == "tile":
		# Cover the join without reversing signs on the next backdrop.
		# a dark steel I-beam column: flanges lit on the left, a web in shade, a bolted plate every 32 px
		c.draw_rect(Rect2(-1, 0, 10, SCREEN.size.y), Color("07090d"))
		c.draw_rect(Rect2(0, 0, 2, SCREEN.size.y), Color("2a3140"))
		c.draw_rect(Rect2(2, 0, 4, SCREEN.size.y), Color("11151d"))
		c.draw_rect(Rect2(6, 0, 2, SCREEN.size.y), Color("1b212c"))
		for y in range(8, int(SCREEN.size.y), 32):
			c.draw_rect(Rect2(1, y, 6, 4), Color("1b212c"))
			c.draw_rect(Rect2(1, y, 6, 1), Color("3a4456"))
			c.draw_rect(Rect2(2, y + 2, 1, 1), Color("4a566a"))
			c.draw_rect(Rect2(5, y + 2, 1, 1), Color("4a566a"))


## a living backdrop from res://art/bg/<name>/ (its frames f_000.png, f_001.png, … at BACKDROP_FPS); "" or a name
## with no frames = the plain fill and the metre grid
func set_background(bg_name: String) -> void:
	if bg_name == _loop_name:
		return
	_loop_name = bg_name
	location = bg_name if Locations.ROWS.has(bg_name) else Locations.DEFAULT
	Locations.apply(material, location)
	_loop.clear()
	_loop_i = -1
	backdrop = null
	var i := 0
	while bg_name != "":
		var path := "res://art/bg/%s/f_%03d.png" % [bg_name, i]
		if not ResourceLoader.exists(path):
			break
		_loop.append(load(path))
		i += 1
	if _loop.size() > 0:
		backdrop = _loop[0]
		_loop_i = 0
	_amb = Ambience.new(bg_name) if _loop.size() > 0 else null
	if _front != null:
		_front.queue_redraw()
	queue_redraw()
	_back.queue_redraw()
	if sim != null:
		_layout_back()


func _ready() -> void:
	# the atmosphere: this node's own drawing (the level, by every sim) goes through the location's grade
	material = Locations.material(1.0)
	_back = Node2D.new()
	_back.name = "Backdrop"
	_back.show_behind_parent = true
	_back.draw.connect(_draw_back)
	add_child(_back)
	_front = Node2D.new()
	_front.name = "FrontFx"
	_front.z_index = 50
	_front.draw.connect(func(): if _amb != null and back_live: _amb.draw_front(_front, _amb_t))
	add_child(_front)


func _process(delta: float) -> void:
	if _amb != null:
		_amb_t = fmod(_amb_t + delta, 3600.0)
		queue_redraw()
		_back.queue_redraw()
		_front.queue_redraw()
		for c in _copies:
			if c.visible:
				c.queue_redraw()
	if _loop.size() < 2:
		return
	_loop_t = fmod(_loop_t + delta, _loop.size() / BACKDROP_FPS)
	var i := int(_loop_t * BACKDROP_FPS) % _loop.size()
	if i != _loop_i:
		_loop_i = i
		backdrop = _loop[i]
		_back.queue_redraw()
		for c in _copies:
			c.queue_redraw()


func show_sim(s, is_running: bool) -> void:
	if s != sim:
		back_scroll = 0.0
		back_live = true
	sim = s
	running = is_running
	_fit()
	queue_redraw()


func _draw_back() -> void:
	if backdrop != null and back_scroll != 0.0:
		# a climb: the picture slides down, and above it its band of wall repeats up the shaft
		var y := roundf(back_scroll)
		_back.draw_texture(backdrop, SCREEN.position + Vector2(0, y))
		var band := float(back_band.y - back_band.x)
		var top := y + back_band.x
		while top > SCREEN.position.y - band and top > -100000.0:
			top -= band
			_back.draw_texture_rect_region(backdrop, Rect2(SCREEN.position.x, top, SCREEN.size.x, band),
				Rect2(0, back_band.x, SCREEN.size.x, band))
	elif backdrop != null:
		_back.draw_texture(backdrop, SCREEN.position)
	if backdrop != null:
		if _amb != null and back_live:
			_amb.draw_back(_back, _amb_t)
	else:
		_back.draw_rect(SCREEN, COL_BG)


func _draw() -> void:
	desk_drawn = false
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
	if "world" in sim:
		if practice == null or is_wide():
			Route.draw(self, sim.world)
		if practice != null and is_wide():
			practice.draw(self)


# ---------------------------------------------------------------- the frame every level shares (sims call these)

## pixelfx kit sprites (art/fx/<name>.png + .json) for the levels' hardware; false when the sheet is missing
func has_sheet(name: String) -> bool:
	return ResourceLoader.exists("res://art/fx/%s.png" % name)


## one frame of a kit sprite at its pivot (t picks the frame of an animated one)
func prop(name: String, at: Vector2, t := 0.0, flip := false) -> void:
	Ambience._prop(self, name, at, t, flip)


## a seamless kit tile repeated along x from x0 to x1, its pivot row on y; the last copy is cut, not squeezed
func tile_x(name: String, x0: float, x1: float, y: float) -> void:
	var d: Dictionary = Ambience._sheet(name)
	var r: Rect2 = d["rects"][0]
	var top := roundf(y - d["pivot"].y)
	var x := roundf(x0)
	while x < x1:
		var w := minf(r.size.x, roundf(x1) - x)
		draw_texture_rect_region(d["tex"], Rect2(x, top, w, r.size.y), Rect2(r.position, Vector2(w, r.size.y)))
		x += r.size.x


## the roll housing over a shutter gate (art/fx_src/kit/shutter-head.js), its bottom centre at `at`, and its status
## lamp lit in `lamp`
func shutter_head(at: Vector2, lamp: Color) -> void:
	prop("shutter-head", at.round())
	draw_rect(Rect2(roundf(at.x) - 1, roundf(at.y) - 7, 2, 2), lamp)


## the same, repeated down from y0 to y1, its pivot column on x
func tile_y(name: String, x: float, y0: float, y1: float) -> void:
	var d: Dictionary = Ambience._sheet(name)
	var r: Rect2 = d["rects"][0]
	var left := roundf(x - d["pivot"].x)
	var y := roundf(y0)
	while y < y1:
		var hh := minf(r.size.y, roundf(y1) - y)
		draw_texture_rect_region(d["tex"], Rect2(left, y, r.size.x, hh), Rect2(r.position, Vector2(r.size.x, hh)))
		y += r.size.y


## a kit sprite turned by `angle` (screen radians, clockwise) about its pivot
func prop_turned(name: String, at: Vector2, angle: float) -> void:
	draw_set_transform(at.round(), angle)
	Ambience._prop(self, name, Vector2.ZERO, 0.0)
	draw_set_transform(Vector2.ZERO)


## a seamless kit tile laid along the segment a -> b (its pivot row on the line), e.g. a slope
func tile_line(name: String, a: Vector2, b: Vector2) -> void:
	var d: Dictionary = Ambience._sheet(name)
	var r: Rect2 = d["rects"][0]
	var length := a.distance_to(b)
	draw_set_transform(a.round(), (b - a).angle())
	var x := 0.0
	while x < length:
		var w := minf(r.size.x, ceilf(length - x))
		draw_texture_rect_region(d["tex"], Rect2(x, -d["pivot"].y, w, r.size.y), Rect2(r.position, Vector2(w, r.size.y)))
		x += r.size.x
	draw_set_transform(Vector2.ZERO)


## the time of the location's own loop, for animated kit sprites
func kit_t() -> float:
	return _amb_t


## a prop from res://art/props, or null (then plain shapes)
func tex(name: String) -> Texture2D:
	if not _TEX.has(name):
		var path := "res://art/props/%s.png" % name
		_TEX[name] = load(path) if ResourceLoader.exists(path) else null
	return _TEX[name]


## the desk across the whole field; its top board is the ground line (y = 0)
func draw_desk() -> void:
	desk_drawn = true
	var gy: float = m2p(Vector2.ZERO).y
	var desk := tex("deskw")
	if desk == null:
		draw_rect(Rect2(area.position.x, gy, area.size.x, area.end.y - gy), Color("3b3f4a"))
		return
	var h := minf(desk.get_height(), area.end.y - gy)
	var x := area.position.x
	while x < area.end.x:                       # the wide desk is as wide as the field; tiles only if it ever grows
		draw_texture_rect_region(desk, Rect2(x, gy, desk.get_width(), h), Rect2(0, 0, desk.get_width(), h))
		x += desk.get_width()


## the stack of books: one column ending at x_right_m, h_m tall (the place the hero throws from). Below the
## desk's top the books go on behind it, so the stack eases up and down whole.
func draw_stack(x_right_m: float, h_m: float) -> void:
	if h_m <= 0.0:
		return
	var gy: float = m2p(Vector2.ZERO).y
	var top_y: float = m2p(Vector2(0, h_m)).y
	var right: float = m2p(Vector2(x_right_m, 0)).x
	if tex("book0") == null:
		draw_rect(Rect2(right - mlen(2.1), top_y, mlen(2.1), gy - top_y), Color("4a5060"))
		return
	var y := top_y
	var i := 0
	while y < gy and i < 64:
		var bt: Texture2D = tex("book%d" % (i % BOOKS))
		draw_texture(bt, Vector2(right + BOOK_JITTER[i % BOOK_JITTER.size()] - bt.get_width(), y))
		y += bt.get_height()
		i += 1


## the ruler gate standing on end at x_m: its top end up, the rest under the desk
func draw_ruler(x_m: float, thick_m: float, h_m: float) -> void:
	var top_left: Vector2 = m2p(Vector2(x_m, h_m))
	var size := Vector2(mlen(thick_m), mlen(h_m))
	var ruler := tex("ruler")
	if ruler != null:
		draw_texture_rect_region(ruler, Rect2(top_left, size), Rect2(0, 0, ruler.get_width(), minf(size.y, ruler.get_height())))
	else:
		draw_rect(Rect2(top_left, size), Color("8a5a36"))
