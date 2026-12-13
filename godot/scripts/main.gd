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
const ParamBar := preload("res://scripts/param_bar.gd")
const TRAY_UP := 620.0               # screen px: the parameter tray's top while it is up
const TRAY_DOWN := 740.0             # and while it is down, off the bottom of the screen
const LevelData := preload("res://scripts/level_data.gd")
const WorldView := preload("res://scripts/world_view.gd")
const SimBase := preload("res://scripts/sims/sim_base.gd")
const Hero := preload("res://scripts/hero.gd")
const Bridge := preload("res://scripts/sims/bridge.gd")
const Rocket := preload("res://scripts/sims/rocket.gd")

const DEFAULT_BG := "floodplain"       # a level without "background" in its JSON gets this one (art/bg/<name>)
const SAVE_PATH := "user://progress.json"   # players; a test run passes  -- --save=<path>  to keep it elsewhere
const PLAY_SPEED := 1.0              # sim seconds per real second while a run plays
const HINT_AFTER := 3                # failed tries before the level's hint shows
const STACK_SPEED := 4.0             # m/s: how fast the ledge (and the hero on it) eases to a new height
const OPEN_WALL_H := 2.0             # m: the ruler sinks to this once the level is solved, so he can climb it
const WALL_SINK := 1.5               # m/s
const MOVE_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S, KEY_SPACE]

const DEFAULT_FAIL := {
	"wall": "It hit the wall.",
	"short": "Too short.",
	"long": "Too far.",
	"timeout": "Nothing happened.",
}

enum State { EDIT, RUNNING, RESULT, WON, NOTE, SOLVED, TRAVERSE, FALLING }

var levels: Array = []
var index := 0
var state := State.EDIT
var params := {}                    # id -> value the player has set
var sim = null                      # the sim being shown (preview or run)
var fails := 0
var level_finished := false
var progress := {"reached": 0, "notes": []}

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
		elif a.begins_with("--level="):
			requested_level = a.substr(8)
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
	view.add_child(hero)
	hero.landed.connect(_on_landed)
	_build_ui()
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


# ---------------------------------------------------------------- levels and runs

func _level_index(id: String) -> int:
	for i in levels.size():
		if levels[i].get("id") == id:
			return i
	return -1


func _open_level(i: int) -> void:
	index = i
	var lv: Dictionary = levels[index]
	fails = 0
	level_finished = false
	_jumped_from_floor = false
	_retry_delay = 0.0
	_pressed.clear()
	_console_level = lv.get("world", {}).has("console_x")
	params = LevelData.start_params(lv)
	view.ghost = PackedVector2Array()
	shown_h = NAN
	shown_wall = NAN
	view.wall_h = NAN
	_ui.section.text = UI.tx(String(lv.get("section", "")))
	_ui.title.text = UI.tx(String(lv.get("title", "")))
	_ui.intro.text = UI.tx(String(lv.get("intro", "")))
	_ui.goal.text = UI.tx("Goal: " + String(lv.get("goal", "")))
	_ui.result.text = ""
	_ui.level.text = UI.tx("Level %d" % int(lv.number) if lv.has("number") else "Page %d of %d" % [index + 1, levels.size()])
	_ui.launch.text = UI.tx("Run  E" if _console_level else "Throw  E")
	_ui.launch_keys.text = UI.tx(" use console" if _console_level else " throw (from the books)")
	_fill_rows(lv)
	hero.mu = float(lv.get("shoe_mu", Hero.SHOE_MU))   # the floor's grip for this page: ice 0.1, rubber 1.0
	_set_state(State.EDIT)
	_preview()
	if sim.has_method("at_release"):
		_ui.launch.text = UI.tx("Apply  E")
		_ui.launch_keys.text = UI.tx(" console / release")
	elif sim is Bridge:
		_ui.launch.text = UI.tx("Rig  E")
		_ui.launch_keys.text = UI.tx(" lock / adjust anchors")
	elif sim is Rocket:
		_ui.launch.text = UI.tx("Launch  E")
		_ui.launch_keys.text = UI.tx(" launch at console")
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


func _stand_on_floor(x: float) -> void:
	hero.on = ""
	hero.target_m = x
	hero.y_m = 0.0
	hero.arrive()
	_place_hero(true)


func _preview() -> void:
	sim = LevelData.make_sim(levels[index])
	sim.setup(levels[index], params)
	view.set_background(String(levels[index].get("background", DEFAULT_BG)))
	view.show_sim(sim, false)
	_captions.queue_redraw()
	hero.visible = sim.has_method("feet")
	view.hide_body = hero.visible and not _console_level
	if hero.visible:
		hero.target_m = sim.feet().x
		if is_nan(shown_h):
			_snap_ledge()
		_place_hero(true)


