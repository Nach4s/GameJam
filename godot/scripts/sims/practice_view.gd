extends RefCounted

const GOLD := Color("ffca6a")
const ICE := Color("8ceeff")
const GREEN := Color("85efaf")
const RED := Color("ff936e")
const INK := Color("0b1322ea")


static func draw(v, p) -> void:
	var start: Vector2 = v.m2p(Vector2(p.x, 0))
	var gate: Vector2 = v.m2p(Vector2(p.gate(), 0))
	var clear: bool = p.phase == p.Phase.OPEN
	var route: Dictionary = p.world.route
	for gap in route.gaps:
		for end in gap:
			var lip: Vector2 = v.m2p(Vector2(end, 0))
			v.draw_rect(Rect2(lip.x - 3, lip.y - 4, 6, 4), GOLD)
	for ladder in route.ladders:
		var foot: Vector2 = v.m2p(Vector2(ladder.x, 0))
		v.draw_line(foot + Vector2(-9, -4), foot + Vector2(9, -4), ICE, 3)
	if p.kind == "gravity_climb":
		var edge: Vector2 = v.m2p(Vector2(p.x - 1.4, 0))
		v.draw_rect(Rect2(edge.x, edge.y - 126, v.mlen(5.3), 126), Color("55c6ff38"))
		for i in 6:
			var y := edge.y - fposmod(v.kit_t() * 22 + i * 21, 126)
			v.draw_line(Vector2(edge.x, y), Vector2(edge.x + 6, y), ICE, 2)
		if not clear:
			v.tile_y("gantry-leg", gate.x + 13, gate.y - v.mlen(p.cfg.height), gate.y)
			v.tile_x("catwalk", gate.x, gate.x + v.mlen(0.9), gate.y - v.mlen(p.cfg.height))
		return
	v.tile_x("pressure-plate-on" if clear else "pressure-plate", start.x - 40, start.x + 40, start.y)
	if not clear:
		v.draw_rect(Rect2(start.x - 40, start.y - 3, 80, 3), GOLD)
		v.tile_y("shutter-gate", gate.x + 8, gate.y - v.mlen(p.cfg.get("height", 2.5)), gate.y)
	v.draw_rect(Rect2(gate.x - 1, gate.y - 84, 18, 4), GREEN if clear else RED)
	match p.kind:
		"bridge":
			var mid := start + Vector2(114, -94)
			var eye := mid + Vector2(0, v.mlen(p.sag))
			var color := RED if p.tension() > p.cfg.limit else GREEN
			for side in [-1, 1]:
				var anchor := mid + Vector2(side * v.mlen(p.cfg.span * 0.5), -v.mlen(p.rise))
				v.tile_y("guide-rail", anchor.x, start.y - 154, start.y)
				v.draw_line(anchor, eye, color, 3)
				v.prop("load-ring", anchor)
			v.prop("crate", eye + Vector2(0, 16))
		"resistance":
			var angle := deg_to_rad(float(p.cfg.angle))
			var top := Vector2(p.x + 1.8, 0.45 + p.cfg.length * sin(angle))
			var base := Vector2(top.x + p.cfg.length * cos(angle), 0.45)
			v.tile_line("ramp-deck", v.m2p(top), v.m2p(base))
			v.tile_x("brake-pad", v.m2p(base).x, start.x + 240, v.m2p(base).y)
			v.tile_x("pressure-plate-on" if clear else "pressure-plate", v.m2p(base).x + v.mlen(2.25),
				v.m2p(base).x + v.mlen(3), v.m2p(base).y)
			if p.first_stop != 0:
				var mark: Vector2 = v.m2p(Vector2(p.first_stop, 0.45))
				v.draw_line(mark, mark - Vector2(0, 26), GOLD, 2)
			var pos: Vector2 = p.sample.pos if p.sample else top
			v.prop_turned("crate", v.m2p(pos), angle if pos.x < base.x else 0.0)
		"rocket":
			var pad := start + Vector2(108, -18)
			var height: float = p.sample.altitude if p.sample else 0.0
			v.tile_y("guide-rail", pad.x, pad.y - 110, pad.y)
			v.tile_x("hazard-deck", pad.x - 28, pad.x + 28, pad.y + 18)
			if p.sample and p.sample.engine_on:
				v.draw_circle(pad + Vector2(0, 21 - v.mlen(height)), 7, GOLD)
			v.prop("shuttle-round", pad - Vector2(0, v.mlen(height)))


