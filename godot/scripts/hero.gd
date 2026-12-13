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
	"mantle": [6, 0.0, false],        # over the top: hands on the edge, pull, press, over, crouched on top, rising
}
const WALK_SPEED := 1.09              # m/s: the no-slide speed of the walk strip: a planted foot moves 2 x 0.18 H
                                      # in 0.62 of a cycle (createBiped), H = 40 px, cycle 8 frames at 12 fps, 32 px/m
const PACE := 2.2                     # the walk, his own and the walk-in: x WALK_SPEED (2.4 m/s), the walk frames x the same (no slide)
const RELEASE_FRAME := 2
const GRAVITY := 9.8
const JUMP_H := 1.0                   # m: how high a jump lifts his feet
const HALF_W := 0.2                   # m: half his width, for running into things
const CLIMB_FACE := 9.0 / 32.0        # m: the wall face in front of his feet while he climbs (art/hero main.js CLIMB_FACE)
const CLIMB_REACH := 1.1              # m: his hands above his feet at the top of a climb stroke
const CLIMB_STEP := 0.625             # m climbed per hand-over-hand cycle (0.5 H): the frames follow the height
const CLIMB_SPEED := 1.2              # m/s
const SHOE_MU := 0.9                  # his sneakers on the floor: speeding up and braking are both mu g (8.8 m/s2, 0.27 s to full pace)
const AIR_CONTROL := 4.0              # m/s2: the little he can steer in the air; his run carries over
const TAKEOFF_TICKS := 3              # ticks the crouch frame shows while he already rises: the jump reads, the physics waits for nothing
const HARD_LANDING := 5.5             # m/s: an impact over this (a drop of 1.5 m or more; his own jump lands at 4.4) raises dust
const LAND_T := 0.1                   # s on the landing squash
const MANTLE_SPEED := 1.8            # m/s: how fast his feet rise to the top while he pulls himself over
const MANTLE_BANDS := [0.675, 0.425, 0.2]   # m of the ledge still above his feet: frames 0 | 1 | 2 | 3 (art/leo MANTLE_AT: 0.8, 0.55, 0.3, 0.1)
const MANTLE_OVER := 0.3             # m: over the edge while the last 0.3 m of the rise goes (frame 3), to 0.3 m past it
const MANTLE_TOP_T := [0.1, 0.08]    # s crouched on the top (frame 4), then rising (frame 5)
## animation cancels (Dead Cells-style: the wind-up and the recovery show, but input never waits for them)
const LAND_CANCEL := 2.0 / 60.0       # s: the landing squash shows at least this long; then a step or a jump ends it
const MANTLE_CANCEL := 3.0 / 60.0     # s on the top: then a step, a jump or up stands him up and acts at once
const TOUCH := 0.03                   # m: how near a face counts as touching it
const COYOTE_TICKS := 6               # 0.1 s at 60 Hz: a jump still fires this long after he walked off an edge
const BUFFER_TICKS := 7               # 0.12 s: a press this long before landing jumps on the landing tick
const JUMP_CUT := 0.5                 # rising speed x this when the jump key is let go: a tap is a 0.25 m hop
const NEVER := -1000000
const LADDER_REACH := 0.35            # m: his feet this near a ladder's line and Up takes it

var x_m := 0.0                        # where his feet are, metres
var y_m := 0.0
var vy := 0.0
var vx := 0.0                         # m/s along the floor: he speeds up and slides to a stop by friction
var mu := SHOE_MU                     # the floor's grip: a level sets it (ice 0.1, rubber 1.0)
signal stepped                        # a foot plants (walk frames 0 and 4)
signal jumped
signal grabbed                        # his hands catch a face to climb
signal climb_stroke                   # a hand over hand
signal mantled                        # he starts over a top
signal pressed                        # the console press lands (RELEASE_FRAME of the press clip)
var gravity_mps2 := GRAVITY           # local field; the initial jump impulse always stays the same
signal landed(impact: float)          # he touched down, falling at impact m/s: main.gd raises dust after a high drop
var mode := "ground"
var target_m := 0.0                   # where the walk in ends, and the throw spot
var solids: Array = []                # [{ id, x0, x1, top, climb }]: what stands on the desk, from main.gd
                                      # optional keys (a wide level's route, scripts/route.gd): oneway = a thin deck
                                      # (walk under it, jump up through it, S drops through), ladder = Up climbs it
var pits: Array = []                  # [[x0, x1], …] m: no ground at y = 0 here; he falls in (main.gd brings him back)
const PIT := -100.0                   # m: the "floor" of a pit
var min_x := -INF                     # the page edges he cannot pass
var max_x := INF
var blocked := false                  # this tick a solid or an edge stopped him
var on := ""                          # the id of the solid he stands on ("" = the desk)
var facing := 1

