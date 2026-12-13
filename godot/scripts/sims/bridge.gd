extends "res://scripts/sims/sim_base.gd"
## A rigid, guided platform hung from one lifting eye. The side guides resist
## tipping, so only the total supported weight acts on the two upper cables.

const BridgeView := preload("res://scripts/sims/bridge_view.gd")

var left_anchor: Vector2
var right_anchor: Vector2
var eye: Vector2
var left_angle: float
var right_angle: float
var load_kg: float
var left_force: float
var right_force: float
var armed := false
var broken := ""
var fall_m := 0.0
var _stepped_on := false


func setup(level_: Dictionary, params: Dictionary) -> void:
	super.setup(level_, params)
	var deck: Dictionary = world.deck
	eye = Vector2((float(deck.x0) + float(deck.x1)) * 0.5, float(deck.eye_height))
	left_anchor = Vector2(float(p.anchor_left), float(world.rail_height))
	right_anchor = Vector2(float(p.anchor_right), float(world.rail_height))
	var rise := float(world.rail_height) - float(deck.eye_height)
	left_angle = rad_to_deg(atan2(rise, eye.x - left_anchor.x))
	right_angle = rad_to_deg(atan2(rise, right_anchor.x - eye.x))
	armed = false
	broken = ""
	fall_m = 0.0
	_stepped_on = false
	_set_load(float(p.mass))


func feet() -> Vector2:
	return Vector2(float(world.console_x), 0)


func solids(_ledge: float, wall_h: float, _open: bool) -> Array:
	var wall: Dictionary = world.wall
	var height := float(wall.h) if is_nan(wall_h) else wall_h
	var out := []
	if not armed:
		var edge := float(world.deck.x0)
		out.append({id = "barrier", x0 = edge, x1 = edge + 0.1, top = 1.6, climb = false})
	if height > 0:
		out.append({id = "wall", x0 = wall.x, x1 = float(wall.x) + float(wall.thick), top = height, climb = false})
	return out


## With angles measured from horizontal, the horizontal components cancel
## and the vertical components sum to mg. Solve the two equations at the eye.
func _set_load(mass: float) -> void:
	load_kg = mass
	var alpha := deg_to_rad(left_angle)
	var beta := deg_to_rad(right_angle)
	var scale := load_kg * float(world.gravity) / sin(alpha + beta)
	left_force = scale * cos(beta)
	right_force = scale * cos(alpha)


## Called on the same fixed tick as Leo, including a buffered landing/takeoff.
func update_crossing(x: float, grounded: bool) -> void:
	if not armed or not broken.is_empty():
		return
	var on_deck := grounded and x >= float(world.deck.x0) and x < float(world.deck.x1)
	var mass := float(p.mass) + (float(world.leo_mass) if on_deck else 0.0)
	if mass != load_kg:
		_set_load(mass)
	if done:
		return
	if on_deck:
		_stepped_on = true
		var left_ratio := left_force / float(p.left_limit)
		var right_ratio := right_force / float(p.right_limit)
		if maxf(left_ratio, right_ratio) > 1.0:
			# Under a rising load the side with the larger ratio fails first.
			broken = "left" if left_ratio > right_ratio else "right"
			var force := left_force if broken == "left" else right_force
			var limit := float(p.left_limit) if broken == "left" else float(p.right_limit)
			finish(false, broken)
			outcome.details = {"force": "%.1f" % force, "limit": "%.0f" % limit}
	elif _stepped_on and grounded and x >= float(world.deck.x1):
		finish(true, "crossed")


func advance_fall(delta: float) -> void:
	t += delta
	fall_m = 0.5 * float(world.gravity) * t * t


func restore_deck() -> void:
	# Keep the last result available until the player edits the rig or tries again.
	armed = false
	broken = ""
	fall_m = 0.0
	_set_load(float(p.mass))


## Offline sweep of a normal walking route. In play the hero drives every contact.
func run_to_end() -> Dictionary:
	armed = true
	update_crossing(eye.x, true)
	update_crossing(float(world.deck.x1), true)
	return outcome


func draw(view, _running: bool) -> void:
	BridgeView.draw(view, self)


func draw_captions(layer: Node2D, view) -> void:
	BridgeView.draw_captions(layer, view, self)
