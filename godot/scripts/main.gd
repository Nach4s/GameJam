extends Node2D
## The core loop: a level is one obstacle with five parameters. The player walks the hero to the throw spot (the
## stack of books), sets the parameters, throws, watches the run, and either reaches the goal (a note about the
## hero's past; then the ruler sinks and the player walks him over it and off the page to the next level) or sees
## why not (a hint; the path stays as a ghost for the next try).
##
## Everything a level holds is data (levels/*.json, format in levels/README.md). Keys: arrows or A/D walk,
## Up/W or Space jump, Up/W at a climbable face climbs (Down/S climbs down), E or Enter throws, R = back to the
## start values, N = the notes found so far.

const UI := preload("res://scripts/ui_theme.gd")
const Paper := preload("res://scripts/paper.gd")
const Fx := preload("res://scripts/fx.gd")
const Locations := preload("res://scripts/locations.gd")
var _ground_fill := Color("2b2f3a")  # the location's ground for the window below the field; the desk's edge while a level draws the desk
var _wet := true                     # the location's ground is wet: water under steps and landings
const ParamBar := preload("res://scripts/param_bar.gd")
const TRAY_UP := 620.0               # screen px: the parameter tray's top while it is up
const TRAY_DOWN := 740.0             # and while it is down, off the bottom of the screen
const LevelData := preload("res://scripts/level_data.gd")
const WorldView := preload("res://scripts/world_view.gd")
const SimBase := preload("res://scripts/sims/sim_base.gd")
const Hero := preload("res://scripts/hero.gd")
const Menu := preload("res://scripts/menu.gd")
const Bridge := preload("res://scripts/sims/bridge.gd")
const Freight := preload("res://scripts/sims/freight.gd")
const Orbit := preload("res://scripts/sims/orbit.gd")
const Origin := preload("res://scripts/sims/origin.gd")
const Rocket := preload("res://scripts/sims/rocket.gd")
const Route := preload("res://scripts/route.gd")
const Practice := preload("res://scripts/sims/practice.gd")
## the camera of a wide level (art px of the field; one-screen levels never move it)
const CAM_DEAD := 20.0                   # he walks this far either side of the camera's focus before it follows
const CAM_AHEAD := 56.0                  # the view looks this far ahead of him, the way he faces
const CAM_TURN := 80.0                   # px/s the look-ahead swings over when he turns
const FALL_Y := -2.0                     # m: under the floor this far (in a pit of the route) he is brought back
const Cutscene := preload("res://scripts/cutscene.gd")

const WRIST := Vector2(15, -24)          # px from his feet to the terminal's screen at the press (throw cell 2, facing right)
const DEFAULT_BG := "floodplain"       # a level without "background" in its JSON gets this one (art/bg/<name>)
const SAVE_PATH := "user://progress.json"   # players; a test run passes  -- --save=<path>  to keep it elsewhere
const PLAY_SPEED := 1.0              # sim seconds per real second while a run plays
const HINT_AFTER := 3                # failed tries before the level's hint shows
const STACK_SPEED := 4.0             # m/s: how fast the ledge (and the hero on it) eases to a new height
const OPEN_WALL_H := 2.0             # m: the ruler sinks to this once the level is solved, so he can climb it
const WALL_SINK := 1.5               # m/s
const MOVE_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S, KEY_SPACE]

const DEFAULT_FAIL := {
	"wall": "Попал в стену.",
	"short": "Недолёт.",
	"long": "Перелёт.",
	"timeout": "Ничего не произошло.",
}

# the HUD over the field: light text with a hard pixel shadow, no paper cards (the backdrops stay in view)
const HUD_TEXT := Color("f4ecd8")
const HUD_SOFT := Color("b8b0a0")
const HUD_RED := Color("ff8a78")
const HUD_GREEN := Color("8ae8a0")
const HUD_GOAL := Color("f6d27a")
const BRIEF_HOLD := 6.0              # s the page's briefing stays up before it fades (a step or a key sends it sooner)

enum State { EDIT, RUNNING, RESULT, WON, NOTE, SOLVED, TRAVERSE, FALLING }

var levels: Array = []
var index := 0
var state := State.EDIT
var params := {}                    # id -> value the player has set
var sim = null                      # the sim being shown (preview or run)
var fails := 0
var level_finished := false
var progress := {"reached": 0, "notes": [], "seen": []}   # seen: the cutscenes already played, never shown twice from the title

var view: Node2D
var hero = null                     # the thrower (scripts/hero.gd); shown when the sim has feet()
var shown_h := NAN                  # the ledge height as shown, metres: eases to the param
var shown_wall := NAN               # the wall height as shown, metres: sinks once the level is solved; NAN = the level's
var _held := {}                     # movement keys held down
var _pressed := {}                  # movement keys pressed since the last frame
var _acc := 0.0
var _captions := Node2D.new()
var _console_level := false
var _standalone := false
var _jumped_from_floor := false
var _retry_delay := 0.0
var _ui := {}                       # named controls
var _rows: Array = []               # [{ id, slider, value_label }]
var save_path := SAVE_PATH
var _layer: CanvasLayer             # the interface
var _menu: Control                  # the title screen and the pause menu (scripts/menu.gd)
var _fade: ColorRect                 # the black between levels, with its caption
var _fading := false
var _brief_t := 0.0                  # s left before the briefing fades by itself
var _brief_tween: Tween
var _loc_label: Label
var _loc_tween: Tween
var bg_override := ""                # --bg=<location>: every level shows that location (to look at backdrops)
var _fill_sky: ColorRect            # the window round the 16:9 frame (aspect "expand"): the sky above the walking line,
var _fill_desk: ColorRect           # the desk below it, so a window of another shape shows no black bars
var _cam_focus := 0.0                # art px: the point the camera keeps him near (a wide level)
var _cam_lead := 0.0                 # art px: the look-ahead, swinging with his facing
var _cam_prev := 0.0                 # the camera at the tick before, for the captions between ticks
var _safe := Vector2.ZERO            # m: where he last stood, to come back to after a fall into a pit
var _demo_run := false               # --level= opened a test level from levels/demo: the player's save is left alone
var _cutscene: Node = null           # the comic playing over everything (scripts/cutscene.gd): the game waits
var _story := false                  # cutscenes play: the real game from its title (not tests, not --level=)


