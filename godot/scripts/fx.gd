extends RefCounted
## One-shot pixel effects baked from pixelfx (https://github.com/patch-gg/pixelfx, MIT; see art/fx/LICENSE.pixelfx.txt
## and NOTICE.pixelfx.md). Each lives in art/fx as a transparent sheet plus its Aseprite-style JSON (frame rects, fps,
## pivot), recoloured to the game's ramps when it was baked. Drawn 1:1 inside the world view, so it snaps with the art.
##
##   Fx.spawn(view, "collect-burst", view.m2p(sim.pos))
##
## Re-bake (from a pixelfx checkout): node tools/render.mjs <id> --sheet --no-actor --opts '{"palette":[...]}'
## The palettes used are in EFFECTS below. The leo/* ones use the rain ramp #1a2034 #2a3450 #3e4c6c #5a6a8e #7486ac
## #a4b4d0 #dce6f4 (the terminal: the cyan of collect-burst).

const DIR := "res://art/fx/"
## name -> the anchor in the frame that goes on the given point (null: the effect's own pivot, its floor point)
##   collect-burst: pickups/collect-burst, palette #060a14 #0e1a33 #1e3a5c #2a6a8a #3aa8c0 #8ae8f8 #d4f8ff #ffffff
##   poof: spawn/poof, palette #1a2034 #3e4c6c #5a6a8e #7486ac #a4b4d0 #dce6f4, stars #3aa8c0 #8ae8f8 #d4f8ff
const EFFECTS := {
	"collect-burst": Vector2(56, 64),   # the flash's centre, so the burst sits on the paper at the goal
	"poof": null,                       # on the floor point where the paper came down
	# our own, drawn for Leo (42 px) with the pixelfx method; sources in art/fx_src/*.js, rendered from pixelfx/src/fx/leo/
	"step-splash": null,                # under the planted foot (pivot: the floor point)
	"terminal-pulse": null,             # on the wrist terminal's screen (pivot: the screen; the arcs go right)
	"soft-landing": null,               # under his feet after a high drop (pivot: the floor point)
}
const Z := 40                           # over the level and the hero, under the near rain (50)

static var _cache := {}


static func frames_of(name: String) -> Dictionary:
	if _cache.has(name):
		return _cache[name]
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + name + ".json"))
	var tex: Texture2D = load(DIR + name + ".png")
	var px: Dictionary = meta["meta"]["pixelfx"]
	var sf := SpriteFrames.new()
	sf.add_animation("play")
	sf.set_animation_loop("play", bool(px["loop"]))
	sf.set_animation_speed("play", float(px["fps"]))
	for f in meta["frames"]:
		var r: Dictionary = f["frame"]
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(r["x"], r["y"], r["w"], r["h"])
		sf.add_frame("play", at)
	var pivot := Vector2(px["pivot"][0], px["pivot"][1])
	var out := {"frames": sf, "anchor": EFFECTS[name] if EFFECTS.get(name) != null else pivot}
	_cache[name] = out
	return out


## plays one effect once at a point in the parent's pixels; it frees itself when done
static func spawn(parent: Node, name: String, at: Vector2) -> AnimatedSprite2D:
	var d := frames_of(name)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = d["frames"]
	s.centered = false
	s.offset = -Vector2(d["anchor"])
	s.position = at.round()
	s.z_index = Z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(s)
	s.reset_physics_interpolation()     # placed, not moved: no in-between frame from (0, 0)
	s.play("play")
	s.animation_finished.connect(s.queue_free)
	return s
