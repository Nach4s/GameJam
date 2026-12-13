extends RefCounted
## One row per location (a level's "background" in its JSON): everything that changes with the place.
##
##   sky, ground   the colours that fill the window round the 16:9 field (the top of the backdrop's sky, its ground)
##   wet           rain on the ground: water splashes under steps and landings (art/fx step-splash, soft-landing)
##   rain          the 60 fps rain sheets of scripts/ambience.gd
##   beds          the ambience loops (audio/amb/<name>.wav) and their dB, for Sfx.set_scene
##   grade         the atmosphere shader's parameters (shaders/atmosphere.gdshader): how the level's own art is lit
##                 here. pools are the backdrop's lamps: [x, y, radius (art px), strength, colour]
##
## A level picks its location with "background": "freightyard" in its JSON. Every row has its backdrop; any can be
## look can be tried with -- --bg=<name>.

const DEFAULT := "floodplain"

const ROWS := {
	# Level 1, Origin Point: the rusty floodplain at night in the rain; the corporate billboard's cyan, a red barrier lamp
	"floodplain": {
		"sky": "0f1320", "ground": "2b2f3a", "wet": true, "rain": true,
		"beds": [["rain", 0.0], ["hum", -4.0], ["drone", -6.0]],
		"grade": {
			"ambient": "9aa6c8", "ambient_k": 1.05, "desat": 0.25, "contrast": 0.95,
			"key_color": "6fd8e8", "key_dir": [1.0, -0.5], "key_k": 0.18, "rim_k": 0.6,
			"pools": [[480, 128, 230, 0.35, "3aa8c0"], [78, 250, 110, 0.45, "e63946"]],
			"haze": "2a3450", "haze_k": 0.22, "haze_y0": 230, "haze_y1": 330,
			"flicker_k": 0.0,
		},
	},
	# Level 2, Freight Velocity: the freight yard at night under sodium floodlights, a signal's green, warm smog
	"freightyard": {
		"sky": "181318", "ground": "3a322c", "wet": false, "rain": false,
		"beds": [["yardwind", -3.0], ["hum", -8.0]],
		"grade": {
			"ambient": "a8909c", "ambient_k": 0.9, "desat": 0.3, "contrast": 1.0,
			"key_color": "ffb45a", "key_dir": [-1.0, -0.7], "key_k": 0.3, "rim_k": 0.75,
			"pools": [[56, 60, 290, 0.45, "ffa64a"], [575, 55, 290, 0.45, "ffa64a"], [497, 211, 90, 0.3, "4ade80"]],
			"haze": "4a3428", "haze_k": 0.3, "haze_y0": 60, "haze_y1": 0,
			"flicker_k": 0.25, "flicker_hz": 0.45,
		},
	},
	# Level 3, Breaking Point: the scrapyard of cranes at a cold, dusty dawn; a welder's blue-white flashes
	"junkyard": {
		"sky": "2e2e3a", "ground": "4a3e34", "wet": false, "rain": false,
		"beds": [["yardwind", 0.0], ["drone", -12.0]],
		"grade": {
			"ambient": "b4aaa0", "ambient_k": 0.92, "desat": 0.4, "contrast": 0.95,
			"key_color": "f4c890", "key_dir": [1.0, -0.25], "key_k": 0.35, "rim_k": 0.7,
			"pools": [[252, 262, 110, 0.4, "9ad8ff"], [436, 128, 130, 0.25, "3aa8c0"], [556, 178, 260, 0.2, "e8b080"]],
			"haze": "6a5a4c", "haze_k": 0.3, "haze_y0": 200, "haze_y1": 330,
			"flicker_k": 0.5, "flicker_hz": 1.3,
		},
	},
	# Level 4, Resistance Coefficient: the sorting plant at night, green-white tubes, the conduits' cyan
	"sortingplant": {
		"sky": "161c1a", "ground": "3a403c", "wet": false, "rain": false, "beds": [["belts", 0.0], ["hum", -10.0]],
		"grade": {"ambient": "98b8a4", "ambient_k": 0.95, "desat": 0.4, "contrast": 1.0, "key_color": "c8f0d0", "key_dir": [0.0, -1.0],
			"key_k": 0.25, "rim_k": 0.5, "pools": [[77, 74, 190, 0.3, "c8f0d0"], [282, 74, 190, 0.3, "c8f0d0"], [448, 74, 190, 0.3, "c8f0d0"], [395, 160, 110, 0.2, "3aa8c0"]], "haze": "3a4a40", "haze_k": 0.35, "haze_y0": 120, "haze_y1": 300, "flicker_k": 0.3, "flicker_hz": 2.0},
	},
	# Level 5, Escape Budget: the launch shaft, red beacons, the exhaust's glow up through the deck
	"launchshaft": {
		"sky": "1c1618", "ground": "3a2c28", "wet": false, "rain": false, "beds": [["shaft", 0.0], ["hum", -12.0]],
		"grade": {"ambient": "8c7c88", "ambient_k": 0.85, "desat": 0.35, "contrast": 1.05, "key_color": "ff7a3a", "key_dir": [0.0, 1.0],
			"key_k": 0.4, "rim_k": 0.8, "pools": [[320, 345, 330, 0.5, "ff7a2a"], [73, 82, 100, 0.35, "e63946"], [571, 82, 100, 0.35, "e63946"], [320, 131, 100, 0.2, "ff4a4a"]], "haze": "3a2020", "haze_k": 0.25, "haze_y0": 0, "haze_y1": 200, "flicker_k": 0.35, "flicker_hz": 0.9},
	},
	# Level 6, Weight of the Climb: the climber station on the tether, the sun hard at the left, violet g-fields
	"tether": {
		"sky": "05081a", "ground": "3a4050", "wet": false, "rain": false, "beds": [["station", -2.0]],
		"grade": {"ambient": "b8c8ec", "ambient_k": 1.0, "desat": 0.3, "contrast": 1.05, "key_color": "ffffff", "key_dir": [1.0, -0.3],
			"key_k": 0.35, "rim_k": 0.9, "pools": [[54, 50, 330, 0.4, "fff0d8"], [167, 40, 150, 0.35, "9a6af0"], [512, 40, 150, 0.35, "9a6af0"], [401, 150, 70, 0.2, "3aa8c0"]], "haze": "0c1428", "haze_k": 0.15, "haze_y0": 0, "haze_y1": 360, "flicker_k": 0.0},
	},
	# Level 7, Closed Orbit: the observation deck of The Apogee, gold inside, the planet's blue outside
	"station": {
		"sky": "2a2632", "ground": "2a2630", "wet": false, "rain": false, "beds": [["station", 0.0], ["hum", -10.0]],
		"grade": {"ambient": "d4c4a8", "ambient_k": 1.0, "desat": 0.2, "contrast": 1.0, "key_color": "f4d35e", "key_dir": [-1.0, -0.6],
			"key_k": 0.3, "rim_k": 0.6, "pools": [[320, 10, 200, 0.4, "f4d35e"], [100, 24, 160, 0.3, "f0c070"], [540, 24, 160, 0.3, "f0c070"], [60, 300, 260, 0.3, "4a8ad8"]], "haze": "1a2030", "haze_k": 0.1, "haze_y0": 0, "haze_y1": 360, "flicker_k": 0.0},
	},
}

