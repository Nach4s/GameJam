extends "res://scripts/sims/sim_base.gd"
## Both the preview and physical contact surfaces use these endpoints.
const View := preload("res://scripts/sims/origin_view.gd")

var ladder: Vector2
var tip: Vector2
var bridge: Vector2
var end: Vector2
var built := false
var climbed := false
var walked := false


func setup(lv: Dictionary, params: Dictionary) -> void:
	super.setup(lv, params)
	ladder = Vector2(p.ladder_x, p.ladder_y)
	tip = ladder + Vector2(world.ladder[0], world.ladder[1])
	bridge = Vector2(p.bridge_x, p.bridge_y)
	end = bridge + Vector2(world.bridge[0], world.bridge[1])
	built = false
	climbed = false
	walked = false


func feet() -> Vector2:
	return Vector2(world.console_x, 0)


func ladder_error() -> String:
	if ladder.y != 0:
		return "base"
	return "" if tip.x == world.cliff and tip.y == world.summit else "cliff"


func bridge_error() -> String:
	if bridge.y != world.summit or end.y != world.landing:
		return "height"
	if end.x < world.bank:
		return "short"
	return "over" if bridge.x > world.lip else ""


func place() -> void:
	var code := ladder_error()
	if code.is_empty():
		code = bridge_error()
	if code.is_empty():
		built = true
	else:
		finish(false, code)
		outcome.details = {"tip": tip.x if code == "cliff" else (end.y if code == "height" else end.x)}


func solids(_ledge: float, _wall_h: float, _open: bool) -> Array:
	var out := [
		{id = "cliff", x0 = world.cliff, x1 = bridge.x if built else world.lip, top = world.summit, climb = false, joined = true},
		{id = "bank", x0 = end.x if built else world.bank, x1 = 18, top = world.landing, climb = false, joined = true}
	]
	if built:
		out.append({id = "ladder", incline = true, x0 = ladder.x, x1 = tip.x, base = ladder.y, top = tip.y, climb = true})
		out.append({id = "plank", x0 = bridge.x, x1 = end.x, top = bridge.y, end_y = end.y, joined = true, climb = false})
	return out


func contact(surface: String) -> void:
	if not built or done:
		return
	if surface == "cliff":
		climbed = true
	elif climbed and surface == "plank":
		walked = true
	elif walked and surface == "bank":
		finish(true, "crossed")


func run_to_end() -> Dictionary:
	place()
	if built:
		finish(false, "needs_player")
	return outcome


func draw(view, _running: bool) -> void:
	View.draw(view, self)


func draw_captions(layer: Node2D, view) -> void:
	View.captions(layer, view, self)
