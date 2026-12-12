extends AnimatedSprite2D
## The hero: side-view frames baked in pixelcore (art/hero in the repo root) and cut out by tools/cutout.gd into
## res://art/hero/<clip>.png, one strip of 64 px cells per clip, facing right. His feet are at FEET in every cell,
## so `position` is the point between his feet (art px of the WorldView).
##
## main.gd moves him: walk_to(x) along the ledge, throw() on launch. RELEASE_FRAME is the frame of the throw
## whose hand is at world.hand: the body leaves the hand there.

const CELL := 64
const FEET := Vector2(30, 56)
const CLIPS := {                      # name: [frames, fps, loops]
	"idle": [4, 5.0, true],
	"walk": [8, 12.0, true],
	"throw": [6, 12.0, false],
}
const WALK_SPEED := 1.09              # m/s: the no-slide speed of the walk strip: a planted foot moves 2 x 0.18 H
                                      # in 0.62 of a cycle (createBiped), H = 40 px, cycle 8 frames at 12 fps, 32 px/m
const RELEASE_FRAME := 2

var x_m := 0.0                        # where he stands, metres
var target_m := 0.0
var pace := 1.0                       # x WALK_SPEED, with speed_scale the same: the feet still do not slide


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


## advance the walk; returns true while he is still on the way
func tick(delta: float) -> bool:
	if animation != "walk":
		return false
	var d := target_m - x_m
	var s := WALK_SPEED * pace * delta
	if absf(d) <= s:
		arrive()
		return false
	x_m += signf(d) * s
	return true
