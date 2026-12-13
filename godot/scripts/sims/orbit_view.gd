extends RefCounted
## Orbital plot in art pixels. Text uses the same full-resolution HUD as the shaft.
const HUD := preload("res://scripts/sims/rocket_instruments.gd")
const C := Vector2(320, 171)
const PX := 6.5
const BLUE := Color("7ee7ff")
const GREEN := Color("83ffb3")
const AMBER := Color("ffcd73")
const RED := Color("ff745e")
const INK := Color("090e1af5")


static func point(r: Vector2) -> Vector2:
	return (C + Vector2(r.x, -r.y) * PX).round()


static func draw(v, s) -> void:
	if s.inside:
		v.prop("shuttle", Vector2(380, 198), v.kit_t())
		v.prop("yard-console-armed", Vector2(369, 282), v.kit_t())
		return
	if not s.launched:
		v.prop("yard-console", v.m2p(s.feet()), v.kit_t())
	v.draw_circle(C, 134, INK)
	v.draw_arc(C, 134, 0, TAU, 144, Color("547387"), 2)
	for i in 60:
		var d := Vector2.from_angle(i * TAU / 60)
		v.draw_line(C + d * 132, C + d * (125 if i % 5 == 0 else 130), Color("52657b"))
	for i in 56:
		var star := C + Vector2.from_angle(i * 2.4) * (42 + (i * 43) % 80)
		v.draw_rect(Rect2(star.round(), Vector2.ONE), Color("52657b"))
	v.draw_arc(C, s.world.station_r * PX, 0, TAU, 128, Color("366456"), 1)
	var radius: float = s.world.planet * PX
	v.draw_circle(C, radius, Color("214980"))
	v.draw_circle(C + Vector2(4, 4), radius - 5, Color("142948"))
	v.draw_arc(C, radius, PI, TAU * 0.88, 64, BLUE, 2)
	for i in 7:
		var y := -25 + i * 8
		var x := floorf(sqrt(radius * radius - y * y))
		v.draw_rect(Rect2(C.x - x + 2, C.y + y, 8 + i % 3 * 5, 3), Color("387298"))
	var first := maxi(0, floori((s.t - maxf(0, s.last_burn)) * 30))
	for i in range(first, s.path.size(), 2):
		v.draw_rect(Rect2(point(s.path[i]), Vector2(2, 2)), BLUE)
	if s.forecast_hit != "" and first < s.path.size():
		var hit := point(s.path[-1])
		v.draw_line(hit - Vector2(4, 4), hit + Vector2(4, 4), RED, 2)
		v.draw_line(hit - Vector2(4, -4), hit + Vector2(4, -4), RED, 2)
	for body in s.world.debris:
		var q := point(s.debris(body, s.t))
		v.draw_rect(Rect2(q - Vector2(4, 3), Vector2(8, 6)), RED)
		v.draw_rect(Rect2(q - Vector2(2, 5), Vector2(4, 7)), Color("aa454a"))
		v.draw_rect(Rect2(q - Vector2(2, 4), Vector2(3, 2)), AMBER)
	var target := point(s.station(s.t))
	v.draw_arc(target, PX * s.world.capture, 0, TAU, 24, GREEN, 2)
	for dx in [-15, 9]:
		v.draw_rect(Rect2(target + Vector2(dx, -4), Vector2(6, 9)), GREEN)
		v.draw_rect(Rect2(target + Vector2(dx + 1, -3), Vector2(4, 7)), Color("256466"))
	var pos := point(s.ship.r)
	var vel := Vector2(s.ship.v.x, -s.ship.v.y)
	var end := pos + vel * 2.4
	v.draw_line(pos, end, AMBER, 2)
	for a in [-0.55, 0.55]:
		v.draw_line(end, end - vel.normalized().rotated(a) * 6, AMBER, 2)
	if s.t - s.last_burn < 0.25:
		v.draw_circle(pos, 10, AMBER, false, 2)
	v.draw_set_transform(pos, vel.angle(), Vector2(0.75, 0.75))
	v.prop("shuttle", Vector2.ZERO, s.t)
	v.draw_set_transform(Vector2.ZERO)