func _snap_ledge() -> void:
	shown_h = sim.feet().y
	view.ledge_h = shown_h
	_update_solids()


## teleport: a jump in place (a level opens, a throw starts), not a step of the tick: no in-between frames
## a landing from high up: a small puff of dust at his feet (no screen shake: it made him feel a ton)
func _on_landed(impact: float) -> void:
	if state == State.TRAVERSE and sim is Bridge:
		# A buffered jump may immediately take off again on this same tick.
		sim.update_crossing(hero.x_m, true)
		_captions.queue_redraw()
	elif state == State.TRAVERSE:
		var gantry: Dictionary = sim.world.gantry
		if hero.on == "gantry":
			_status("Walk to the release lever and press E.", UI.INK)
		elif _jumped_from_floor and hero.on == "" and absf(hero.x_m - float(gantry.x0)) < 1.2:
			var apex: float = Hero.GRAVITY * Hero.JUMP_H / hero.gravity_mps2
			var message := "Hold Jump and move right to land on the gantry."
			if apex < float(gantry.h):
				message = "Full jump %.1f m. Gantry %.1f m. Lower climb gravity at the console." % [apex, float(gantry.h)]
			_fail_attempt(message)
	if impact <= Hero.HARD_LANDING:
		return
	var k := clampf((impact - Hero.HARD_LANDING) / 3.0, 0.0, 1.0)
	var dust := CPUParticles2D.new()
	dust.position = view.m2p_exact(Vector2(hero.x_m, hero.y_m)) + Vector2(0, -1)
	dust.z_index = 40
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.amount = 3 + int(round(k * 2.0))
	dust.lifetime = 0.35
	dust.direction = Vector2(0, -1)
	dust.spread = 80.0
	dust.initial_velocity_min = 10.0
	dust.initial_velocity_max = 20.0
	dust.gravity = Vector2(0, 90)
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 2.0
	dust.color = Color("8a93a8")
	dust.color_ramp = Gradient.new()
	dust.color_ramp.set_color(0, Color(0.54, 0.58, 0.66, 0.9))
	dust.color_ramp.set_color(1, Color(0.54, 0.58, 0.66, 0.0))
	dust.finished.connect(dust.queue_free)
	view.add_child(dust)
	dust.emitting = true


func _place_hero(teleport := false) -> void:
	hero.position = view.m2p_exact(Vector2(hero.x_m, hero.y_m))
	if teleport:
		hero.reset_physics_interpolation()


func _update_solids() -> void:
	hero.solids = sim.solids(shown_h, shown_wall, state == State.SOLVED) if sim.has_method("solids") else []


## E / Enter / the button: a throw, only from the throw spot (on the stack of books)
func _try_launch() -> void:
	if sim is Rocket:
		if state == State.SOLVED and not level_finished:
			_next_level()
		elif state in [State.EDIT, State.RESULT] and hero.visible:
			if _at_throw_spot():
				_launch()
			else:
				_status("Walk to the blue console to launch.", UI.INK)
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
		var message := "Walk to the console before starting the pusher." if _console_level else \
			"You can only throw from the stack of books. Walk up to it and hold Up to climb it."
		_ui.result.text = UI.tx(message)
		_ui.result.add_theme_color_override("font_color", UI.INK)
		return
	_launch()


func _use_rig() -> void:
	if state not in [State.EDIT, State.RESULT, State.TRAVERSE]:
		return
	if not _at_throw_spot():
		_status("Move to the blue console to adjust the anchors.", UI.INK)
		return
	if state == State.TRAVERSE:
		_set_state(State.EDIT)
		_status("Adjust the anchors and press E to lock them.", UI.INK)
	else:
		_set_state(State.TRAVERSE)
		_status("Anchors locked. Walk right across the deck.", UI.INK)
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
			_status("Weight released.", UI.INK)
		elif _at_throw_spot():
			_set_state(State.EDIT)
			_status("Adjust both fields, then press E to apply.", UI.INK)
		else:
			_status("Use the release lever on the gantry, or return to the field console.", UI.INK)
	elif state == State.EDIT or state == State.RESULT:
		if not _at_throw_spot():
			_status("Return to the ground console to set the gravity fields.", UI.INK)
			return
		_preview()
		_set_state(State.TRAVERSE)
		_status("Fields active. Jump onto the gantry and use the release lever.", UI.INK)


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
	view.show_sim(sim, true)
	if sim is Rocket:
		hero.visible = false
		_pressed.clear()
		sim.launch()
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