func _ready() -> void:
	levels = LevelData.load_all()
	var problems := 0
	for lv in levels:
		for e in LevelData.validate(lv):
			push_warning(e)
			problems += 1
	if problems > 0:
		push_warning("levels: %d problem(s), run tools/test_levels.gd" % problems)
	var requested_level := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			save_path = a.substr(7)
		elif a.begins_with("--bg="):
			bg_override = a.substr(5)          # try a location on every level:  -- --bg=freightyard
		elif a.begins_with("--level="):
			requested_level = a.substr(8)
	if not requested_level.is_empty() and _level_index(requested_level) < 0 and not LevelData.include_demo:
		LevelData.include_demo = true           # a test level from levels/demo, by its id:  -- --level=90_wide_test
		var with_demo := LevelData.load_all()
		LevelData.include_demo = false
		for lv in with_demo:
			if lv.get("id") == requested_level:
				levels = with_demo
				_demo_run = true
	_load_progress()
	# the field: a small art-px viewport shown x2 with nearest filtering, so the art stays on its grid
	var box := SubViewportContainer.new()
	box.position = Vector2.ZERO               # the field is the whole screen; the interface lies over it
	box.size = Vector2(WorldView.ART_SIZE * 2)
	box.stretch = true
	box.stretch_shrink = 2
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(box)
	var vp := SubViewport.new()
	vp.size = WorldView.ART_SIZE
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.snap_2d_transforms_to_pixel = true
	vp.snap_2d_vertices_to_pixel = true
	box.add_child(vp)
	view = WorldView.new()
	vp.add_child(view)
	hero = Hero.new()
	hero.material = Locations.material(0.5)  # Leo takes the place's light at half strength: the vest and the terminal still read
	view.add_child(hero)
	hero.landed.connect(_on_landed)
	# small pixel effects on his own moves (art/fx, drawn for Leo): water under each step, the terminal's signal
	hero.stepped.connect(func() -> void: if _wet: Fx.spawn(view, "step-splash", view.m2p_exact(Vector2(hero.x_m, hero.y_m)) + Vector2(2 * hero.facing, 0)))
	hero.pressed.connect(func() -> void: Fx.spawn(view, "terminal-pulse", view.m2p_exact(Vector2(hero.x_m, hero.y_m)) + WRIST))
	Sfx.attach_hero(hero)
	_build_ui()
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	_fill_sky = ColorRect.new()
	_fill_sky.color = Color("0f1320")         # the top of the field's sky
	_fill_desk = ColorRect.new()
	_fill_desk.color = Color("57361e")        # the desk's edge
	for c in [_fill_sky, _fill_desk]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(c)
	get_viewport().size_changed.connect(_fit)
	_fit()
	var game := get_tree().current_scene == self or "--menu" in OS.get_cmdline_user_args()   # not a test script
	if get_tree().current_scene == self:
		_menu.load_settings()                # the volumes and full screen (on unless the player turned it off)
	if levels.is_empty():
		_ui.title.text = UI.tx("No levels in res://levels")
		return
	var start := clampi(int(progress.reached), 0, levels.size() - 1)
	if not requested_level.is_empty():
		var found := _level_index(requested_level)
		if found >= 0:
			start = found
			_standalone = true
		else:
			push_warning("Unknown level ID: " + requested_level)
	_open_level(start)
	_story = game and requested_level.is_empty() and DisplayServer.get_name() != "headless"   # after the first open: the title plays its cutscene
	if game and not _standalone:
		_open_menu("title")                  # the game opens on its title, over the live field


# ---------------------------------------------------------------- levels and runs

func _level_index(id: String) -> int:
	for i in levels.size():
		if levels[i].get("id") == id:
			return i
	return -1


func _open_level(i: int) -> void:
	_snd.clear()
	if is_node_ready() and i != index:     # a level that names a cutscene opens behind it (not on R; at start the title plays it)
		_play_cutscenes([String(levels[i].get("cutscene_before", ""))])
	index = i
	var lv: Dictionary = levels[index]
	fails = 0
	level_finished = false
	_jumped_from_floor = false
	_retry_delay = 0.0
	_pressed.clear()
	_console_level = lv.get("world", {}).has("console_x")
	_ui.status.position.y = 88 if _console_level else 548
	params = LevelData.start_params(lv)
	view.practice = Practice.new(lv, params) if lv.world.has("practice") else null
	view.ghost = PackedVector2Array()
	shown_h = NAN
	shown_wall = NAN
	view.wall_h = NAN
	_ui.section.text = UI.tx(String(lv.get("section", "")))
	_ui.title.text = UI.tx(String(lv.get("title", "")))
	_ui.intro.text = UI.tx(String(lv.get("intro", "")))
	_ui.goal.text = UI.tx("Цель: " + String(lv.get("goal", "")))
	_ui.obj_title.text = UI.tx(String(lv.get("title", "")))
	_ui.obj_goal.text = UI.tx(String(lv.get("goal", "")))
	if view.practice != null:
		_ui.obj_goal.text = UI.tx(String(view.practice.cfg.goal))
	_ui.result.text = ""
	_show_brief()
	_ui.level.text = UI.tx("Уровень %d" % int(lv.number) if lv.has("number") else "Стр. %d/%d" % [index + 1, levels.size()])
	_ui.launch.text = UI.tx("Пуск  E" if _console_level else "Бросок  E")
	_ui.launch_keys.text = UI.tx(" пульт" if _console_level else " бросок (со стопки книг)")
	_fill_rows(lv)
	hero.mu = float(lv.get("shoe_mu", Hero.SHOE_MU))   # the floor's grip for this page: ice 0.1, rubber 1.0
	_set_state(State.EDIT)
	_preview()
	if sim.has_method("at_release"):
		_ui.launch.text = UI.tx("Включить  E")
		_ui.launch_keys.text = UI.tx(" пульт / сброс")
	elif sim is Origin:
		_ui.launch.text = UI.tx("Собрать  E")
		_ui.launch_keys.text = UI.tx(" собрать / изменить")
	elif sim is Bridge:
		_ui.launch.text = UI.tx("Крепить  E")
		_ui.launch_keys.text = UI.tx(" крепить анкеры")
	elif sim is Rocket or sim is Orbit:
		_ui.launch.text = UI.tx("Старт  E")
		_ui.launch_keys.text = UI.tx(" старт у пульта")
	if hero.visible:
		if _console_level:
			_stand_on_floor(float(sim.world.spawn_x))
			return
		# in from the page edge along the desk: up to the stack (the player climbs it), or to the throw spot without one
		var to: float = sim.feet().x
		if sim.feet().y > 0.0:
			to = sim.ledge_end() - SimBase.STACK_W - hero.HALF_W - 0.05
		hero.walk_to(to, view.left_m() - 0.6)
		_place_hero(true)
	_cam_tick(0.0, true)


func _stand_on_floor(x: float) -> void:
	hero.on = ""
	hero.target_m = x
	hero.y_m = 0.0
	hero.arrive()
	_place_hero(true)
	_cam_tick(0.0, true)


## the camera of a wide level, each physics tick after he moves: a dead zone round a focus, a look-ahead the way he
## faces, held on the stage. snap: straight onto him (a level opens). One-screen levels keep it at 0.
func _cam_tick(delta: float, snap := false) -> void:
	_cam_prev = view.cam
	if not view.is_wide():
		if snap or view.cam != 0.0:
			view.set_cam(0.0, true)
		_cam_prev = 0.0
		return
	var hx: float = view.m2p_exact(Vector2(hero.x_m, hero.y_m)).x
	if snap:
		_cam_focus = hx
		_cam_lead = hero.facing * CAM_AHEAD
		_safe = Vector2(hero.x_m, hero.y_m)
	else:
		_cam_focus = clampf(_cam_focus, hx - CAM_DEAD, hx + CAM_DEAD)
		_cam_lead = move_toward(_cam_lead, hero.facing * CAM_AHEAD, CAM_TURN * delta)
	var desired := _cam_focus + _cam_lead - WorldView.SCREEN.size.x * 0.5
	if view.practice != null:
		# Frame the whole apparatus as Leo approaches, even if he turns back.
		desired = lerpf(desired, view.area.end.x - WorldView.SCREEN.size.x, smoothstep(-7.0, -0.6, hero.x_m))
	view.set_cam(desired, snap)
	if snap:
		_cam_prev = view.cam


## the machines' sounds from what the level's sim is doing: loops that follow it, one-shots on its events
var _snd := {}
const LADDER_LEAN := 0.6          # of the ladder's slope from upright
const LADDER_STEP_IN := 0.12      # m toward the rails
func _machine_sounds(delta: float) -> void:
	var live: bool = not _menu.visible and _cutscene == null and sim != null
	var file := String(sim.get_script().resource_path.get_file()) if sim != null else ""
	var running: bool = live and state == State.RUNNING and not sim.done
	Sfx.machine("engine", 1.0 if running and sim.get("engine_on") == true else 0.0)
	Sfx.machine("slide", 1.0 if running and file == "resistance.gd" else 0.0)
	Sfx.machine("roll", 1.0 if live and sim is Freight and view.running and sim.get("airborne") != true else 0.0)
	if not live:
		return
	_snd.creak_t = maxf(0.0, float(_snd.get("creak_t", 0.0)) - delta)
	if file == "bridge.gd":
		var load_kg := float(sim.load_kg)
		if absf(load_kg - float(_snd.get("load", load_kg))) > 1.0 and _snd.creak_t == 0.0:
			Sfx.play("creak")
			_snd.creak_t = 0.7
		_snd.load = load_kg
		if String(sim.broken) != "" and String(_snd.get("broken", "")) == "":
			Sfx.play("snap")
		_snd.broken = String(sim.broken)
	elif file == "orbit.gd":
		if float(sim.last_burn) != float(_snd.get("burn", sim.last_burn)) and float(sim.last_burn) > -INF:
			Sfx.play("thruster")
		_snd.burn = float(sim.last_burn)
	elif file == "gravity_climb.gd":
		if float(sim.impact_speed) > 0.0 and float(_snd.get("impact", 0.0)) == 0.0:
			Sfx.play("clang")
		_snd.impact = float(sim.impact_speed)