var _grip: Dictionary = {}            # while climbing: { s = the solid, side = -1 its left face | +1 its right face }
var _t := 0.0
var _land := 0.0
var _land_full := 0.0                  # the squash this landing started with (for LAND_CANCEL)
var _climb_y0 := 0.0
var _mantle_d := 0.0                  # m of the ledge still above his feet while he mantles; 0 once he is on the top
var _tick := 0
var _last_ground := NEVER          # the last tick he stood on something
var _last_press := NEVER           # the last tick a jump was pressed
var _held := false                 # the jump key is down (to cut the rise on release)
var _takeoff := 0                  # ticks left on the crouch frame after a jump fires
var _seen := ""                    # the clip and frame last shown, for the sound signals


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
	frame_changed.connect(_on_frame)
	animation_changed.connect(_on_frame)
	play("idle")


# ---------------------------------------------------------------- what main.gd calls

## walk in by himself to x (from from_x); the player takes over when he gets there
func walk_to(x: float, from_x := NAN) -> void:
	if not is_nan(from_x):
		x_m = from_x
	target_m = x
	mode = "auto"
	vy = 0.0
	vx = 0.0
	_grip = {}
	_face_to(target_m - x_m)
	speed_scale = PACE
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


## the slanted ladder he is on, or {}: the view leans him onto its rails
func on_incline() -> Dictionary:
	if mode == "climb" and not _grip.is_empty() and _grip.s.has("incline"):
		return _grip.s
	return {}


## a climbable face right in front of him, or {}
func face_ahead() -> Dictionary:
	for s in solids:
		if not s.climb or y_m >= float(s.top) - 0.3 or s.get("oneway", false):
			continue
		if s.get("ladder", false):
			if absf(x_m - float(s.x0)) < LADDER_REACH and y_m >= float(s.get("bottom", 0.0)) - 0.05:
				return { s = s, side = -1 if facing > 0 else 1 }
			continue
		if s.has("incline"):
			# a slanted ladder is caught from anywhere near its foot, even a step past it under the rails: he steps onto it
			if mode == "ground" and x_m - s.x0 >= -0.9 and x_m - s.x0 <= 1.2 and absf(y_m - s.base) < 0.05:
				return {s = s, side = -1}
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
			var s := WALK_SPEED * PACE * delta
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
			_mantle(delta, ctl)


# ---------------------------------------------------------------- modes

func _ground(delta: float, ctl: Dictionary) -> void:
	_ride()
	var ix := float(ctl.get("x", 0.0))
	if ix != 0.0:
		_face_to(ix)
	vx = move_toward(vx, ix * WALK_SPEED * PACE, mu * gravity_mps2 * delta)
	x_m = _move_x(x_m, vx * delta)
	if blocked:
		vx = 0.0
	var g := face_ahead()
	if bool(ctl.get("up", false)) and not g.is_empty():
		_start_climb(g)
		return
	if bool(ctl.get("down", false)) and _drop_down():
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
	on = _support_id(x_m, f)
	if on != "":
		y_m = f
	_land = maxf(0.0, _land - delta)
	if _land > 0.0 and ix != 0.0 and _land_full - _land >= LAND_CANCEL:
		_land = 0.0                         # he steps out of the squash: the walk shows on this tick
	if _land > 0.0:
		_hold("jump", 4)
	elif absf(vx) > 0.05:
		speed_scale = absf(vx) / WALK_SPEED   # the frames keep pace with his feet: no slide while he speeds up or stops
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
	vx = move_toward(vx, ix * WALK_SPEED * PACE, AIR_CONTROL * delta)
	x_m = _move_x(x_m, vx * delta)
	if blocked:
		vx = 0.0
	var g := face_ahead()
	if bool(ctl.get("up", false)) and not g.is_empty():
		_start_climb(g)                     # catch a wall in the air
		return
	if _try_jump():                         # coyote: just off an edge, a jump still fires
		return
	var y0 := y_m
	y_m += vy * delta - 0.5 * gravity_mps2 * delta * delta
	vy -= gravity_mps2 * delta
	if vy <= 0.0:
		var f := _support(x_m, y0)
		if y_m <= f:
			var impact := -vy                   # how fast he hit: a drop off a high ledge lands heavier than a hop
			y_m = f
			vy = 0.0
			mode = "ground"
			on = _support_id(x_m, f)
			_land = LAND_T * clampf(impact / sqrt(2.0 * GRAVITY * JUMP_H), 0.6, 1.3)   # a high drop squats a bit longer, never for long
			_land_full = _land
			landed.emit(impact)
			_last_ground = _tick
			_hold("jump", 4)
			_try_jump()                         # a buffered press jumps on the landing tick
			return
	if _takeoff > 0:
		_takeoff -= 1
		_hold("jump", 0)                      # the crouch, while he already rises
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
	_takeoff = TAKEOFF_TICKS
	_hold("jump", 0)
	jumped.emit()
	return true