func _physics_process(delta: float) -> void:
	if hero.visible:
		_hero_tick(delta)              # the hero runs on the fixed tick: his jump windows count ticks


func _process(delta: float) -> void:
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
	var speed := PLAY_SPEED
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
	if outcome.get("win", false):
		_status(String(lv.get("win_text", "Done!")).format(outcome.get("details", {})), UI.GREEN)
		var note := String(lv.get("note", ""))
		if not note.is_empty() and not progress.notes.has(note):
			progress.notes.append(note)
		progress.reached = maxi(int(progress.reached), mini(index + 1, levels.size() - 1))
		_save_progress()
		if sim is Rocket and (_standalone or index == levels.size() - 1):
			level_finished = true
			_status(String(lv.complete_text).format(outcome.details), UI.GREEN)
		if note.is_empty():
			_set_state(State.SOLVED)
			return
		_set_state(State.WON)
		await get_tree().create_timer(0.8).timeout
		_show_note(note)
		return
	var code := String(outcome.get("code", ""))
	var msgs: Dictionary = lv.get("fail", {})
	var text := String(msgs.get(code, DEFAULT_FAIL.get(code, "Not this time.")))
	if outcome.has("details"):
		text = text.format(outcome.details)
	_fail_attempt(text)
	_set_state(State.FALLING if sim is Bridge else State.RESULT)
	if sim is Rocket:
		# Briefly keep the contact point visible, then restore the same settings.
		_retry_delay = 0.65


func _fail_attempt(message: String) -> void:
	fails += 1
	if fails >= HINT_AFTER and levels[index].has("hint"):
		message += "\nHint: " + String(levels[index].hint)
	_status(message, UI.RED)


func _status(message: String, color: Color) -> void:
	_ui.result.text = UI.tx(message)
	_ui.result.add_theme_color_override("font_color", color)


func _show_note(note: String) -> void:
	_set_state(State.NOTE)
	_ui.note_title.text = UI.tx("Note %d" % (progress.notes.find(note) + 1))
	_ui.note_text.text = UI.tx(note)
	_ui.note_next.text = UI.tx("Next  [Space]" if index + 1 < levels.size() else "End of demo  [Space]")
	_ui.note_layer.visible = true


func _on_note_next() -> void:
	_ui.note_layer.visible = false
	_pressed.clear()
	if hero.visible:
		# the way on opens: the ruler sinks, and the player takes him over it and off the right edge of the page
		_set_state(State.SOLVED)
		_ui.result.text = UI.tx("The way is open: the ruler has sunk. Climb over it and walk off to the right.")
		_ui.result.add_theme_color_override("font_color", UI.GREEN)
		return
	_next_level()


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
	if state == State.TRAVERSE and sim.has_method("at_release") and hero.mode == "ground":
		_jumped_from_floor = hero.on == ""
	hero.tick(delta, _ctl() if _can_move() else {})
	_pressed.clear()
	_place_hero()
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
		if (_standalone or index + 1 == levels.size()) and not complete.is_empty():
			level_finished = true
			_ui.result.text = UI.tx(complete)
		else:
			_next_level()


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
	if level_finished or _ui.journal.visible:
		return false
	if state == State.RUNNING:
		return sim.has_method("at_release")
	return state in [State.EDIT, State.RESULT, State.SOLVED, State.TRAVERSE]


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

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode   # by place on the keyboard: E, R, N, WASD work in any layout (Russian, Kazakh)
	if code in MOVE_KEYS:
		# held keys move him; the sliders never see the arrows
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
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if state == State.NOTE:
				_on_note_next()
			elif code == KEY_SPACE and state == State.RUNNING and sim is Rocket and not journal_open:
				sim.cut_engine()
			elif code != KEY_SPACE and not journal_open:
				_try_launch()
		KEY_R:
			if not journal_open:
				_reset()
		KEY_N:
			_toggle_journal()
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- UI (built in code: no scene to keep in sync)

func _draw_captions() -> void:
	if sim != null and sim.has_method("draw_captions"):
		sim.draw_captions(_captions, view)