## a fall into a pit of the route: back where he last stood, half a metre back from the edge
func _respawn() -> void:
	hero.on = ""
	hero.target_m = _safe.x - signf(hero.x_m - _safe.x) * 0.5
	hero.arrive()
	hero.y_m = _safe.y
	_held.clear()
	_pressed.clear()
	_place_hero(true)
	Sfx.play("fail")
	_status("Сорвался в провал. Прыгай с самого края.", HUD_TEXT)


func _preview() -> void:
	sim = LevelData.make_sim(levels[index])
	sim.setup(levels[index], params)
	_apply_location(bg_override if bg_override != "" else String(levels[index].get("background", DEFAULT_BG)))
	view.show_sim(sim, false)
	_captions.queue_redraw()
	hero.visible = sim.has_method("feet")
	# a zoomed-out level draws him at exactly half size, averaged 2 x 2: an odd scale under nearest filtering drops
	# whole columns of his pixels and breaks him into blocks
	var small: bool = sim is Freight and view.mlen(1.0) < WorldView.PPM
	hero.scale = Vector2.ONE * (0.5 if small else 1.0)
	hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if small else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	view.hide_body = hero.visible and not _console_level
	if hero.visible:
		hero.target_m = sim.feet().x
		if is_nan(shown_h):
			_snap_ledge()
		_place_hero(true)


## the place around the level: backdrop, grade, sound, window fills (the level itself is left as it is)
func _apply_location(loc: String) -> void:
	view.set_background(loc)
	Locations.apply(hero.material, view.location)
	Sfx.set_scene(loc)
	var row: Dictionary = Locations.row(view.location)
	_fill_sky.color = Color(row["sky"])
	_ground_fill = Color(row["ground"])
	_wet = bool(row["wet"])


## B: the next location round all seven, over the level as it stands (to look at the backdrops)
func _cycle_location() -> void:
	var names: Array = Locations.ROWS.keys()
	var i := names.find(view.location)
	bg_override = String(names[(i + 1) % names.size()])
	_apply_location(bg_override)
	if _loc_label == null:
		_loc_label = _label(_layer, 20, UI.PAPER, false)
		_loc_label.position = Vector2(24, 20)
	_loc_label.text = "%d/%d  %s" % [(i + 1) % names.size() + 1, names.size(), bg_override]
	_loc_label.modulate.a = 1.0
	if _loc_tween:
		_loc_tween.kill()
	_loc_tween = create_tween()
	_loc_tween.tween_interval(1.5)
	_loc_tween.tween_property(_loc_label, "modulate:a", 0.0, 0.6)


func _snap_ledge() -> void:
	shown_h = sim.feet().y
	view.ledge_h = shown_h
	_update_solids()


## teleport: a jump in place (a level opens, a throw starts), not a step of the tick: no in-between frames
## a landing from high up: water and mist slap out from his feet (no screen shake: it made him feel a ton)
func _on_landed(impact: float) -> void:
	if state == State.TRAVERSE and sim is Bridge:
		# A buffered jump may immediately take off again on this same tick.
		sim.update_crossing(hero.x_m, true)
		_captions.queue_redraw()
	elif state == State.TRAVERSE and sim.has_method("at_release"):
		var gantry: Dictionary = sim.world.gantry
		if hero.on == "gantry":
			_status("Подойди к рычагу сброса и нажми E.", HUD_TEXT)
		elif _jumped_from_floor and hero.on == "" and absf(hero.x_m - float(gantry.x0)) < 1.2:
			var apex: float = Hero.GRAVITY * Hero.JUMP_H / hero.gravity_mps2
			var message := "Держи прыжок и двигайся вправо, чтобы запрыгнуть на вышку."
			if apex < float(gantry.h):
				message = "Полный прыжок %.1f м. Вышка %.1f м. Уменьши гравитацию подъёма на пульте." % [apex, float(gantry.h)]
			_fail_attempt(message, "jump")
	if impact <= Hero.HARD_LANDING or not _wet:
		return
	Fx.spawn(view, "soft-landing", view.m2p_exact(Vector2(hero.x_m, hero.y_m)))


func _place_hero(teleport := false) -> void:
	hero.position = view.m2p_exact(Vector2(hero.x_m, hero.y_m))
	# on a slanted ladder his climb pose (made for a wall) leans forward about his feet and steps in under the
	# rails, so his hands land on the rungs instead of on the air beside them
	var inc: Dictionary = hero.on_incline()
	hero.rotation = atan2(float(inc.x1) - float(inc.x0), float(inc.top) - float(inc.base)) * LADDER_LEAN if not inc.is_empty() else 0.0
	if not inc.is_empty():
		hero.position = view.m2p_exact(Vector2(hero.x_m + LADDER_STEP_IN, hero.y_m))
	if teleport:
		hero.reset_physics_interpolation()


func _update_solids() -> void:
	var own: Array = sim.solids(shown_h, shown_wall, state == State.SOLVED) if sim.has_method("solids") else []
	hero.solids = own + Route.solids(sim.world) if "world" in sim else own
	hero.pits = Route.pits(sim.world) if "world" in sim else []
	if view.practice != null:
		hero.solids.append_array(view.practice.solids())


## E / Enter / the button: a throw, only from the throw spot (on the stack of books)
func _try_launch() -> void:
	if view.practice != null and view.practice.phase != Practice.Phase.OPEN:
		if not view.practice.interact(hero):
			if view.practice.kind == "gravity_climb":
				_status("В голубом поле держи пробел и двигайся вправо.", HUD_TEXT)
			else:
				_status("Сначала пройди опыт у жёлтой метки.", HUD_TEXT)
		else:
			_ui.result.text = ""
		return
	if sim is Origin:
		if state not in [State.EDIT, State.RESULT, State.TRAVERSE]:
			return
		if not _at_throw_spot():
			_status("Подойди к синему пульту, чтобы изменить координаты.", HUD_TEXT)
			return
		var editing := state == State.TRAVERSE
		_preview()
		_ui.result.text = ""
		if editing:
			_set_state(State.EDIT)
		else:
			sim.place()
			if sim.done:
				_on_run_end(sim.outcome)
			else:
				Sfx.play("launch")
				_set_state(State.TRAVERSE)
				_status("Подойди к синей лестнице и удерживай W для подъёма.", HUD_TEXT)
		_update_solids()
		return
	if sim is Orbit and state == State.SOLVED:
		if sim.inside and not _standalone and not _fading:
			_end_game()
		return
	if sim is Freight or sim is Rocket or sim is Orbit:
		if state == State.SOLVED and not level_finished:
			if sim is Freight:
				_fade_to(_next_level, "Уровень пройден")
			else:
				_next_level()
		elif state in [State.EDIT, State.RESULT] and hero.visible and _retry_delay <= 0:
			if _at_throw_spot():
				_launch()
			else:
				_status("Подойди к синему пульту, чтобы стартовать.", HUD_TEXT)
		return
	if sim is Bridge:
		_use_rig()
		return
	if sim != null and sim.has_method("at_release"):
		_use_gravity_station()
		return
	if state != State.EDIT and state != State.RESULT:
		return
	if hero.visible and not _at_throw_spot():
		var message := "Сначала подойди к пульту, потом запускай толкатель." if _console_level else \
			"Бросать можно только со стопки книг. Подойди к ней и держи «вверх», чтобы залезть."
		_ui.result.text = UI.tx(message)
		_ui.result.add_theme_color_override("font_color", HUD_TEXT)
		return
	_launch()


