extends RefCounted

const INK := Color("111a29")
const STEEL := Color("566781")
const SKY := Color("84edff")
const GOLD := Color("ffca69")
const GREEN := Color("92ffb5")


static func draw(view, sim) -> void:
	var w: Dictionary = sim.world
	var floor_y: float = view.m2p(Vector2.ZERO).y
	var crest: Vector2 = view.m2p(Vector2(w.cliff, w.summit))
	var lip: Vector2 = view.m2p(Vector2(w.lip, w.summit))
	var bank: Vector2 = view.m2p(Vector2(w.bank, w.landing))
	view.tile_x("yard-walkway", 0, crest.x, floor_y)
	_pier(view, crest, lip.x)
	_pier(view, bank, 640)
	view.prop("yard-console-armed" if sim.built else "yard-console", view.m2p(sim.feet()), view.kit_t())
	if not sim.built:
		for i in range(0, 14):
			for j in range(0, 8):
				var point: Vector2 = view.m2p(Vector2(i, j))
				view.draw_rect(Rect2(point - Vector2.ONE, Vector2(3, 3)), Color("bdeaff77"))
		view.draw_rect(Rect2(crest - Vector2(6, 6), Vector2(12, 12)), GREEN, false, 2)
		for at in [lip - Vector2(16, 0), bank]:
			view.draw_rect(Rect2(at - Vector2(2, 3), Vector2(20, 6)), GREEN)
	var a: Vector2 = view.m2p(sim.ladder)
	var b: Vector2 = view.m2p(sim.tip)
	var c: Vector2 = view.m2p(sim.bridge)
	var d: Vector2 = view.m2p(sim.end)
	var normal := (b - a).normalized().orthogonal() * 7
	for i in 17:
		var rung := a.lerp(b, i / 16.0)
		view.draw_line(rung - normal, rung + normal, INK, 5)
		view.draw_line(rung - normal, rung + normal, STEEL if sim.built else SKY, 2)
	for offset in [normal, -normal]:
		view.draw_line(a + offset, b + offset, INK, 5)
		view.draw_line(a + offset, b + offset, SKY, 2)
	view.draw_line(c + Vector2(0, 5), d + Vector2(0, 5), INK, 12)
	for i in 16:
		var slat := c.lerp(d, i / 16.0)
		view.draw_rect(Rect2(slat, Vector2(11, 7)), STEEL)
		view.draw_rect(Rect2(slat, Vector2(11, 2)), GOLD)
	for at in [a, b, c, d]:
		view.draw_circle(at, 5, INK)
		view.draw_circle(at, 3, SKY if at == a or at == b else GOLD)
	if not sim.built:
		for pair in [[a,b], [c,d]]:
			var corner := Vector2(pair[1].x, pair[0].y)
			view.draw_dashed_line(pair[0], corner, Color("ffffff88"), 1, 4)
			view.draw_dashed_line(corner, pair[1], Color("ffffff88"), 1, 4)


static func _pier(view, start: Vector2, right: float) -> void:
	view.draw_rect(Rect2(start, Vector2(right - start.x, 360 - start.y)), INK)
	for x in range(int(start.x), int(right) - 18, 24):
		view.draw_rect(Rect2(x + 2, start.y, 21, 360 - start.y), Color("243247"))
		view.draw_rect(Rect2(x + 2, start.y, 2, 360 - start.y), Color("3b4b60"))
		for y in range(int(start.y) + 44, 360, 48):
			view.draw_rect(Rect2(x, y, 24, 4), INK)
	view.tile_x("yard-walkway", start.x, right, start.y)


static func captions(layer, view, sim) -> void:
	sim._caption(layer, view, sim.feet() + Vector2(-0.75, 1.55), "E  CONSOLE", SKY)
	sim._caption(layer, view, Vector2(14.15, 5.95), "EXIT >", GREEN)
	if sim.built:
		sim._caption(layer, view, Vector2(-0.4, 0.85), "W  CLIMB", SKY)
		return
	sim._caption(layer, view, Vector2(-3.45, 5.35), "LADDER  (+4, +5)", SKY)
	sim._caption(layer, view, Vector2(-3.45, 4.84), _sum(sim.ladder, sim.tip), SKY)
	var aligned: bool = sim.ladder_error().is_empty()
	sim._caption(layer, view, Vector2(-3.45, 4.33), "Aligned" if aligned else "Target (4, 5)", GREEN if aligned else Color.WHITE)
	sim._caption(layer, view, Vector2(7.1, 2.24), "BRIDGE  (+6, -1)", GOLD)
	sim._caption(layer, view, Vector2(7.1, 1.73), _sum(sim.bridge, sim.end), GOLD)
	aligned = sim.bridge_error().is_empty()
	sim._caption(layer, view, Vector2(7.1, 1.22), "Aligned" if aligned else "Target (12 to 12.5, 4)", GREEN if aligned else Color.WHITE)


static func _sum(a: Vector2, b: Vector2) -> String:
	return "(%s, %s) -> (%s, %s)" % [a.x, a.y, b.x, b.y]