const Shader_ := preload("res://shaders/atmosphere.gdshader")


static func row(name: String) -> Dictionary:
	return ROWS.get(name, ROWS[DEFAULT])


## a new material for the location's atmosphere; strength 1 for the level, 0.5 for Leo
static func material(strength := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader_
	m.set_shader_parameter("strength", strength)
	return m


## sets a material's parameters to a location's grade
static func apply(m: ShaderMaterial, name: String) -> void:
	var g: Dictionary = row(name)["grade"]
	for k in ["ambient", "key_color", "haze"]:
		m.set_shader_parameter(k, Color(g[k]))
	for k in ["ambient_k", "desat", "contrast", "key_k", "rim_k", "haze_k", "haze_y0", "haze_y1", "flicker_k", "flicker_hz"]:
		if g.has(k):
			m.set_shader_parameter(k, float(g[k]))
	m.set_shader_parameter("key_dir", Vector2(g["key_dir"][0], g["key_dir"][1]))
	var p := PackedVector4Array()
	var pc := PackedVector4Array()
	for q in g["pools"]:
		p.append(Vector4(q[0], q[1], q[2], q[3]))
		var c := Color(q[4])
		pc.append(Vector4(c.r, c.g, c.b, 1.0))
	while p.size() < 4:
		p.append(Vector4.ZERO)
		pc.append(Vector4.ZERO)
	m.set_shader_parameter("pools", p)
	m.set_shader_parameter("pool_colors", pc)
	m.set_shader_parameter("pool_count", (g["pools"] as Array).size())
	var pal: Array = g.get("palette", [])
	m.set_shader_parameter("palette_n", pal.size())
	if pal.size() > 0:
		var pv := PackedVector3Array()
		for h in pal:
			var c := Color(h)
			pv.append(Vector3(c.r, c.g, c.b))
		while pv.size() < 8:
			pv.append(Vector3.ZERO)
		m.set_shader_parameter("palette", pv)
		m.set_shader_parameter("palette_mix", float(g.get("palette_mix", 0.3)))
