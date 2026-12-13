extends RefCounted
## Levels are JSON files in res://levels, played in file-name order (01_…, 02_…).
## The format is in levels/README.md. validate() lists every problem of a level; the game prints them at
## start and tools/test_levels.gd fails on them.

const LEVEL_DIR := "res://levels"
const DEMO_DIR := "res://levels/demo"   # the old desk levels: out of the game, kept for the playtest and the checks
static var include_demo := false        # a test sets this before main loads to get them back, first in order

## sim name in the JSON -> its script. Register every new kind of obstacle here.
const SIMS := {
	"orbit": preload("res://scripts/sims/orbit.gd"),
	"origin": preload("res://scripts/sims/origin.gd"),
	"projectile": preload("res://scripts/sims/projectile.gd"),
	"ramp": preload("res://scripts/sims/ramp.gd"),
	"spring": preload("res://scripts/sims/spring.gd"),
	"coins": preload("res://scripts/sims/coins.gd"),
	"pendulum": preload("res://scripts/sims/pendulum.gd"),
	"bridge": preload("res://scripts/sims/bridge.gd"),
	"resistance": preload("res://scripts/sims/resistance.gd"),
	"freight": preload("res://scripts/sims/freight.gd"),
	"rocket": preload("res://scripts/sims/rocket.gd"),
	"gravity_climb": preload("res://scripts/sims/gravity_climb.gd"),
}

const PARAM_COUNT := 5


static func load_all() -> Array:
	var out: Array = []
	if include_demo:
		out.append_array(_load_dir(DEMO_DIR))
	out.append_array(_load_dir(LEVEL_DIR))
	return out


static func _load_dir(path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(path)
	if dir == null:
		push_error("levels: cannot open %s" % path)
		return out
	var names: Array = []
	for f in dir.get_files():
		# an exported build may list "x.json.remap" or similar: take the base name
		var fname := String(f).trim_suffix(".remap").trim_suffix(".import")
		if fname.ends_with(".json") and not names.has(fname):
			names.append(fname)
	names.sort()
	for f in names:
		var lv: Variant = load_file(path + "/" + f)
		if lv is Dictionary:
			lv["_file"] = f
			out.append(lv)
	return out


static func load_file(path: String) -> Variant:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("levels: %s is empty or missing" % path)
		return null
	var json := JSON.new()
	if json.parse(text) != OK:
		push_error("levels: %s line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	if not json.data is Dictionary:
		push_error("levels: %s is not a JSON object" % path)
		return null
	return json.data


static func make_sim(lv: Dictionary) -> RefCounted:
	var s: Variant = SIMS.get(lv.get("sim", ""), null)
	return s.new() if s != null else null


## The values a level starts with: { id: start }.
static func start_params(lv: Dictionary) -> Dictionary:
	var out := {}
	for pr in lv.get("params", []):
		out[pr["id"]] = float(pr["start"])
	return out


## Snaps a value to its parameter's range and step.
static func snap(pr: Dictionary, v: float) -> float:
	var lo := float(pr["min"])
	var st := float(pr["step"])
	v = clampf(v, lo, float(pr["max"]))
	return lo + round((v - lo) / st) * st


static func validate(lv: Dictionary) -> Array:
	var e: Array = []
	var where := String(lv.get("_file", lv.get("id", "?")))
	for key in ["id", "section", "title", "goal", "sim", "world", "params", "solutions", "note"]:
		if not lv.has(key):
			e.append("%s: no \"%s\"" % [where, key])
	if not SIMS.has(lv.get("sim", "")):
		e.append("%s: unknown sim \"%s\" (known: %s)" % [where, lv.get("sim", ""), ", ".join(SIMS.keys())])
	var params: Array = lv.get("params", [])
	if params.is_empty() or params.size() > PARAM_COUNT:
		e.append("%s: expected 1 to %d parameters" % [where, PARAM_COUNT])
	var ids := {}
	for pr in params:
		for key in ["id", "name", "min", "max", "step", "start"]:
			if not pr.has(key):
				e.append("%s: a param has no \"%s\"" % [where, key])
		if not pr.has("id") or not pr.has("min") or not pr.has("max") or not pr.has("step") or not pr.has("start"):
			continue
		var id := String(pr["id"])
		if ids.has(id):
			e.append("%s: param id \"%s\" twice" % [where, id])
		ids[id] = pr
		if float(pr["min"]) >= float(pr["max"]):
			e.append("%s: %s min >= max" % [where, id])
		if float(pr["step"]) <= 0.0:
			e.append("%s: %s step <= 0" % [where, id])
		elif absf(snap(pr, float(pr["start"])) - float(pr["start"])) > 1e-6:
			e.append("%s: %s start %s is off its range or step" % [where, id, pr["start"]])
	var cut := String(lv.get("cutscene_before", ""))
	if cut != "" and not FileAccess.file_exists("res://cutscenes/%s.json" % cut):
		e.append("%s: cutscene_before \"%s\": no res://cutscenes/%s.json" % [where, cut, cut])
	var sols: Array = lv.get("solutions", [])
	if sols.is_empty():
		e.append("%s: no solutions: every level needs at least one known answer" % where)
	for i in sols.size():
		var sol: Dictionary = sols[i]
		for id in ids:
			var pr: Dictionary = ids[id]
			if not sol.has(id):
				e.append("%s: solution %d has no \"%s\"" % [where, i + 1, id])
				continue
			var v := float(sol[id])
			if absf(snap(pr, v) - v) > 1e-6:
				e.append("%s: solution %d: %s = %s is off its range or step" % [where, i + 1, id, sol[id]])
			if pr.get("locked", false) and absf(v - float(pr["start"])) > 1e-6:
				e.append("%s: solution %d changes locked %s" % [where, i + 1, id])
	return e