static func captions(layer, v, sim, p) -> void:
	# each move is named once, at its first place on the route: after that the player knows it
	var gaps: Array = p.world.route.get("gaps", [])
	if not gaps.is_empty():
		sim._caption(layer, v, Vector2(gaps[0][0] - 2.0, 1.7), "ПРОБЕЛ  >  ПРЫЖОК", GOLD, 12)
	var ladders: Array = p.world.route.get("ladders", [])
	if not ladders.is_empty():
		sim._caption(layer, v, Vector2(ladders[0].x - 1.55, 3.0), "W  ВВЕРХ", ICE, 12)
	for b in p.world.route.get("blocks", []):
		if b.get("climb", false):
			sim._caption(layer, v, Vector2(b.x0 - 0.55, b.top + 0.65), "W  ЗАЛЕЗТЬ", ICE, 12)
			break
	var ready: bool = p.phase == p.Phase.WAIT
	var compare: bool = p.phase == p.Phase.COMPARE
	var clear: bool = p.phase == p.Phase.OPEN
	var title := ""
	var value := ""
	var action := "Наблюдай за движением"
	match p.kind:
		"bridge":
			title = "ОПЫТ  НАТЯЖЕНИЕ   T = mg / (2 sin α)"
			value = "Груз %.0f кг   |   Предел %.0f Н" % [p.cfg.mass, p.cfg.limit]
			if compare or clear or p.phase == p.Phase.SECOND:
				value = "Натяжение %.0f Н   |   Предел %.0f Н" % [p.tension(), p.cfg.limit]
			if ready:
				action = "Встань на жёлтую плиту под тросом"
			elif compare:
				action = "Перегрузка! E — подними анкеры"
			elif clear:
				action = "Круче тросы — меньше натяжение"
		"resistance":
			title = "ОПЫТ  ТОРМОЖЕНИЕ   F = μmg"
			var mu: float = p.sample.p.mu_brake if p.sample else p.cfg.rough
			value = "μ = %.2f   |   Трение %.0f Н" % [mu, mu * sim.p.mass * p.world.gravity]
			if ready:
				action = "На плите нажми E — толкни ящик"
			elif compare:
				action = "Не доехал. E — снизь μ и повтори"
			elif clear:
				action = "Меньше трение — длиннее путь"
		"rocket":
			title = "ОПЫТ  ТЯГА   F = расход × скорость струи"
			var rate: float = p.sample.p.flow if p.sample else p.cfg.flow[0]
			value = "Тяга %.0f Н   |   Вес %.0f Н" % [rate * sim.p.exhaust, (p.cfg.mass + p.cfg.fuel) * p.world.gravity]
			if ready:
				action = "На плите нажми E — испытай двигатель"
			elif compare:
				action = "Тяга ниже веса. E — увеличь расход"
			elif clear:
				action = "Тяга выше веса — есть подъём"
		"gravity_climb":
			title = "ОПЫТ  ВЫСОТА   h = v² / (2g)"
			value = "g = %.1f   |   Прыжок 1 м → %.2f м" % [p.cfg.gravity, p.Hero.GRAVITY * p.Hero.JUMP_H / p.cfg.gravity]
			action = "В поле держи пробел и иди вправо"
			if clear:
				action = "Меньше g — выше прыжок"
	var at := Vector2(p.x - 2.4, 6.35)
	var box: Vector2 = v.m2p(at) * 2.0
	layer.draw_rect(Rect2(box - Vector2(16, 32), Vector2(704, 121)), INK)
	layer.draw_rect(Rect2(box - Vector2(16, 32), Vector2(5, 121)), GREEN if clear else GOLD)
	sim._caption(layer, v, at, title, ICE, 16)
	sim._caption(layer, v, at - Vector2(0, 0.55), value, RED if compare else Color.WHITE, 16)
	sim._caption(layer, v, at - Vector2(0, 1.1), action, GREEN if clear else GOLD, 16)
	if clear:
		sim._caption(layer, v, Vector2(p.x + 3, 2.2), "К ПУЛЬТУ  >", GREEN, 12)