## S on a route: at a ladder's top he swings onto it and climbs down; on a thin deck he drops through it
func _drop_down() -> bool:
	for s in solids:
		if s.get("ladder", false) and absf(x_m - float(s.x0)) < LADDER_REACH and absf(y_m - float(s.top)) < 0.03:
			_grip = { s = s, side = -1 if facing > 0 else 1 }
			mode = "climb"
			vx = 0.0
			vy = 0.0
			on = ""
			x_m = float(s.x0) - CLIMB_FACE * facing
			y_m = float(s.top) - CLIMB_REACH - 0.01
			_climb_y0 = y_m
			_last_ground = NEVER
			_hold("climb", 0)
			grabbed.emit()
			return true
	var deck := _find(on)
	if not deck.is_empty() and deck.get("oneway", false):
		mode = "air"
		vy = 0.0
		on = ""
		y_m -= 0.05
		_last_ground = NEVER
		return true
	return false


func _start_climb(g: Dictionary) -> void:
	_grip = g
	var s: Dictionary = g.s
	mode = "climb"
	vy = 0.0
	vx = 0.0
	on = ""
	_last_press = NEVER                    # the press that caught the wall is spent
	_last_ground = NEVER
	if s.has("incline"):
		x_m = s.x0
		_face_to(1)
		_climb_y0 = y_m
		_hold("climb", 0)
		grabbed.emit()
		return
	if int(g.side) < 0:
		x_m = float(s.x0) - CLIMB_FACE
		_face_to(1)
	else:
		x_m = float(s.x1) + CLIMB_FACE
		_face_to(-1)
	var rise := float(s.top) - y_m
	if rise <= CLIMB_REACH:                 # a low ledge, in reach already: no climb, he pulls himself straight over
		_begin_mantle(rise)
		return
	_climb_y0 = y_m
	_hold("climb", 0)
	grabbed.emit()


func _climb(delta: float, ctl: Dictionary) -> void:
	var s: Dictionary = _find(String(_grip.s.id))
	if s.is_empty():
		mode = "air"
		return
	_grip.s = s
	if bool(ctl.get("jump", false)):         # let go
		if s.has("incline"):
			x_m = minf(x_m, float(s.x1) - HALF_W)
		mode = "air"
		vy = 0.0
		_grip = {}
		return
	if bool(ctl.get("up", false)):
		y_m += CLIMB_SPEED * delta
	elif bool(ctl.get("down", false)):
		y_m -= CLIMB_SPEED * delta
	if s.has("incline"):
		y_m = clampf(y_m, s.base, s.top)
		x_m = lerpf(s.x0, s.x1, inverse_lerp(s.base, s.top, y_m))
		if y_m == s.top or y_m == s.base:
			on = _support_id(x_m, y_m)
			_grip = {}
			_last_press = NEVER
			_stand()
		else:
			_hold("climb", posmod(floori((y_m - _climb_y0) / CLIMB_STEP * 6.0), 6))
		return
	var floor_y := _support(x_m, y_m + 0.01)
	if y_m <= floor_y:                       # back down on the floor
		y_m = floor_y
		on = _support_id(x_m, floor_y)
		_grip = {}
		_stand()
		return
	if y_m >= float(s.top) - CLIMB_REACH:
		y_m = float(s.top) - CLIMB_REACH
		_begin_mantle(CLIMB_REACH)
		return
	_hold("climb", posmod(int(floor((y_m - _climb_y0) / CLIMB_STEP * 6.0)), 6))


## over the top from d m below it: the frames follow how far is left, so a low ledge starts part way through
func _begin_mantle(d: float) -> void:
	mode = "mantle"
	vy = 0.0
	vx = 0.0
	_mantle_d = d
	mantled.emit()
	_t = 0.0
	_mantle_pose()


## feet rise steadily to the top and, over the last MANTLE_OVER of it, move over the edge; then a crouch and up
func _mantle(delta: float, ctl: Dictionary = {}) -> void:
	var s: Dictionary = _find(String(_grip.s.id))
	if s.is_empty():
		mode = "air"
		return
	_grip.s = s
	if _mantle_d > 0.0:
		_mantle_d = maxf(0.0, _mantle_d - MANTLE_SPEED * delta)
	else:
		_t += delta
		var acts := float(ctl.get("x", 0.0)) != 0.0 or bool(ctl.get("jump", false)) or bool(ctl.get("up_pressed", false)) \
			or _tick - _last_press <= BUFFER_TICKS
		if _t >= MANTLE_TOP_T[0] + MANTLE_TOP_T[1] or (acts and _t >= MANTLE_CANCEL):
			# done, or cancelled: he stands on the top; a buffered jump fires on his first ground tick
			y_m = float(s.top)
			on = String(s.id)
			_grip = {}
			_stand()
			return
	_mantle_pose()


