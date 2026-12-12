extends AnimatedSprite2D
## The hero, played by the player: walks, jumps, climbs the things that let him, throws from the stack of books.
## Side-view frames baked in pixelcore (art/hero in the repo root) and cut out by tools/cutout.gd into
## res://art/leo/<clip>.png (Leo; the old kid is in art/hero), one strip of 64 px cells per clip, facing right. His feet are at FEET in every cell,
## so `position` is the point between his feet (art px of the WorldView).
##
## main.gd gives him each frame the solid things of the level (`solids`: boxes standing on the desk, in metres) and
## the input, and calls tick() once per physics tick (60 Hz). His own physics is the level's: g = 9.8 up and down (the
## same g as the ball: this is a physics textbook, so no faster fall), a jump of JUMP_H. The jump's feel follows the
## platformer skill (vendor/gamedev-skills, genres/platformer): coyote time and a jump buffer counted in whole ticks,
## a release cut for a short hop, and an exact step so the apex is the height asked for.
##   modes: auto (walks in by himself) · ground · air · climb · mantle (over the top) · throw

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
const PACE := 1.5                     # the player's walk: x WALK_SPEED, the walk frames x the same (no slide)
const RELEASE_FRAME := 2
const GRAVITY := 9.8
const JUMP_H := 1.0                   # m: how high a jump lifts his feet
const HALF_W := 0.2                   # m: half his width, for running into things
const CLIMB_FACE := 9.0 / 32.0        # m: the wall face in front of his feet while he climbs (art/hero main.js CLIMB_FACE)
const CLIMB_REACH := 1.1              # m: his hands above his feet at the top of a climb stroke
const CLIMB_STEP := 0.625             # m climbed per hand-over-hand cycle (0.5 H): the frames follow the height
const CLIMB_SPEED := 1.2              # m/s
const LAND_T := 0.1                   # s on the landing squash
const MANTLE_T := [0.15, 0.2]         # s on each mantle frame
const TOUCH := 0.03                   # m: how near a face counts as touching it
const COYOTE_TICKS := 6               # 0.1 s at 60 Hz: a jump still fires this long after he walked off an edge
const BUFFER_TICKS := 7               # 0.12 s: a press this long before landing jumps on the landing tick
const JUMP_CUT := 0.5                 # rising speed x this when the jump key is let go: a tap is a 0.25 m hop
const NEVER := -1000000

var x_m := 0.0                        # where his feet are, metres
var y_m := 0.0
var vy := 0.0
var mode := "ground"
var target_m := 0.0                   # where the walk in ends, and the throw spot
var solids: Array = []                # [{ id, x0, x1, top, climb }]: what stands on the desk, from main.gd
var min_x := -INF                     # the page edges he cannot pass
var max_x := INF
var blocked := false                  # this tick a solid or an edge stopped him
var on := ""                          # the id of the solid he stands on ("" = the desk)
var facing := 1

var _grip: Dictionary = {}            # while climbing: { s = the solid, side = -1 its left face | +1 its right face }
var _t := 0.0
var _land := 0.0
var _climb_y0 := 0.0
var _tick := 0
var _last_ground := NEVER          # the last tick he stood on something
var _last_press := NEVER           # the last tick a jump was pressed
var _held := false                 # the jump key is down (to cut the rise on release)


func _init() -> void:
	centered = false
	offset = -FEET
	var sf := SpriteFrames.new()
	for nm in CLIPS:
		var c: Array = CLIPS[nm]
		var tex: Texture2D = load("res://art/leo/%s.png" % nm)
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
	animation_finished.connect(func(): if animation == "throw": _stand())
	play("idle")


# ---------------------------------------------------------------- what main.gd calls

## walk in by himself to x (from from_x); the player takes over when he gets there
func walk_to(x: float, from_x := NAN) -> void:
	if not is_nan(from_x):
		x_m = from_x
	target_m = x
	mode = "auto"
	vy = 0.0
	_grip = {}
	_face_to(target_m - x_m)
	speed_scale = 1.0
	play("walk")


## stand at the throw spot (target_m), facing right, and stop whatever he was doing
func arrive() -> void:
	x_m = target_m
	_grip = {}
	_stand()
	_face_to(1)


func throw() -> void:
	arrive()
	mode = "throw"
	speed_scale = 1.0
	play("throw")


func is_walking() -> bool:
	return animation == "walk"


func released() -> bool:
	return animation != "throw" or frame >= RELEASE_FRAME


## the player has him: he moves on input
func controlled() -> bool:
	return mode == "ground" or mode == "air" or mode == "climb" or mode == "mantle"