func _use_rig() -> void:
	if state not in [State.EDIT, State.RESULT, State.TRAVERSE]:
		return
	if not _at_throw_spot():
		_status("Подойди к синему пульту, чтобы двигать анкеры.", HUD_TEXT)
		return
	if state == State.TRAVERSE:
		_set_state(State.EDIT)
		_status("Настрой анкеры и нажми E, чтобы закрепить.", HUD_TEXT)
	else:
		_set_state(State.TRAVERSE)
		_status("Анкеры закреплены. Иди направо по настилу.", HUD_TEXT)
	_preview()
	sim.armed = state == State.TRAVERSE
	_update_solids()


func _use_gravity_station() -> void:
	if state == State.TRAVERSE:
		if hero.mode == "ground" and sim.at_release(hero.x_m, hero.y_m, hero.on):
			sim.begin_drop()
			_acc = 0.0
			_set_state(State.RUNNING)
			view.show_sim(sim, true)
			_status("Груз сброшен.", HUD_TEXT)
		elif _at_throw_spot():
			_set_state(State.EDIT)
			_status("Настрой оба поля и нажми E, чтобы включить.", HUD_TEXT)
		else:
			_status("Нажми рычаг сброса на вышке или вернись к пульту полей.", HUD_TEXT)
	elif state == State.EDIT or state == State.RESULT:
		if not _at_throw_spot():
			_status("Вернись к нижнему пульту, чтобы задать поля гравитации.", HUD_TEXT)
			return
		_preview()
		_set_state(State.TRAVERSE)
		_status("Поля включены. Запрыгни на вышку и нажми рычаг сброса.", HUD_TEXT)


func _at_throw_spot() -> bool:
	if hero.mode == "auto":
		return not _console_level
	if hero.mode != "ground":
		return false
	var f: Vector2 = sim.feet()
	if f.y > 0.0:
		return hero.on == "stack"
	return absf(hero.x_m - f.x) < 0.8


func _launch() -> void:
	if state != State.EDIT and state != State.RESULT:
		return
	sim = LevelData.make_sim(levels[index])
	sim.setup(levels[index], params)
	_acc = 0.0
	_ui.result.text = ""
	_set_state(State.RUNNING)
	if not hero.visible or _console_level:
		Sfx.play("launch")                 # with the hero, his press plays it
	view.show_sim(sim, true)
	if sim is Freight:
		_stand_on_floor(sim.feet().x)
		_pressed.clear()
		_sync_freight()
		return
	if sim is Rocket or sim is Orbit:
		hero.visible = false
		_pressed.clear()
		sim.launch()
		if sim is Rocket and view.practice != null:
			view.show_sim(sim, true)
			view.set_cam(0, true)
			_cam_prev = 0
		_captions.queue_redraw()
		return
	if _console_level:
		view.hide_body = false
	elif hero.visible:
		_snap_ledge()
		hero.target_m = sim.feet().x       # he throws from the throw spot on the stack
		hero.y_m = sim.feet().y
		hero.throw()
		view.hide_body = true
		_place_hero(true)


func _sync_freight() -> void:
	hero.x_m = sim.pos.x
	hero.y_m = sim.pos.y
	hero.vx = sim.vel.x
	hero.vy = sim.vel.y
	_place_hero()
	if sim.aboard:
		if hero.mode == "air":
			hero.mode = "ground"
			hero.landed.emit(absf(sim.p.kick - sim.world.gravity * (sim.landing_time - sim.rail_time)))
		if sim.t < sim.landing_time + 0.14:
			hero._hold("jump", 4)
		else:
			hero.speed_scale = 1.0
			hero.play("idle")
	elif sim.airborne:
		if hero.mode != "air":
			hero.mode = "air"
			hero.jumped.emit()
		hero._hold("jump", 1 if hero.vy > 1.2 else (3 if hero.vy < -1.2 else 2))
	else:
		hero.speed_scale = clampf(hero.vx / Hero.WALK_SPEED, 0.5, 2.5)
		hero.play("walk")
	_captions.queue_redraw()


func _physics_process(delta: float) -> void:
	if sim is Freight and view.running:
		return
	if hero.visible and not _menu.visible and _cutscene == null:
		_hero_tick(delta)              # the hero runs on the fixed tick: his jump windows count ticks
		_cam_tick(delta)


func _process(delta: float) -> void:
	_fill_desk.color = WorldView.DESK_EDGE if view.desk_drawn else _ground_fill
	# the field's captions go with the camera, on the pixel the viewport puts the field (it interpolates between ticks)
	var cam := lerpf(_cam_prev, view.cam, Engine.get_physics_interpolation_fraction()) if view.is_wide() else 0.0
	_captions.position.x = floorf(0.5 - cam) * 2.0
	_machine_sounds(delta)
	if _menu.visible or _cutscene != null:
		return                               # paused: the HUD waits, a running try holds still
	_tray_tick(delta)
	if _retry_delay > 0.0:
		_retry_delay = maxf(0.0, _retry_delay - delta)
		if _retry_delay == 0.0:
			_held.clear()
			_pressed.clear()
			_preview()
			_stand_on_floor(sim.feet().x)
			_set_state(State.RESULT)
	if state != State.RUNNING:
		return
	if hero.visible and not _console_level and not hero.released():
		return                              # the wind-up: the body leaves the hand on the release frame
	view.hide_body = false
	if (sim is Freight or sim is Orbit) and _ui.journal.visible:
		return
	var speed := PLAY_SPEED
	var cue_was_visible: bool = sim is Orbit and sim.ready_now
	if sim is Orbit:
		if _brief_t > 0:
			return
		speed = sim.time_scale()
		_captions.queue_redraw()
	if sim is Rocket:
		if _ui.journal.visible:
			return
		sim.steer = _ctl().x
		speed = sim.time_scale()
		_captions.queue_redraw()
	_acc += delta * speed
	while _acc >= SimBase.DT and not sim.done:
		sim.step()
		_acc -= SimBase.DT
		if sim is Orbit and sim.ready_now and not cue_was_visible:
			Sfx.play("press")
			_acc = 0.0
			break
	if sim is Freight:
		_sync_freight()
	if not sim.done and sim.t >= SimBase.MAX_TIME:
		sim.finish(false, "timeout")
	view.queue_redraw()
	if sim.done:
		_on_run_end(sim.outcome)


func _on_run_end(outcome: Dictionary) -> void:
	_captions.queue_redraw()
	var lv: Dictionary = levels[index]
	if sim.has_method("ghost"):
		view.ghost = sim.ghost()
	# where the paper ended: a burst of light on the goal, a puff where it came down short
	if "pos" in sim:
		Fx.spawn(view, "collect-burst" if outcome.get("win", false) else "poof", view.m2p(sim.pos))
	if outcome.get("win", false):
		_status(String(lv.get("win_text", "Готово!")).format(outcome.get("details", {})), HUD_GREEN)
		Sfx.play("win")
		var note := String(lv.get("note", ""))
		if not note.is_empty() and not progress.notes.has(note):
			progress.notes.append(note)
		progress.reached = maxi(int(progress.reached), mini(index + 1, levels.size() - 1))
		_save_progress()
		if sim is Orbit:
			_set_state(State.SOLVED)
			_fade_to(_enter_station.bind(sim), "Шлюз открыт")
			return
		if (sim is Rocket or sim is Freight) and (_standalone or index == levels.size() - 1):
			level_finished = true
			_status(String(lv.complete_text).format(outcome.details), HUD_GREEN)
		if note.is_empty():
			_set_state(State.SOLVED)
			return
		_set_state(State.WON)
		await get_tree().create_timer(0.8).timeout
		_show_note(note)
		return
	var code := String(outcome.get("code", ""))
	var msgs: Dictionary = lv.get("fail", {})
	var text := String(msgs.get(code, DEFAULT_FAIL.get(code, "Не в этот раз.")))
	if outcome.has("details"):
		text = text.format(outcome.details)
	_fail_attempt(text, code)
	_set_state(State.FALLING if sim is Bridge else State.RESULT)
	if sim is Rocket or sim is Freight or sim is Orbit:
		# Briefly keep the contact point visible, then restore the same settings.
		_retry_delay = 0.65