func _build_ui() -> void:
	RenderingServer.set_default_clear_color(UI.COVER)
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.theme = UI.make()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(1280, 720)
	layer.add_child(root)
	root.add_child(_captions)
	_captions.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_captions.draw.connect(_draw_captions)

	# top left: the page's heading, a paper card over the sky of the field
	var head := _card(root, Vector2(16, 14), 560)
	_ui.head = head
	var hbox: VBoxContainer = head.get_child(0)
	_ui.section = _label(hbox, 16, UI.INK_SOFT)
	_ui.title = _label(hbox, 32, UI.INK)
	_ui.intro = _label(hbox, 16, UI.TEXT, true)
	_ui.goal = _label(hbox, 16, UI.RED, true)

	# top right: the level counter and the buttons that work anywhere
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 10)
	tr.position = Vector2(860, 16)
	tr.size = Vector2(404, 40)
	tr.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(tr)
	var lvbox := PanelContainer.new()
	lvbox.add_theme_stylebox_override("panel", UI.card(UI.PAPER, Vector4(10, 6, 10, 6)))
	tr.add_child(lvbox)
	_ui.level = _label(lvbox, 16, UI.INK_SOFT)
	_ui.reset = _button(tr, "Reset  R", _reset)
	_button(tr, "Notes  N", _toggle_journal)

	# under them: what the last try did, the hint, why a throw was refused (long texts wrap here)
	_ui.status = _card(root, Vector2(824, 68), 440)
	_ui.result = _label(_ui.status.get_child(0), 16, UI.RED, true)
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
	_ui.launch = _button(trow, "Throw  E", _try_launch)
	_ui.launch.theme_type_variation = "MainButton"
	_ui.launch.custom_minimum_size = Vector2(150, 0)
	_ui.launch.add_theme_font_size_override("font_size", 24)

	# bottom left, while the tray is down: the keys, as key caps
	_ui.keys = HBoxContainer.new()
	_ui.keys.add_theme_constant_override("separation", 6)
	_ui.keys.position = Vector2(16, 676)
	root.add_child(_ui.keys)
	for part in [["left"], ["right"], " walk    ", ["up"], ["Space"], " jump    ", ["up"], " at an edge: climb    ", ["E"]]:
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
	for part in [["A"], ["D"], " steer    ", ["Space"], " cut engine"]:
		if part is Array:
			_ui.flight_keys.add_child(UI.keycap(part[0]))
		else:
			_label(_ui.flight_keys, 16, UI.PAPER_LIGHT).text = UI.tx(part)

	# the note that a solved level gives: an old sheet taped over the field
	_ui.note_layer = _overlay(root, "scrap")
	var nbox: VBoxContainer = _ui.note_layer.get_meta("box")
	_ui.note_title = _label(nbox, 24, UI.RED)
	_ui.note_text = _label(nbox, 20, UI.INK, true)
	_ui.note_next = _button(nbox, "Next", _on_note_next)
	_ui.note_next.size_flags_horizontal = Control.SIZE_SHRINK_END

	# the journal: every note found so far, on a notebook page
	_ui.journal = _overlay(root, "page")
	var jbox: VBoxContainer = _ui.journal.get_meta("box")
	_label(jbox, 32, UI.INK).text = "Notes"
	_ui.journal_text = _label(jbox, 16, UI.TEXT, true)
	var close := _button(jbox, "Close  N", _toggle_journal)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END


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
	_ui.head.visible = not in_ship
	_ui.flight_keys.visible = in_ship and state == State.RUNNING
	var up: bool = (state == State.EDIT or state == State.RESULT) and hero.visible and hero.mode != "auto" \
		and _at_throw_spot() and not _ui.journal.visible
	if not hero.visible:
		up = not in_ship and (state == State.EDIT or state == State.RESULT)
	var target := TRAY_UP if up else TRAY_DOWN
	var y: float = _ui.tray.position.y
	if y != target:
		_ui.tray.position.y = move_toward(y, target, 900.0 * delta)
	_ui.keys.visible = not up and state != State.NOTE and not level_finished and not in_ship
	_ui.status.visible = _ui.result.text != ""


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
	_show_value(r)
	if sim is Rocket:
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
	if j.visible:
		j.visible = false
		return
	var lines: Array = []
	for i in progress.notes.size():
		lines.append("%d. %s" % [i + 1, progress.notes[i]])
	_ui.journal_text.text = UI.tx("\n\n".join(lines) if not lines.is_empty() else "Nothing yet.")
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
		var legacy_ids := {5: "resistance_04", 6: "gravity_06"}
		var saved := _level_index(String(data.get("reached_id", legacy_ids.get(slot, ""))))
		progress.reached = saved if saved >= 0 else clampi(slot, 0, maxi(levels.size() - 1, 0))
		progress.notes = data.get("notes", [])


func _save_progress() -> void:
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