## a climbable face right in front of him, or {}
func face_ahead() -> Dictionary:
	for s in solids:
		if not s.climb or y_m >= float(s.top) - 0.3:
			continue
		if facing > 0 and absf(x_m + HALF_W - float(s.x0)) < TOUCH:
			return { s = s, side = -1 }
		if facing < 0 and absf(x_m - HALF_W - float(s.x1)) < TOUCH:
			return { s = s, side = 1 }
	return {}


## one physics tick. ctl: { x = -1..1, up, down, jump_held (held); jump, up_pressed (pressed since the last tick) }
func tick(delta: float, ctl: Dictionary) -> void:
	blocked = false
	_tick += 1
	var held_before := _held
	_held = bool(ctl.get("jump_held", false))
	if bool(ctl.get("jump", false)) or (bool(ctl.get("up_pressed", false)) and face_ahead().is_empty()):
		_last_press = _tick
	if mode == "air" and held_before and not _held and vy > 0.0:
		vy *= JUMP_CUT                      # let go while rising: a shorter jump
	match mode:
		"auto":
			var d := target_m - x_m
			var s := WALK_SPEED * delta
			if absf(d) <= s:
				x_m = target_m
				on = _support_id(x_m, _support(x_m, 1000.0))
				y_m = _support(x_m, 1000.0)
				_stand()
			else:
				x_m += signf(d) * s
				y_m = _support(x_m, 1000.0)
		"throw":
			_ride()
		"ground":
			_ground(delta, ctl)
		"air":
			_air(delta, ctl)
		"climb":
			_climb(delta, ctl)
		"mantle":
			_mantle(delta)


# ---------------------------------------------------------------- modes

func _ground(delta: float, ctl: Dictionary) -> void:
	_ride()
	var ix := float(ctl.get("x", 0.0))
	if ix != 0.0:
		_face_to(ix)
	x_m = _move_x(x_m, ix * WALK_SPEED * PACE * delta)
	var g := face_ahead()
	if bool(ctl.get("up", false)) and not g.is_empty():
		_start_climb(g)
		return
	_last_ground = _tick
	if _try_jump():
		return
	var f := _support(x_m, y_m)
	if f < y_m - 0.02:                      # walked off an edge
		mode = "air"
		vy = 0.0
		on = ""
		return
	on = _support_id(x_m, y_m)
	_land = maxf(0.0, _land - delta)
	if _land > 0.0:
		_hold("jump", 4)
	elif ix != 0.0:
		speed_scale = PACE
		if animation != "walk" or not is_playing():
			play("walk")
	else:
		speed_scale = 1.0
		if animation != "idle" or not is_playing():
			play("idle")


func _air(delta: float, ctl: Dictionary) -> void:
	var ix := float(ctl.get("x", 0.0))
	if ix != 0.0:
		_face_to(ix)
	x_m = _move_x(x_m, ix * WALK_SPEED * PACE * delta)
	var g := face_ahead()
	if bool(ctl.get("up", false)) and not g.is_empty():
		_start_climb(g)                     # catch a wall in the air
		return
	if _try_jump():                         # coyote: just off an edge, a jump still fires
		return
	var y0 := y_m
	y_m += vy * delta - 0.5 * GRAVITY * delta * delta   # exact under constant g: the apex is JUMP_H
	vy -= GRAVITY * delta
	if vy <= 0.0:
		var f := _support(x_m, y0)
		if y_m <= f:
			y_m = f
			vy = 0.0
			mode = "ground"
			on = _support_id(x_m, f)
			_land = LAND_T
			_last_ground = _tick
			_hold("jump", 4)
			_try_jump()                         # a buffered press jumps on the landing tick
			return
	_hold("jump", 1 if vy > 1.2 else (3 if vy < -1.2 else 2))


## the jump, when a press is still in the buffer and he stood on something within the coyote window
func _try_jump() -> bool:
	if _tick - _last_press > BUFFER_TICKS or _tick - _last_ground > COYOTE_TICKS:
		return false
	_last_press = NEVER
	_last_ground = NEVER                    # both used up: no second jump out of the coyote window
	mode = "air"
	vy = sqrt(2.0 * GRAVITY * JUMP_H)
	if not _held:
		vy *= JUMP_CUT                      # the press was let go before it fired: a short hop
	on = ""
	_land = 0.0
	_hold("jump", 1)
	return true