func _fail_attempt(message: String, code := "") -> void:
	fails += 1
	Sfx.play("fail")
	var lv: Dictionary = levels[index]
	var hint: String = lv.get("hints", {}).get(code, lv.get("hint", ""))
	if fails >= int(lv.get("hint_after", HINT_AFTER)) and not hint.is_empty():
		message += "\nПодсказка: " + hint
	_status(message, HUD_RED)


func _status(message: String, color: Color) -> void:
	_ui.result.text = UI.tx(message)
	_ui.result.add_theme_color_override("font_color", color)


func _show_note(note: String) -> void:
	_set_state(State.NOTE)
	_ui.note_title.text = UI.tx("Заметка %d" % (progress.notes.find(note) + 1))
	_ui.note_text.text = UI.tx(note)
	_ui.note_next.text = UI.tx("Дальше  [Пробел]" if index + 1 < levels.size() else "Конец демо  [Пробел]")
	_ui.note_layer.visible = true


func _on_note_next() -> void:
	_ui.note_layer.visible = false
	_pressed.clear()
	if hero.visible:
		# the way on opens: the ruler sinks, and the player takes him over it and off the right edge of the page
		_set_state(State.SOLVED)
		Sfx.play("wall")
		_ui.result.text = UI.tx("Путь открыт: линейка опустилась. Перелезь через неё и уходи направо.")
		_ui.result.add_theme_color_override("font_color", HUD_GREEN)
		return
	_next_level()


## fade the field to black with a caption, run `then` (open the next level, the menu) and fade back in
func _fade_to(then: Callable, caption: String) -> void:
	if _fading:
		return
	if DisplayServer.get_name() == "headless":   # the scripted tests: no screen to fade, go straight on
		then.call()
		return
	_fading = true
	if _fade == null:
		_fade = ColorRect.new()
		_fade.color = Color(0.02, 0.03, 0.05)
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := Label.new()
		label.name = "caption"
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", UI.font())
		label.add_theme_font_size_override("font_size", 32)
		label.add_theme_color_override("font_color", HUD_GOAL)
		_fade.add_child(label)
		_layer.add_child(_fade)
	_layer.move_child(_fade, -1)
	(_fade.get_node("caption") as Label).text = UI.tx(caption)
	_fade.visible = true
	_fade.modulate.a = 0.0
	Sfx.play("wall")
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, 0.5)
	tw.tween_interval(0.9)
	tw.tween_callback(then)
	tw.tween_property(_fade, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		_fade.visible = false
		_fading = false)


func _next_level() -> void:
	if index + 1 < levels.size():
		_open_level(index + 1)
	else:
		_open_level(index)                   # the last level: he comes back in and it can be played again


## the hero each frame: the ledge eases to its height (he rides it), the ruler sinks once solved, the player moves him
func _hero_tick(delta: float) -> void:
	if state == State.FALLING:
		_bridge_fall(delta)
		return
	var th: float = sim.feet().y
	if shown_h != th:
		shown_h = move_toward(shown_h, th, STACK_SPEED * delta)
		view.ledge_h = shown_h
		view.queue_redraw()
	var w: Dictionary = sim.world.get("wall", {}) if "world" in sim else {}
	if state == State.SOLVED and not w.is_empty():
		if is_nan(shown_wall):
			shown_wall = float(w.h)
		var open_h := minf(float(w.get("open_h", OPEN_WALL_H)), float(w.h))
		if shown_wall != open_h:
			shown_wall = move_toward(shown_wall, open_h, WALL_SINK * delta)
			view.wall_h = shown_wall
			view.queue_redraw()
	_update_solids()
	hero.min_x = view.left_m() + 0.25
	hero.max_x = INF if state == State.SOLVED else view.right_m() - 0.25
	hero.gravity_mps2 = sim.gravity_at(hero.x_m) if state != State.EDIT and sim.has_method("gravity_at") else Hero.GRAVITY
	if view.practice != null:
		if view.practice.in_field(hero.x_m):
			hero.gravity_mps2 = view.practice.cfg.gravity
		elif hero.x_m < -2:
			hero.gravity_mps2 = Hero.GRAVITY
	if state == State.TRAVERSE and sim.has_method("at_release") and hero.mode == "ground":
		_jumped_from_floor = hero.on == ""
	var previous_surface: String = hero.on
	hero.tick(delta, _ctl() if _can_move() else {})
	if view.practice != null and view.practice.phase != Practice.Phase.OPEN and not _ui.journal.visible:
		var lab: Practice = view.practice
		var before := lab.phase
		lab.tick(hero, delta)
		if before != lab.phase:
			_ui.result.text = ""
			if lab.phase == Practice.Phase.OPEN:
				_ui.obj_goal.text = UI.tx(String(levels[index].goal))
			Sfx.play("win" if lab.phase == Practice.Phase.OPEN else "tick")
		if absf(hero.x_m - lab.x) < 19:
			view.queue_redraw()
			_captions.queue_redraw()
	_pressed.clear()
	if hero.mode == "ground":
		_safe = Vector2(hero.x_m, hero.y_m)
	elif hero.y_m < FALL_Y and not hero.pits.is_empty():
		_respawn()
	_place_hero()
	if sim is Origin and state == State.TRAVERSE:
		if hero.mode == "ground":
			sim.contact(hero.on)
		if sim.done:
			_on_run_end(sim.outcome)
		elif hero.on == "cliff" and previous_surface != hero.on:
			_status("Иди вправо по золотому мосту.", HUD_TEXT)
		elif hero.mode == "climb" and not _ui.result.text.is_empty():
			_ui.result.text = ""
	if sim is Bridge and sim.armed:
		var previous_load: float = sim.load_kg
		sim.update_crossing(hero.x_m, hero.mode == "ground")
		if sim.load_kg != previous_load:
			_captions.queue_redraw()
		if state == State.TRAVERSE and sim.done:
			_on_run_end(sim.outcome)
			view.queue_redraw()
	var exit_x := float(sim.world.get("exit_x", view.right_m()))
	if state == State.SOLVED and not level_finished and hero.x_m - hero.HALF_W > exit_x:
		var complete := String(levels[index].get("complete_text", ""))
		level_finished = true
		if (_standalone or index + 1 == levels.size()) and not complete.is_empty():
			_ui.result.text = UI.tx(complete)
			if not _standalone and DisplayServer.get_name() != "headless":
				get_tree().create_timer(3.0).timeout.connect(_end_game)
		else:
			_fade_to(_next_level, "Уровень пройден")


## Bring Leo through the airlock before enabling the narrative trigger.
func _enter_station(flight: Orbit) -> void:
	if sim != flight:
		return  # reset during the fade
	flight.inside = true
	level_finished = true
	hero.visible = true
	_held.clear()
	_pressed.clear()
	_stand_on_floor(6.0)
	view.queue_redraw()
	_captions.queue_redraw()
	_status(levels[index].complete_text if _standalone else "Лео на станции. E — открыть финал.", HUD_GREEN)