static func instruments(layer: Node2D, s) -> void:
	if s.inside:
		return
	var r: float = s.ship.r.length()
	var target: Vector2 = s.station(s.t)
	var rel: float = s.ship.v.distance_to(s.target_velocity(target))
	var left := HUD.LEFT
	var right := HUD.RIGHT
	HUD._panel(layer, left, "ОРБИТА", BLUE)
	HUD._row(layer, left, 78, "Радиус", "%.2f" % r)
	HUD._row(layer, left, 113, "V км/с", "%.2f" % s.ship.v.length())
	HUD._row(layer, left, 148, "V круг", "%.2f" % s.circular(r))
	HUD._row(layer, left, 183, "r × v", "%.1f" % s.ship.r.cross(s.ship.v))
	HUD._text(layer, left + 16, 451, "V = √(GM/r)", BLUE)
	HUD._panel(layer, right, "СТАНЦИЯ", GREEN)
	HUD._row(layer, right, 78, "До цели", "%.2f" % s.ship.r.distance_to(target))
	HUD._row(layer, right, 113, "ΔV км/с", "%.2f" % rel)
	HUD._row(layer, right, 148, "Лимит", "%.2f" % s.world.safe_speed)
	HUD._row(layer, right, 183, "Импульсы", "%d/%d" % [s.remaining, s.world.budget])
	HUD._bar(layer, right, 211, float(s.remaining) / s.world.budget, AMBER)
	if not s.launched:
		layer.draw_rect(Rect2(102, 474, 180, 32), INK)
		HUD._text(layer, 132, 498, "E ПУЛЬТ", BLUE)
		var advice := "V ≈ V круг"
		if s.energy() >= 0:
			advice = "Уход с орбиты"
		elif s.forecast_hit != "":
			advice = {"planet":"Падение", "debris":"Обломки!", "lost":"Потеря связи"}[s.forecast_hit]
		layer.draw_rect(Rect2(right, 468, HUD.WIDTH, 48), INK)
		HUD._text(layer, right + 16, 500, advice, AMBER)
		_center(layer, 337, "E  СТАРТ", BLUE)
		_center(layer, 363, "У ПУЛЬТА", HUD.LIGHT)
		return
	if s.done:
		return
	_guidance(layer, s)
	if not s.capturing:
		layer.draw_rect(Rect2(right, 468, HUD.WIDTH, 76), INK)
		HUD._bar(layer, right, 258, 1.0 - s.t / s.world.duration, BLUE)
		HUD._text(layer, right + 16, 528, "Время %.1f кс" % (s.world.duration - s.t), BLUE)


static func _center(layer: Node2D, y: int, text: String, color: Color, size := 16) -> void:
	layer.draw_string(HUD.UI.font(), Vector2(320, y), text, HORIZONTAL_ALIGNMENT_CENTER, 640, size, color)


static func _guidance(layer: Node2D, s) -> void:
	# Keep the actionable key over the planet, inside the innermost orbit.
	var first: bool = s.remaining == s.world.budget
	var step := "1/2 РАЗГОН" if first else "2/2 СТЫКОВКА"
	var action := "ЖДИ"
	var detail := "Жди зелёной кнопки в центре"
	var tone := AMBER
	if s.capturing:
		step = "СТЫКОВКА"
		action = "АВТО"
		detail = "Стыковка идёт автоматически"
		tone = BLUE
	elif s.ready_now:
		action = "ПРОБЕЛ"
		detail = "Нажми пробел сейчас — один раз!"
		tone = GREEN
	elif s.remaining == 0:
		step = "ИМПУЛЬСЫ 0"
		action = "R"
		detail = "Импульсов нет. R — начать заново"
		tone = RED
	elif s.missed_window:
		step = "ОПОЗДАЛ"
		action = "R"
		detail = "Сигнал пропущен. R — начать заново"
		tone = RED
	elif s.t < s.early_until:
		action = "РАНО"
		detail = "Импульс сохранён. Жди зелёного"
	elif first and (s.t > 4.5 or absf(s.p.speed - s.circular(s.p.radius)) > 0.45):
		detail = "Нет сигнала? R — вернуть 10 и 10"
	elif not first:
		detail = "Разгон выполнен. Жди второй сигнал"
	var box := Rect2(534, 294, 212, 96)
	layer.draw_rect(box, INK)
	layer.draw_rect(box, tone, false, 3)
	_center(layer, 323, step, tone)
	if s.ready_now:
		layer.draw_rect(Rect2(546, 332, 188, 48), GREEN)
		_center(layer, 368, action, INK, 24)
		var ship := point(s.ship.r) * 2
		layer.draw_arc(ship, 30, 0, TAU, 32, GREEN, 3)
	else:
		_center(layer, 369, action, tone, 24)
	var width := detail.length() * 16 + 40
	layer.draw_rect(Rect2(640 - width * 0.5, 54, width, 46), INK)
	_center(layer, 85, detail, tone)
