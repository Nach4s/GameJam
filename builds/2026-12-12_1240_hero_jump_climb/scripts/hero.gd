extends AnimatedSprite2D
## The hero: side-view frames baked in pixelcore (art/hero in the repo root) and cut out by tools/cutout.gd into
## res://art/hero/<clip>.png, one strip of 64 px cells per clip, facing right. His feet are at FEET in every cell,
## so `position` is the point between his feet (art px of the WorldView).
##
## main.gd moves him: walk_to(x) along the ledge, throw() on launch, run_route() to leave the page (walk, hop,
## climb: see run_route). RELEASE_FRAME is the frame of the throw
## whose hand is at world.hand: the body leaves the hand there.

const CELL := 64
const FEET := Vector2(30, 56)
const CLIPS := {                      # name: [frames, fps, loops]
	"idle": [4, 5.0, true],
	"walk": [8, 12.0, true],
	"throw": [6, 12.0, false],
	"jump": [6, 0.0, false],          # frames picked by the jump's phase: crouch, rise, apex, fall, land, recover
	"climb": [6, 0.0, false],         # frames picked by the height climbed
	"mantle": [2, 0.0, false],        # over the top: hands on the edge and a knee up, then crouched on top
}
const WALK_SPEED := 1.09              # m/s: the no-slide speed of the walk strip: a planted foot moves 2 x 0.18 H
                                      # in 0.62 of a cycle (createBiped), H = 40 px, cycle 8 frames at 12 fps, 32 px/m
const RELEASE_FRAME := 2
const GRAVITY := 9.8
const CLIMB_FACE := 9.0 / 32.0        # m: the wall face in front of his feet while he climbs (art/hero main.js CLIMB_FACE)
const CLIMB_REACH := 1.1              # m: his hands above his feet at the top of a climb stroke
const CLIMB_STEP := 0.625             # m climbed per hand-over-hand cycle (0.5 H): the frames follow the height, no slide
const CLIMB_SPEED := 0.9              # m/s
const JUMP_CROUCH := 0.1              # s on the crouch frame before a hop leaves the ground
const JUMP_LAND := 0.1                # s on the landing squash, then as long again on the recovery
const MANTLE_T := [0.15, 0.2]         # s on each mantle frame

var x_m := 0.0                        # where his feet are, metres
var y_m := 0.0
var target_m := 0.0
var pace := 1.0                       # x WALK_SPEED and CLIMB_SPEED (with speed_scale the same): the feet still do not slide

var route: Array = []                 # legs still to go (run_route)
var _leg: Dictionary = {}             # the leg he is on; empty = no route
var _t := 0.0


func _init() -> void:
	centered = false
	offset = -FEET
	var sf := SpriteFrames.new()
	for nm in CLIPS:
		var c: Array = CLIPS[nm]
		var tex: Texture2D = load("res://art/hero/%s.png" % nm)
		sf.add_animation(nm)
		sf.set_animation_speed(nm, c[1])
		sf.set_animation_loop(nm, c[2])
		for i in int(c[0]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * CELL, 0, CELL, CELL)
			sf.add_frame(nm, at)
	sf.remove_animation("default")
	sprite_frames = sf
	animation_finished.connect(func(): if animation == "throw": play("idle"))
	play("idle")


func walk_to(x: float, from_x := NAN) -> void:
	if not is_nan(from_x):
		x_m = from_x
	target_m = x
	if absf(target_m - x_m) > 0.01:
		flip_h = target_m < x_m
		play("walk")


func arrive() -> void:
	route.clear()
	_leg = {}
	x_m = target_m
	flip_h = false
	if animation == "walk":
		play("idle")


func throw() -> void:
	arrive()
	play("throw")


func is_walking() -> bool:
	return animation == "walk"


func released() -> bool:
	return animation != "throw" or frame >= RELEASE_FRAME


## Leave by a route of legs, each a Dictionary:
##   { walk = x }                              walk to x on the floor he is on
##   { hop = Vector2(x, y), clear = h }         a jump that lands at (x, y), its top h above the higher end
##   { climb = face_x, top = y, over = x }      walk up to a wall face, climb it, get over the top, stand at (over, y)
func run_route(legs: Array) -> void:
	route = legs.duplicate(true)
	_next_leg()