## The same narrative hook serves the campaign and the fallback fade.
func _end_game() -> void:
	if _story and Cutscene.exists("final"):
		_play_cutscenes(["final"], func(): _open_menu("title"))
	else:
		_fade_to(func(): _open_menu("title"), "Конец")


func _bridge_fall(delta: float) -> void:
	sim.advance_fall(delta)
	hero.y_m = -sim.fall_m
	_place_hero()
	view.queue_redraw()
	if sim.fall_m >= 3.0:
		sim.restore_deck()
		_held.clear()
		_pressed.clear()
		_stand_on_floor(sim.feet().x)
		_set_state(State.RESULT)
		_update_solids()
		_captions.queue_redraw()


func _can_move() -> bool:
	if level_finished or _menu.visible or _cutscene != null or _ui.journal.visible:
		return false
	if state == State.RUNNING:
		return sim.has_method("at_release")
	return state in [State.EDIT, State.RESULT, State.SOLVED, State.TRAVERSE]


## the title or the pause menu over the field; the HUD steps aside, held keys let go, a running try waits
func _open_menu(m: String) -> void:
	_held.clear()
	_pressed.clear()
	_ui.root.visible = false
	var started: bool = int(progress.reached) > 0 or not progress.notes.is_empty()
	_menu.open(m, "Продолжить" if started else "Играть")


func _on_menu_closed(from_title: bool) -> void:
	_ui.root.visible = true
	if from_title:
		if sim is Orbit and sim.inside:
			_open_level(index)
		# a new game opens on the intro film, then the first level's own cutscene; the briefing once the player is in
		var ids := [String(levels[index].get("cutscene_before", ""))]
		if int(progress.reached) == 0 and progress.notes.is_empty():
			ids.push_front("intro")
		# a continued save does not replay what the player has already watched (after the final: the last act)
		ids = ids.filter(func(id): return not progress.seen.has(String(id)))
		_play_cutscenes(ids, _show_brief)


## the cutscenes named (ids with no file in cutscenes/ are left out) over everything, then `then`; the HUD hides and
## the game waits meanwhile. Off in tests and --level= runs: `then` straight away.
func _play_cutscenes(ids: Array, then := Callable()) -> void:
	var todo := ids.filter(func(id): return Cutscene.exists(String(id)))
	if todo.is_empty() or not _story or _cutscene != null:
		if then.is_valid():
			then.call()
		return
	_held.clear()
	_pressed.clear()
	_ui.root.visible = false
	_cutscene = Cutscene.new()
	add_child(_cutscene)
	_cutscene.finished.connect(func():
		_cutscene = null
		_held.clear()
		_pressed.clear()
		_ui.root.visible = true
		if then.is_valid():
			then.call())
	_cutscene.play(todo)
	for id in todo:
		if not progress.seen.has(String(id)):
			progress.seen.append(String(id))
	_save_progress()


func _ctl() -> Dictionary:
	var x := 0.0
	if _held.has(KEY_LEFT) or _held.has(KEY_A):
		x -= 1.0
	if _held.has(KEY_RIGHT) or _held.has(KEY_D):
		x += 1.0
	return { x = x, up = _held.has(KEY_UP) or _held.has(KEY_W), down = _held.has(KEY_DOWN) or _held.has(KEY_S),
		jump = _pressed.has(KEY_SPACE), up_pressed = _pressed.has(KEY_UP) or _pressed.has(KEY_W),
		jump_held = _held.has(KEY_SPACE) or _held.has(KEY_UP) or _held.has(KEY_W) }


func _reset() -> void:
	if _console_level:
		_open_level(index)
		return
	if state != State.EDIT and state != State.RESULT:
		return
	params = LevelData.start_params(levels[index])
	for r in _rows:
		r.slider.set_value_no_signal(params[r.id])
		_show_value(r)
	_ui.result.text = ""
	_set_state(State.EDIT)
	_preview()


func _set_state(s: State) -> void:
	state = s
	var editing := s == State.EDIT or s == State.RESULT
	_ui.launch.disabled = not editing
	_ui.reset.disabled = not (editing or _console_level)
	for r in _rows:
		r.slider.editable = editing and not r.locked


# ---------------------------------------------------------------- input

## the 1280x720 frame in the middle of whatever the window shows; the margins filled as sky and desk
func _fit() -> void:
	var vs := get_viewport().get_visible_rect().size
	var m := ((vs - Vector2(1280, 720)) * 0.5).floor()
	position = m
	_layer.offset = m
	var split := m.y + 616.0                 # the walking line on screen
	_fill_sky.position = Vector2.ZERO
	_fill_sky.size = Vector2(vs.x, split)
	_fill_desk.position = Vector2(0, split)
	_fill_desk.size = Vector2(vs.x, vs.y - split)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	if key.pressed and (key.keycode == KEY_F11 or (key.alt_pressed and key.keycode in [KEY_ENTER, KEY_KP_ENTER])):
		var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()
		return
	if _menu.visible or _cutscene != null:
		return                               # the menu reads its own keys
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode   # by place on the keyboard: E, R, N, WASD work in any layout (Russian, Kazakh)
	if code in MOVE_KEYS:
		# held keys move him; the sliders never see the arrows
		if key.pressed and _ui.brief.visible:
			_hide_brief()
		if key.pressed:
			_held[code] = true
			_pressed[code] = true
		else:
			_held.erase(code)
		get_viewport().set_input_as_handled()
	if not key.pressed:
		return
	var journal_open: bool = _ui.journal.visible
	match code:
		KEY_ESCAPE:
			if journal_open:
				_toggle_journal()
			elif state != State.NOTE and state != State.WON:
				_open_menu("pause")
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if state == State.NOTE:
				_on_note_next()
			elif code == KEY_SPACE and state == State.RUNNING and sim is Orbit and not journal_open:
				if sim.press_space():
					Sfx.play("launch")
			elif code == KEY_SPACE and state == State.RUNNING and sim is Rocket and not journal_open:
				sim.cut_engine()
			elif code != KEY_SPACE and not journal_open:
				_try_launch()
		KEY_R:
			if not journal_open:
				_reset()
		KEY_N:
			_toggle_journal()
		KEY_TAB:
			if _ui.brief.visible:
				_hide_brief()
			else:
				_show_brief()
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- UI (built in code: no scene to keep in sync)

func _draw_captions() -> void:
	if sim != null and sim.has_method("draw_captions"):
		sim.draw_captions(_captions, view)
	if view.practice != null and view.is_wide():
		view.practice.captions(_captions, view, sim)


