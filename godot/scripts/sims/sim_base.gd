extends RefCounted

const UI := preload("res://scripts/ui_theme.gd")
## Base of every level simulation.
##
## A level is data (levels/*.json); its "sim" field names one of these scripts (see level_data.gd SIMS).
## A sim is pure maths on a FIXED step, so the same parameters always give the same outcome, at any frame
## rate, in the game and in the headless test (tools/test_levels.gd).
##
## To add a new kind of obstacle: copy projectile.gd, override setup / step / draw, register it in SIMS.

const DT := 1.0 / 240.0          # one simulation step, seconds
const STACK_W := 2.1             # m: the stack of books is one column of books this wide, ending at ledge_end()
const MAX_TIME := 30.0           # a run that has not ended by then ends as "timeout"

var level: Dictionary = {}
var world: Dictionary = {}       # level["world"]: the sim-specific layout (walls, targets, gravity …)
var p: Dictionary = {}           # parameter id -> float value
var t := 0.0
var steps := 0
var done := false
var outcome: Dictionary = {}     # { "win": bool, "code": String } once done


func setup(level_: Dictionary, params: Dictionary) -> void:
	level = level_
	world = level.get("world", {})
	p = params.duplicate()
	t = 0.0
	steps = 0
	done = false
	outcome = {}


## One fixed step. Override; call finish() when the run ends.
func step() -> void:
	pass


func finish(win: bool, code: String) -> void:
	if done:
		return
	done = true
	outcome = {"win": win, "code": code}


## Runs to the end at once (the headless test and the solvers use it).
func run_to_end() -> Dictionary:
	while not done and t < MAX_TIME:
		step()
	if not done:
		finish(false, "timeout")
	return outcome


## Draws the sim's world and its moving parts into a WorldView (scripts/world_view.gd). Override.
## `running` is false for the preview drawn while the player is still setting the parameters.
func draw(_view, _running: bool) -> void:
	pass


## World labels share the 2× HUD layer so their glyphs render at screen resolution.
func _caption(layer: Node2D, view, at: Vector2, caption: String, color: Color, size := 8) -> void:
	var baseline: Vector2 = view.m2p(at) * 2.0
	var font: Font = UI.font()                # the game's pixel font, with the HUD's hard 2 px shadow
	baseline = baseline.round()
	layer.draw_string(font, baseline + Vector2(2, 2), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.85))
	layer.draw_string(font, baseline, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## The world box the view must fit, in metres: Rect2(x, y, w, h) with y up. Override if needed.
## A wide level (width over 20 m) starts at world.x0 (default 0) and scrolls: scripts/world_view.gd.
func bounds() -> Rect2:
	return Rect2(float(world.get("x0", 0.0)), 0, float(world.get("width", 12.0)), float(world.get("height", 7.0)))