## his place and frame for the mantle's progress (_mantle_d, _t)
func _mantle_pose() -> void:
	var s: Dictionary = _grip.s
	var top := float(s.top)
	var side := int(_grip.side)
	var mid := (float(s.x0) + float(s.x1)) * 0.5
	var x_face := float(s.x0) - CLIMB_FACE if side < 0 else float(s.x1) + CLIMB_FACE
	var x_over := minf(float(s.x0) + 0.3, mid) if side < 0 else maxf(float(s.x1) - 0.3, mid)
	var q := clampf((MANTLE_OVER - _mantle_d) / MANTLE_OVER, 0.0, 1.0)
	x_m = lerpf(x_face, x_over, q)
	y_m = top - _mantle_d
	if _mantle_d > 0.0:
		var f := 3
		for i in MANTLE_BANDS.size():
			if _mantle_d >= MANTLE_BANDS[i]:
				f = i
				break
		_hold("mantle", f)
	else:
		_hold("mantle", 4 if _t < MANTLE_TOP_T[0] else 5)


# ---------------------------------------------------------------- the solids

## A joined walkway meets its neighbours at the foot centre, without the
## usual half-foot edge overlap. Ladders are grips, never floors or walls.
func _surface(s: Dictionary, x: float) -> float:
	if s.has("incline") or s.get("ladder", false):
		return -INF
	if s.has("joined"):
		if x < float(s.x0) or x >= float(s.x1):
			return -INF
	elif x + HALF_W <= float(s.x0) or x - HALF_W >= float(s.x1):
		return -INF
	if s.has("end_y"):
		return lerpf(s.top, s.end_y, inverse_lerp(s.x0, s.x1, x))
	return float(s.top)


## The highest top under his feet at x that is not above `below`.
func _support(x: float, below: float) -> float:
	var f := PIT if _over_pit(x) else 0.0
	for s in solids:
		var t := _surface(s, x)
		if t <= below + 0.02 and t > f:
			f = t
	return f


## his whole width is over a pit: no ground under him at y = 0
func _over_pit(x: float) -> bool:
	for p in pits:
		if x - HALF_W >= float(p[0]) and x + HALF_W <= float(p[1]):
			return true
	return false


func _support_id(x: float, f: float) -> String:
	if f <= 0.0:
		return ""
	for s in solids:
		if absf(_surface(s, x) - f) < 0.03:
			return String(s.id)
	return ""


## move along x by dx, stopping at the face of anything taller than his feet, and at the page edges
func _move_x(x: float, dx: float) -> float:
	if dx == 0.0:
		return x
	var nx := clampf(x + dx, min_x, max_x)
	if y_m < -0.02:
		for p in pits:                          # down in a pit: its sides are walls
			if x - HALF_W >= float(p[0]) - 0.001 and x + HALF_W <= float(p[1]) + 0.001:
				nx = clampf(nx, float(p[0]) + HALF_W, float(p[1]) - HALF_W)
	for s in solids:
		if y_m >= float(s.top) - 0.02 or s.get("oneway", false) or s.get("ladder", false) or s.has("incline") or s.has("end_y"):
			continue
		var a := float(s.x0)
		var b := float(s.x1)
		if s.has("joined"):
			if dx > 0 and x < a and nx + HALF_W > a:
				nx = a - HALF_W
				blocked = true
			elif dx < 0 and x >= b and nx < b:
				nx = b
				blocked = true
		elif dx > 0.0 and x + HALF_W <= a + 0.001 and nx + HALF_W > a:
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
	y_m = _surface(s, x_m) if s.has("end_y") else float(s.top)


func _find(id: String) -> Dictionary:
	for s in solids:
		if String(s.id) == id:
			return s
	return {}


func _stand() -> void:
	mode = "ground"
	vy = 0.0
	vx = 0.0
	speed_scale = 1.0
	play("idle")


## the sounds that follow the frames: a planted foot, a climb stroke, the press
func _on_frame() -> void:
	var now := "%s:%d" % [animation, frame]
	if now == _seen:
		return
	_seen = now
	if animation == "walk" and (frame == 0 or frame == 4) and (mode == "ground" or mode == "auto"):
		stepped.emit()
	elif animation == "climb" and (frame == 0 or frame == 3) and mode == "climb" and _climb_y0 != y_m:
		climb_stroke.emit()
	elif animation == "throw" and frame == RELEASE_FRAME:
		pressed.emit()


func _face_to(dx: float) -> void:
	if dx > 0.0:
		facing = 1
	elif dx < 0.0:
		facing = -1
	flip_h = facing < 0


func _hold(clip: String, f: int) -> void:
	if animation != clip:
		animation = clip
	pause()                                  # not stop(): that resets the frame to 0 first (a false frame signal)
	frame = f