func _build_ui() -> void:
	RenderingServer.set_default_clear_color(UI.COVER)
	var layer := CanvasLayer.new()
	_layer = layer
	add_child(layer)
	var root := Control.new()
	root.theme = UI.make()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(1280, 720)
	root.clip_contents = true            # the tray slides off the frame's bottom edge: off-frame stays hidden in a taller window
	layer.add_child(root)
	root.add_child(_captions)
	_captions.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # the pixel font stays sharp
	_captions.draw.connect(_draw_captions)

	# the page's briefing, as games open a mission: centred on a dark band over the field, no card; it fades after
	# BRIEF_HOLD s or at his first step, and Tab brings it back
	_ui.brief = Control.new()
	_ui.brief.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.brief.size = Vector2(1280, 720)
	root.add_child(_ui.brief)
	var band := TextureRect.new()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.28, 0.72, 1.0])
	grad.colors = PackedColorArray([Color(0.02, 0.02, 0.04, 0.0), Color(0.02, 0.02, 0.04, 0.9), Color(0.02, 0.02, 0.04, 0.9), Color(0.02, 0.02, 0.04, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	band.texture = gt
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.position = Vector2(0, 170)
	band.size = Vector2(1280, 330)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.brief.add_child(band)
	var bbox := VBoxContainer.new()
	bbox.add_theme_constant_override("separation", 12)
	bbox.position = Vector2(240, 214)
	bbox.size = Vector2(800, 240)
	bbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.brief.add_child(bbox)
	_ui.section = _hud_label(bbox, 16, HUD_SOFT, true)
	_ui.title = _hud_label(bbox, 48, HUD_TEXT, true)
	_ui.intro = _hud_label(bbox, 16, HUD_TEXT, true)
	_ui.goal = _hud_label(bbox, 16, HUD_GOAL, true)
	var more := _hud_label(bbox, 16, HUD_SOFT, true)
	more.text = UI.tx("Tab  брифинг      R  заново      Esc  меню")
	for l in [_ui.section, _ui.title, _ui.intro, _ui.goal, more]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 800

	# top left, while playing: the page's name and its goal, one line each, straight on the field
	var objw := Control.new()
	objw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(objw)
	_ui.obj = objw
	var shade := TextureRect.new()          # a soft dark wash behind it, fading to the right, so it reads over any sky
	var sg := Gradient.new()
	sg.colors = PackedColorArray([Color(0.02, 0.02, 0.04, 0.62), Color(0.02, 0.02, 0.04, 0.0)])
	var st := GradientTexture2D.new()
	st.gradient = sg
	st.width = 64
	st.height = 4
	shade.texture = st
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.position = Vector2(0, 6)
	shade.size = Vector2(760, 60)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objw.add_child(shade)
	var obj := VBoxContainer.new()
	obj.add_theme_constant_override("separation", 0)
	obj.position = Vector2(24, 12)
	obj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objw.add_child(obj)
	_ui.obj_title = _hud_label(obj, 16, HUD_SOFT)
	_ui.obj_goal = _hud_label(obj, 16, HUD_GOAL, true)
	_ui.obj_goal.custom_minimum_size.x = 620

	# top right: the page count and the keys that work anywhere, as quiet text buttons, over a dark wash fading left
	var trs := TextureRect.new()
	var trg := Gradient.new()
	trg.colors = PackedColorArray([Color(0.02, 0.02, 0.04, 0.0), Color(0.02, 0.02, 0.04, 0.7)])
	var trt := GradientTexture2D.new()
	trt.gradient = trg
	trt.width = 64
	trt.height = 4
	trs.texture = trt
	trs.stretch_mode = TextureRect.STRETCH_SCALE
	trs.position = Vector2(700, 6)
	trs.size = Vector2(580, 50)
	trs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(trs)
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 20)
	tr.position = Vector2(760, 14)
	tr.size = Vector2(496, 30)
	tr.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(tr)
	_ui.level = _hud_label(tr, 16, HUD_SOFT)
	_ui.reset = _hud_button(tr, "R Заново", _reset)
	# the notes stay on N (the tests use them) but have no button: the story goes to the cutscenes instead
	_hud_button(tr, "Esc Меню", func(): _open_menu("pause"))

	# what the last try did, the hint, why a throw was refused: a dark strip above the tray, centred
	_ui.status = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.04, 0.68)
	sb.set_content_margin_all(10)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	_ui.status.add_theme_stylebox_override("panel", sb)
	_ui.status.position = Vector2(290, 548)
	_ui.status.custom_minimum_size = Vector2(700, 0)
	_ui.status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_ui.status)
	var sv := VBoxContainer.new()
	_ui.status.add_child(sv)
	_ui.result = _hud_label(sv, 16, HUD_RED, true)
	_ui.result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.status.visible = false

	# bottom: the tray of the five parameters and the throw; it slides up while the hero stands at the throw spot
	_ui.tray = PanelContainer.new()
	_ui.tray.add_theme_stylebox_override("panel", UI.card(UI.PAPER, Vector4(16, 8, 16, 10)))
	_ui.tray.position = Vector2(8, TRAY_DOWN)
	_ui.tray.size = Vector2(1264, 0)
	root.add_child(_ui.tray)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 18)
	_ui.tray.add_child(trow)
	_ui.rows = HBoxContainer.new()
	_ui.rows.add_theme_constant_override("separation", 18)
	_ui.rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(_ui.rows)
	_ui.launch = _button(trow, "Бросок  E", _try_launch)
	_ui.launch.theme_type_variation = "MainButton"
	_ui.launch.custom_minimum_size = Vector2(150, 0)
	_ui.launch.add_theme_font_size_override("font_size", 24)

	# bottom left, while the tray is down: the keys, as key caps
	_ui.keys = HBoxContainer.new()
	_ui.keys.add_theme_constant_override("separation", 6)
	_ui.keys.position = Vector2(16, 676)
	root.add_child(_ui.keys)
	for part in [["left"], ["right"], " идти    ", ["up"], ["Пробел"], " прыжок    ", ["up"], " у края: залезть    ", ["E"]]:
		if part is Array:
			_ui.keys.add_child(UI.keycap(part[0]))
		else:
			var l := _label(_ui.keys, 16, UI.PAPER_LIGHT)
			l.text = UI.tx(part)
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
			l.add_theme_constant_override("shadow_offset_x", 2)
			l.add_theme_constant_override("shadow_offset_y", 2)
	_ui.launch_keys = _label(_ui.keys, 16, UI.PAPER_LIGHT)
	_ui.launch_keys.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_ui.launch_keys.add_theme_constant_override("shadow_offset_x", 2)
	_ui.launch_keys.add_theme_constant_override("shadow_offset_y", 2)
	_ui.flight_keys = HBoxContainer.new()
	_ui.flight_keys.position = _ui.keys.position
	_ui.flight_keys.add_theme_constant_override("separation", 6)
	root.add_child(_ui.flight_keys)
	for part in [["A"], ["D"], " руль    ", ["Пробел"], " выключить двигатель"]:
		if part is Array:
			_ui.flight_keys.add_child(UI.keycap(part[0]))
		else:
			_label(_ui.flight_keys, 16, UI.PAPER_LIGHT).text = UI.tx(part)

	# the note that a solved level gives: an old sheet taped over the field
	_ui.note_layer = _overlay(root, "scrap")
	var nbox: VBoxContainer = _ui.note_layer.get_meta("box")
	_ui.note_title = _label(nbox, 24, UI.RED)
	_ui.note_text = _label(nbox, 20, UI.INK, true)
	_ui.note_next = _button(nbox, "Дальше", _on_note_next)
	_ui.note_next.size_flags_horizontal = Control.SIZE_SHRINK_END

	# the journal: every note found so far, on a notebook page
	_ui.journal = _overlay(root, "page")
	var jbox: VBoxContainer = _ui.journal.get_meta("box")
	_label(jbox, 32, UI.INK).text = "Заметки"
	_ui.journal_text = _label(jbox, 16, UI.TEXT, true)
	var close := _button(jbox, "Закрыть  N", _toggle_journal)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_ui.root = root

	# over everything: the title screen and the pause menu (Esc)
	_menu = Menu.new()
	_menu.size = Vector2(1280, 720)
	layer.add_child(_menu)
	_menu.closed.connect(_on_menu_closed)


## HUD text straight on the field: light, with a hard 2 px shadow so it reads over any backdrop
func _hud_label(parent: Node, size: int, color: Color, wrap := false) -> Label:
	var l := _label(parent, size, color, wrap)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## a quiet text button for the HUD: no plate, light text that warms on hover
func _hud_button(parent: Node, text: String, cb: Callable) -> Button:
	var b := _button(parent, text, cb)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", HUD_SOFT)
	b.add_theme_color_override("font_hover_color", HUD_GOAL)
	b.add_theme_color_override("font_pressed_color", HUD_TEXT)
	b.add_theme_color_override("font_disabled_color", Color(HUD_SOFT, 0.4))
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	b.add_theme_constant_override("shadow_offset_x", 2)
	b.add_theme_constant_override("shadow_offset_y", 2)
	return b


## the briefing in (a short fade) and out; while it is up the one-line objective steps aside
func _show_brief() -> void:
	_brief_t = BRIEF_HOLD
	_fade_brief(true)


