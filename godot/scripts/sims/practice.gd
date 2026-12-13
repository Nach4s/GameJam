extends RefCounted
## A field experiment belongs to the route, not to a slider preview.
## Keep it alive across retries at the main console. R starts it over.
const Resistance := preload("res://scripts/sims/resistance.gd")
const Rocket := preload("res://scripts/sims/rocket.gd")
const Base := preload("res://scripts/sims/sim_base.gd")
const Hero := preload("res://scripts/hero.gd")
const Art := preload("res://scripts/sims/practice_view.gd")
enum Phase { WAIT, FIRST, COMPARE, SECOND, OPEN }

var kind: String
var world: Dictionary
var cfg: Dictionary
var x: float
var phase := Phase.WAIT
var elapsed := 0.0
var sample
const ROCKET_RATE := 3.0
var sag := 0.0
var rise := 0.0
var first_stop := 0.0
var peak := 0.0
var _acc := 0.0
var _params: Dictionary


func _init(level: Dictionary, params: Dictionary) -> void:
	kind = level.sim
	world = level.world
	cfg = world.practice
	x = cfg.x
	_params = params.duplicate()


func gate() -> float:
	return x + (2.4 if kind == "gravity_climb" else 1.3)


func solids() -> Array:
	if phase == Phase.OPEN:
		return []
	return [{id = "practice", x0 = gate(), x1 = gate() + 0.9,
		top = cfg.get("height", 2.5), climb = false}]


func in_field(at: float) -> bool:
	return kind == "gravity_climb" and at >= x - 1.4 and at <= gate() + 1.5


func tension() -> float:
	# Both halves of the short cable carry the same tension.
	var angle := atan2(sag + rise, cfg.span * 0.5)
	return cfg.mass * world.gravity / (2.0 * sin(angle)) if angle > 0 else 0.0


func interact(hero) -> bool:
	if phase == Phase.OPEN or kind == "gravity_climb" or absf(hero.x_m - x) > 1.35:
		return false
	if hero.mode != "ground" or phase in [Phase.FIRST, Phase.SECOND]:
		return true
	if kind == "bridge" and phase == Phase.WAIT:
		return true
	var second := phase == Phase.COMPARE
	_begin(second)
	hero.target_m = hero.x_m
	hero.throw()
	return true


func _begin(second: bool) -> void:
	phase = Phase.SECOND if second else Phase.FIRST
	elapsed = 0.0
	_acc = 0.0
	if kind == "resistance":
		# Keep the push and ramp identical, changing only the stopping surface.
		var w := world.duplicate(true)
		w.slope = {"x": x + 1.8, "length": cfg.length, "angle": cfg.angle, "push_distance": 0.5}
		w.track_height = 0.45
		w.floor_length = 0.0
		w.track_end = x + 7.5
		w.plate = {"from": 2.25, "to": 3.0}
		var p := _params.duplicate()
		p.mu_slope = 0.2
		p.mu_brake = cfg.smooth if second else cfg.rough
		sample = Resistance.new()
		sample.setup({"world": w}, p)
	elif kind == "rocket":
		var w := world.duplicate(true)
		w.gates = []
		w.dock_height = cfg.height
		var p := _params.duplicate()
		p.dry_mass = cfg.mass
		p.fuel = cfg.fuel
		p.flow = cfg.flow[1 if second else 0]
		sample = Rocket.new()
		sample.setup({"world": w}, p)
		sample.launch()


func tick(hero, delta: float) -> void:
	if phase == Phase.OPEN:
		return
	if kind == "gravity_climb":
		if in_field(hero.x_m):
			peak = maxf(peak, hero.y_m)
			if hero.on == "practice" or hero.x_m >= gate() and hero.y_m >= cfg.height:
				phase = Phase.OPEN
		return
	if kind == "bridge" and phase == Phase.WAIT and hero.mode == "ground" and absf(hero.x_m - x) <= 1.25:
		_begin(false)
	if phase not in [Phase.FIRST, Phase.SECOND]:
		return
	elapsed += delta
	var second := phase == Phase.SECOND
	if kind == "bridge":
		var u := smoothstep(0.0, 0.85, elapsed)
		if second:
			rise = cfg.lift * u
		else:
			sag = cfg.sag * u
		if u >= 1:
			phase = Phase.OPEN if tension() <= cfg.limit else Phase.COMPARE
		return
	_acc += delta * (ROCKET_RATE if kind == "rocket" else 1.0)   # the little test rocket plays fast: a quick hop
	while _acc >= Base.DT and not sample.done:
		sample.step()
		_acc -= Base.DT
	if sample.done and elapsed >= 0.65:
		if kind == "resistance" and not second:
			first_stop = sample.pos.x
		phase = Phase.OPEN if sample.outcome.win else Phase.COMPARE


func draw(view) -> void:
	Art.draw(view, self)


func captions(layer, view, sim) -> void:
	Art.captions(layer, view, sim, self)
