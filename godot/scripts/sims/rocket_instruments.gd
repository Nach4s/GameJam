extends RefCounted

const UI := preload("res://scripts/ui_theme.gd")
## Draw at the full interface resolution, independently of the scrolling shaft.

const Art := preload("res://scripts/sims/rocket_view.gd")
const LIGHT := Color("eef2f5")
const MUTED := Color("b2c4d5")
const PANEL := Color("101827ef")
const LEFT := 28
const RIGHT := 976
const WIDTH := 276
const TOP := 232


static func draw(layer: Node2D, sim) -> void:
	if not sim.launched:
		_preflight(layer, sim)
		return
	_panel(layer, LEFT, "ASCENT", Art.CYAN)
	_row(layer, LEFT, 74, "Height", "%.1f m" % sim.altitude)
	_row(layer, LEFT, 110, "Speed", "%.1f m/s" % sim.speed)
	_row(layer, LEFT, 146, "Fuel", "%.1f kg" % sim.fuel)
	_bar(layer, LEFT, 166, sim.fuel / sim.p.fuel, Art.AMBER)
	_row(layer, LEFT, 214, "Air", "%.2f kg/m³" % sim.density())

	var tone := Art.GREEN if sim.cut_ready else Art.AMBER
	var title := "POWER ON" if sim.engine_on else "COASTING"
	var prompt := "Keep burning"
	if sim.done:
		var won: bool = sim.outcome.get("win", false)
		title = "DOCKED" if won else "FLIGHT ENDED"
		tone = Art.GREEN if won else Art.RED
		prompt = "Dock secured" if won else "Retry at console"
	elif not sim.engine_on:
		tone = Art.CYAN
		prompt = "Engine off"
	elif sim.cut_ready:
		prompt = "SPACE   CUT NOW"
	elif sim.coast_apex > sim.world.dock_height + 1:
		tone = Art.RED
		prompt = "Too fast"
	_panel(layer, RIGHT, title, tone)
	_row(layer, RIGHT, 74, "Dock", "%d m" % sim.world.dock_height)
	_row(layer, RIGHT, 110, "Limit", "%d m/s" % sim.world.dock_speed)
	_row(layer, RIGHT, 146, "Peak if cut" if sim.engine_on else "Peak", "%.1f m" % sim.coast_apex)
	_bar(layer, RIGHT, 166, sim.coast_apex / sim.world.dock_height, tone)
	_text(layer, RIGHT + 16, TOP + 214, prompt, tone, 24)
	if not sim.done:
		_guidance(layer, sim)


static func _preflight(layer: Node2D, sim) -> void:
	var lift: bool = sim.thrust() > sim.weight()
	var tint := Art.GREEN if lift else Art.AMBER
	_panel(layer, LEFT, "LIFT CHECK", tint)
	_row(layer, LEFT, 74, "Thrust", "%.0f N" % sim.thrust())
	_row(layer, LEFT, 110, "Weight", "%.0f N" % sim.weight())
	_row(layer, LEFT, 146, "Burn time", "%.1f s" % (sim.fuel / sim.p.flow))
	_bar(layer, LEFT, 166, sim.thrust() / sim.weight(), tint)
	_text(layer, LEFT + 16, TOP + 214, "Ready for liftoff" if lift else "Need more thrust", tint, 23)
	_panel(layer, RIGHT, "FLIGHT PLAN", Art.CYAN)
	var nose := "Pointed" if sim.p.nose < 0.4 else ("Rounded" if sim.p.nose < 0.75 else "Blunt")
	_row(layer, RIGHT, 74, "Nose", nose)
	_row(layer, RIGHT, 110, "Drag Cd", "%.1f" % sim.p.nose)
	_row(layer, RIGHT, 146, "Dock", "%d m" % sim.world.dock_height)
	_row(layer, RIGHT, 202, "Speed limit", "%d m/s" % sim.world.dock_speed)


static func _guidance(layer: Node2D, sim) -> void:
	var message := "Center on dock"
	if sim.gate_index < sim.world.gates.size():
		var gate: Dictionary = sim.world.gates[sim.gate_index]
		message = "Gate %02d   %s" % [sim.gate_index + 1, "LEFT" if gate.x < 0 else "RIGHT"]
	_text(layer, LEFT + 16, 198, message, Art.CYAN, 24)
	# The prompt remains near the pilot's line of sight when the window opens.
	if sim.cut_ready:
		layer.draw_rect(Rect2(514, 606, 252, 50), Art.GREEN)
		_text(layer, 532, 640, "SPACE   CUT NOW", Art.INK, 25)


static func _panel(layer: Node2D, x: int, title: String, color: Color) -> void:
	layer.draw_rect(Rect2(x, TOP, WIDTH, 236), PANEL)
	layer.draw_rect(Rect2(x, TOP, WIDTH, 4), color)
	layer.draw_rect(Rect2(x + 16, TOP + 46, WIDTH - 32, 2), Art.IRON)
	_text(layer, x + 16, TOP + 34, title, color, 22)


static func _row(layer: Node2D, x: int, y: int, label: String, value: String) -> void:
	_text(layer, x + 16, TOP + y, label, MUTED)
	layer.draw_string(UI.font(), Vector2(x + 16, TOP + y), value,
		HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - 32, 16, LIGHT)


static func _text(layer: Node2D, x: int, y: int, label: String, color: Color, size := 16) -> void:
	size = 16 if size < 22 else 24          # the pixel font reads at whole steps
	layer.draw_string(UI.font(), Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func _bar(layer: Node2D, x: int, y: int, ratio: float, color: Color) -> void:
	layer.draw_rect(Rect2(x + 16, TOP + y, WIDTH - 32, 8), Art.IRON)
	layer.draw_rect(Rect2(x + 16, TOP + y, roundi((WIDTH - 32) * clampf(ratio, 0.0, 1.0)), 8), color)