func _hide_brief() -> void:
	_brief_t = 0.0
	_fade_brief(false)


func _fade_brief(on: bool) -> void:
	if _brief_tween != null:
		_brief_tween.kill()
	_brief_tween = create_tween().set_parallel()
	if on:
		_ui.brief.visible = true
		_brief_tween.tween_property(_ui.brief, "modulate:a", 1.0, 0.35).from(0.0)
		_brief_tween.tween_property(_ui.obj, "modulate:a", 0.0, 0.2)
		_brief_tween.tween_property(_captions, "modulate:a", 0.0, 0.2)
	else:
		_brief_tween.tween_property(_ui.brief, "modulate:a", 0.0, 0.5)
		_brief_tween.tween_property(_ui.obj, "modulate:a", 1.0, 0.5)
		_brief_tween.tween_property(_captions, "modulate:a", 1.0, 0.5)
		_brief_tween.chain().tween_callback(func(): _ui.brief.visible = false)


## a paper card at pos holding a VBox; text in it wraps at width
func _card(root: Control, pos: Vector2, width: float) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", UI.card())
	c.position = pos
	c.custom_minimum_size = Vector2(width, 0)
	root.add_child(c)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 4)
	c.add_child(b)
	return c


## the tray up at the throw spot while the parameters can be set, the key help while it is down
func _tray_tick(delta: float) -> void:
	var in_ship: bool = sim is Rocket and sim.launched
	var orbital: bool = sim is Orbit and sim.launched
	_ui.obj.visible = not in_ship and not orbital
	_ui.flight_keys.visible = in_ship and state == State.RUNNING
	var up: bool = (state == State.EDIT or state == State.RESULT) and hero.visible and hero.mode != "auto" \
		and _at_throw_spot() and not _ui.journal.visible and _retry_delay <= 0
	if not hero.visible:
		up = not in_ship and (state == State.EDIT or state == State.RESULT)
	var target := TRAY_UP if up else TRAY_DOWN
	var y: float = _ui.tray.position.y
	if y != target:
		_ui.tray.position.y = move_toward(y, target, 900.0 * delta)
	_ui.keys.visible = not up and state != State.NOTE and not level_finished and not in_ship and not orbital \
		and not _ui.brief.visible and (index == 0 or _console_level) and not (sim is Freight and view.running) \
		and (not view.is_wide() or absf(hero.x_m - float(sim.world.get("console_x", hero.x_m))) < 4.0)
	_ui.status.visible = _ui.result.text != ""
	if _brief_t > 0.0 and state != State.NOTE and not _ui.journal.visible:
		_brief_t -= delta
		if _brief_t <= 0.0:
			_hide_brief()
	if (state == State.NOTE or _ui.journal.visible) and _ui.brief.visible and _brief_t > 0.0:
		_hide_brief()


func _overlay(root: Control, kind: String) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.05, 0.04, 0.62)
	dim.size = Vector2(1280, 720)
	dim.visible = false
	root.add_child(dim)
	var center := CenterContainer.new()
	center.size = dim.size
	dim.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	center.add_child(card)
	var sheet := Paper.new()
	sheet.kind = kind
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(sheet)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 58 if kind == "page" else 32)
	m.add_theme_constant_override("margin_right", 32)
	m.add_theme_constant_override("margin_top", 30)
	m.add_theme_constant_override("margin_bottom", 26)
	card.add_child(m)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 16)
	m.add_child(b)
	dim.set_meta("box", b)
	return dim


func _fill_rows(lv: Dictionary) -> void:
	for c in _ui.rows.get_children():
		c.queue_free()
	_rows.clear()
	for pr in lv.get("params", []):
		var locked := bool(pr.get("locked", false))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = 1.0
		col.custom_minimum_size.x = 180
		col.visible = not locked   # a fixed value is not the player's to read off a tray: the row stays only for its value
		_ui.rows.add_child(col)
		var top := HBoxContainer.new()
		col.add_child(top)
		var name_label := _label(top, 16, UI.INK if not locked else UI.INK_FAINT)
		name_label.text = UI.tx(String(pr["name"]))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.tooltip_text = name_label.text
		name_label.mouse_filter = Control.MOUSE_FILTER_PASS
		var value_label := _label(top, 16, UI.INK if not locked else UI.INK_FAINT)
		var slider := ParamBar.new()
		slider.min_value = float(pr["min"])
		slider.max_value = float(pr["max"])
		slider.step = float(pr["step"])
		slider.value = float(pr["start"])
		slider.editable = not locked
		slider.focus_mode = Control.FOCUS_NONE   # the arrow keys walk the hero
		col.add_child(slider)
		var ends := HBoxContainer.new()
		col.add_child(ends)
		var unit := String(pr.get("unit", ""))
		var lo := _label(ends, 16, UI.INK_FAINT)
		lo.text = UI.tx(_fmt(float(pr["min"]), float(pr["step"])) if not locked else "locked")
		lo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hi := _label(ends, 16, UI.INK_FAINT)
		hi.text = UI.tx(_fmt(float(pr["max"]), float(pr["step"])) if not locked else "")
		var r := {"id": String(pr["id"]), "slider": slider, "value_label": value_label, "locked": locked,
			"unit": unit, "step": float(pr["step"])}
		_rows.append(r)
		_show_value(r)
		slider.value_changed.connect(_on_slider.bind(r))


func _on_slider(v: float, r: Dictionary) -> void:
	params[r.id] = v
	Sfx.play("tick")
	_show_value(r)
	if sim is Rocket or sim is Freight or sim is Origin or sim is Orbit:
		# The instruments now show this setup, not the previous flight.
		_ui.result.text = ""
	if state == State.RESULT:
		_set_state(State.EDIT)
	if state == State.EDIT:
		_preview()


func _show_value(r: Dictionary) -> void:
	var v: float = r.slider.value
	r.value_label.text = UI.tx(_fmt(v, r.step) + " " + r.unit)


func _fmt(v: float, st: float) -> String:
	# step_decimals(0.25) gives one digit, but the anchors move in quarters.
	var decimals := 0
	while decimals < 6 and not is_equal_approx(st, roundf(st)):
		st *= 10.0
		decimals += 1
	return ("%." + str(decimals) + "f") % v


func _toggle_journal() -> void:
	if state == State.NOTE or state == State.WON:
		return
	var j: Control = _ui.journal
	Sfx.play("page")
	if j.visible:
		j.visible = false
		return
	var lines: Array = []
	for i in progress.notes.size():
		lines.append("%d. %s" % [i + 1, progress.notes[i]])
	_ui.journal_text.text = UI.tx("\n\n".join(lines) if not lines.is_empty() else "Пока пусто.")
	j.visible = true


func _label(parent: Node, size: int, color: Color, wrap := false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 200
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = UI.tx(text)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): Sfx.play("click"))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


# ---------------------------------------------------------------- progress (user://, survives a restart)

func _load_progress() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if data is Dictionary:
		# Before the bridge was inserted, saves only held a zero-based position.
		var slot := int(data.get("reached", 0))
		var legacy_ids := {0: "kin_01", 1: "dyn_02", 2: "nrg_03", 3: "mom_04", 4: "osc_05", 5: "resistance_04", 6: "gravity_06"}
		var saved := _level_index(String(data.get("reached_id", legacy_ids.get(slot, ""))))
		progress.reached = saved if saved >= 0 else clampi(slot, 0, maxi(levels.size() - 1, 0))
		progress.notes = data.get("notes", [])
		progress.seen = data.get("seen", [])


func _save_progress() -> void:
	if _demo_run:
		return
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	progress.reached_id = levels[progress.reached].id
	f.store_string(JSON.stringify(progress))
	f.close()
	# write then swap: a crash while writing never leaves half a save
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	DirAccess.rename_absolute(tmp, save_path)