func on_route() -> bool:
	return not _leg.is_empty()


## where he is in the route, for checks: the leg kind or ""
func leg() -> String:
	return "" if _leg.is_empty() else String(_leg.kind)


func _next_leg() -> void:
	if route.is_empty():
		_leg = {}
		play("idle")
		return
	var l: Dictionary = route.pop_front()
	_t = 0.0
	if l.has("walk"):
		_leg = { kind = "walk" }
		walk_to(float(l.walk))
		if animation != "walk":
			_next_leg()
	elif l.has("hop"):
		var p1: Vector2 = l.hop
		var peak := maxf(y_m, p1.y) + float(l.get("clear", 0.3))
		var t_up := sqrt(2.0 * (peak - y_m) / GRAVITY)
		var t_dn := sqrt(2.0 * (peak - p1.y) / GRAVITY)
		_leg = { kind = "hop", p0 = Vector2(x_m, y_m), p1 = p1, vy = GRAVITY * t_up, T = t_up + t_dn }
		flip_h = p1.x < x_m
		_hold("jump", 0)
	elif l.has("climb"):
		var at := float(l.climb) - CLIMB_FACE
		if absf(x_m - at) > 0.01:              # first up to the face
			route.push_front(l)
			route.push_front({ walk = at })
			_next_leg()
			return
		_leg = { kind = "climb", y0 = y_m, to = float(l.top) - CLIMB_REACH, top = float(l.top), over = float(l.over) }
		flip_h = false
		_hold("climb", 0)


func _hold(clip: String, f: int) -> void:
	if animation != clip:
		animation = clip
	stop()
	frame = f


## advance the walk or the route; returns true while he moved
func tick(delta: float) -> bool:
	if not _leg.is_empty() and _leg.kind != "walk":
		_route_tick(delta)
		return true
	if animation != "walk":
		if not _leg.is_empty():
			_next_leg()
		return false
	var d := target_m - x_m
	var s := WALK_SPEED * pace * delta
	if absf(d) <= s:
		if _leg.is_empty():
			arrive()
		else:
			x_m = target_m
			_next_leg()
		return false
	x_m += signf(d) * s
	return true


func _route_tick(delta: float) -> void:
	_t += delta
	match String(_leg.kind):
		"hop":
			var T: float = _leg.T
			var p0: Vector2 = _leg.p0
			var p1: Vector2 = _leg.p1
			var tau := _t - JUMP_CROUCH
			if tau < 0.0:
				_hold("jump", 0)
			elif tau < T:
				var vy: float = float(_leg.vy) - GRAVITY * tau
				x_m = p0.x + (p1.x - p0.x) * tau / T
				y_m = p0.y + float(_leg.vy) * tau - 0.5 * GRAVITY * tau * tau
				_hold("jump", 1 if vy > 1.2 else (3 if vy < -1.2 else 2))
			else:
				x_m = p1.x
				y_m = p1.y
				if tau < T + JUMP_LAND:
					_hold("jump", 4)
				elif tau < T + 2.0 * JUMP_LAND:
					_hold("jump", 5)
				else:
					_next_leg()
		"climb":
			var to: float = _leg.to
			if y_m < to:
				y_m = minf(to, y_m + CLIMB_SPEED * pace * delta)
				_hold("climb", int(floor((y_m - float(_leg.y0)) / CLIMB_STEP * 6.0)) % 6)
				_t = 0.0
			elif _t < MANTLE_T[0]:                # hands on the edge, a knee up: he rises to them
				_hold("mantle", 0)
				y_m = lerpf(to, float(_leg.top) - 0.8, _t / MANTLE_T[0])
			elif _t < MANTLE_T[0] + MANTLE_T[1]:   # crouched on the top
				_hold("mantle", 1)
				x_m = float(_leg.over)
				y_m = float(_leg.top)
			else:
				_next_leg()