func _start_climb(g: Dictionary) -> void:
	_grip = g
	var s: Dictionary = g.s
	mode = "climb"
	vy = 0.0
	on = ""
	_last_press = NEVER                    # the press that caught the wall is spent
	_last_ground = NEVER
	if int(g.side) < 0:
		x_m = float(s.x0) - CLIMB_FACE
		_face_to(1)
	else:
		x_m = float(s.x1) + CLIMB_FACE
		_face_to(-1)
	_climb_y0 = y_m
	_hold("climb", 0)


func _climb(delta: float, ctl: Dictionary) -> void:
	var s: Dictionary = _find(String(_grip.s.id))
	if s.is_empty():
		mode = "air"
		return
	_grip.s = s
	if bool(ctl.get("jump", false)):         # let go
		mode = "air"
		vy = 0.0
		_grip = {}
		return
	if bool(ctl.get("up", false)):
		y_m += CLIMB_SPEED * delta
	elif bool(ctl.get("down", false)):
		y_m -= CLIMB_SPEED * delta
	var floor_y := _support(x_m, y_m + 0.01)
	if y_m <= floor_y:                       # back down on the floor
		y_m = floor_y
		on = _support_id(x_m, floor_y)
		_grip = {}
		_stand()
		return
	if y_m >= float(s.top) - CLIMB_REACH:
		y_m = float(s.top) - CLIMB_REACH
		mode = "mantle"
		_t = 0.0
		_hold("mantle", 0)
		return
	_hold("climb", posmod(int(floor((y_m - _climb_y0) / CLIMB_STEP * 6.0)), 6))


func _mantle(delta: float) -> void:
	var s: Dictionary = _find(String(_grip.s.id))
	if s.is_empty():
		mode = "air"
		return
	var top := float(s.top)
	_t += delta
	if _t < MANTLE_T[0]:                     # hands on the edge, a knee up: he rises to them
		_hold("mantle", 0)
		y_m = lerpf(top - CLIMB_REACH, top - 0.8, _t / MANTLE_T[0])
	elif _t < MANTLE_T[0] + MANTLE_T[1]:    # crouched on the top
		_hold("mantle", 1)
		var mid := (float(s.x0) + float(s.x1)) * 0.5
		x_m = minf(float(s.x0) + 0.3, mid) if int(_grip.side) < 0 else maxf(float(s.x1) - 0.3, mid)
		y_m = top
	else:
		y_m = top
		on = String(s.id)
		_grip = {}
		_stand()


# ---------------------------------------------------------------- the solids

## the highest top under his feet at x that is not above `below` (the desk is 0)
func _support(x: float, below: float) -> float:
	var f := 0.0
	for s in solids:
		var t := float(s.top)
		if x + HALF_W > float(s.x0) and x - HALF_W < float(s.x1) and t <= below + 0.02 and t > f:
			f = t
	return f


func _support_id(x: float, f: float) -> String:
	if f <= 0.0:
		return ""
	for s in solids:
		if x + HALF_W > float(s.x0) and x - HALF_W < float(s.x1) and absf(float(s.top) - f) < 0.03:
			return String(s.id)
	return ""


## move along x by dx, stopping at the face of anything taller than his feet, and at the page edges
func _move_x(x: float, dx: float) -> float:
	if dx == 0.0:
		return x
	var nx := clampf(x + dx, min_x, max_x)
	for s in solids:
		if y_m >= float(s.top) - 0.02:
			continue
		var a := float(s.x0)
		var b := float(s.x1)
		if dx > 0.0 and x + HALF_W <= a + 0.001 and nx + HALF_W > a:
			nx = a - HALF_W
			blocked = true
		elif dx < 0.0 and x - HALF_W >= b - 0.001 and nx - HALF_W < b:
			nx = b + HALF_W
			blocked = true
	if (dx > 0.0 and nx >= max_x) or (dx < 0.0 and nx <= min_x):
		blocked = true
	return nx


## standing on a solid that moves (the stack eases to a new height): his feet go with its top
func _ride() -> void:
	if on == "":
		return
	var s := _find(on)
	if s.is_empty():
		on = ""
		return
	y_m = float(s.top)


func _find(id: String) -> Dictionary:
	for s in solids:
		if String(s.id) == id:
			return s
	return {}


func _stand() -> void:
	mode = "ground"
	vy = 0.0
	speed_scale = 1.0
	play("idle")


func _face_to(dx: float) -> void:
	if dx > 0.0:
		facing = 1
	elif dx < 0.0:
		facing = -1
	flip_h = facing < 0


func _hold(clip: String, f: int) -> void:
	if animation != clip:
		animation = clip
	stop()
	frame = f
