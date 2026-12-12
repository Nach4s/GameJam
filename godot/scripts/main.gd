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
	"wall": "It hit the wall.",
	"short": "Too short.",
	"long": "Too far.",
	"timeout": "Nothing happened.",
}

enum State { EDIT, RUNNING, RESULT, WON, NOTE, SOLVED }   # WON: the pause before the note; SOLVED: the way on is open

var levels: Array = []
var index := 0
var state := State.EDIT
var params := {}                    # id -> value the player has set
var sim = null                      # the sim being shown (preview or run)
var fails := 0
var progress := {"reached": 0, "notes": []}

var view: Node2D
var hero = null                     # the thrower (scripts/hero.gd); shown when the sim has feet()
var shown_h := NAN                  # the ledge height as shown, metres: eases to the param
var shown_wall := NAN               # the wall height as shown, metres: sinks once the level is solved; NAN = the level's
var _held := {}                     # movement keys held down
var _pressed := {}                  # movement keys pressed since the last frame
var _acc := 0.0
var _ui := {}                       # named controls
var _rows: Array = []               # [{ id, slider, value_label }]
var save_path := SAVE_PATH
var _layer: CanvasLayer             # the interface
var _loc_label: Label
var _loc_tween: Tween
var bg_override := ""                # --bg=<location>: every level shows that location (to look at backdrops)
var _fill_sky: ColorRect            # the window round the 16:9 frame (aspect "expand"): the sky above the walking line,
var _fill_desk: ColorRect           # the desk below it, so a window of another shape shows no black bars


func _ready() -> void:
	levels = LevelData.load_all()
	var problems := 0
	for lv in levels:
		for e in LevelData.validate(lv):
			push_warning(e)
			problems += 1
	if problems > 0:
		push_warning("levels: %d problem(s), run tools/test_levels.gd" % problems)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			save_path = a.substr(7)
		elif a.begins_with("--bg="):
			bg_override = a.substr(5)          # try a location on every level:  -- --bg=freightyard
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
	if get_tree().current_scene == self:     # the game itself (not a test script): full screen, F11 for a window
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if levels.is_empty():
		_ui.title.text = UI.tx("No levels in res://levels")
		return
	_open_level(clampi(int(progress.reached), 0, levels.size() - 1))


# ---------------------------------------------------------------- levels and runs

func _open_level(i: int) -> void:
	index = i
	var lv: Dictionary = levels[index]
	fails = 0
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
	_ui.level.text = UI.tx("Page %d of %d" % [index + 1, levels.size()])
	_fill_rows(lv)
	hero.mu = float(lv.get("shoe_mu", Hero.SHOE_MU))   # the floor's grip for this page: ice 0.1, rubber 1.0
	_set_state(State.EDIT)
	_preview()
	if hero.visible:
		# in from the page edge along the desk: up to the stack (the player climbs it), or to the throw spot without one
		var to: float = sim.feet().x
		if sim.feet().y > 0.0:
			to = sim.ledge_end() - SimBase.STACK_W - hero.HALF_W - 0.05
		hero.walk_to(to, view.left_m() - 0.6)
		_place_hero(true)


func _preview() -> void:
	sim = LevelData.make_sim(levels[index])
	sim.setup(levels[index], params)
	_apply_location(bg_override if bg_override != "" else String(levels[index].get("background", DEFAULT_BG)))
	view.show_sim(sim, false)
	hero.visible = sim.has_method("feet")
	view.hide_body = hero.visible          # the body is still in his hand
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
	if impact <= Hero.HARD_LANDING or not _wet:
		return
	Fx.spawn(view, "soft-landing", view.m2p_exact(Vector2(hero.x_m, hero.y_m)))


func _place_hero(teleport := false) -> void:
	hero.position = view.m2p_exact(Vector2(hero.x_m, hero.y_m))
	if teleport:
		hero.reset_physics_interpolation()


func _update_solids() -> void:
	hero.solids = sim.solids(shown_h, shown_wall, state == State.SOLVED) if sim.has_method("solids") else []


## E / Enter / the button: a throw, only from the throw spot (on the stack of books)
func _try_launch() -> void:
	if state != State.EDIT and state != State.RESULT:
		return
	if hero.visible and not _at_throw_spot():
		_ui.result.text = UI.tx("You can only throw from the stack of books. Walk up to it and hold Up to climb it.")
		_ui.result.add_theme_color_override("font_color", UI.INK)
		return
	_launch()


func _at_throw_spot() -> bool:
	if hero.mode == "auto":
		return true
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
	if not hero.visible:
		Sfx.play("launch")                 # with the hero, his press plays it
	view.show_sim(sim, true)
	if hero.visible:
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
	_fill_desk.color = WorldView.DESK_EDGE if view.desk_drawn else _ground_fill
	_tray_tick(delta)
	if state != State.RUNNING:
		return
	if hero.visible and not hero.released():
		return                              # the wind-up: the body leaves the hand on the release frame
	view.hide_body = false
	_acc += delta * PLAY_SPEED
	while _acc >= SimBase.DT and not sim.done:
		sim.step()
		_acc -= SimBase.DT
	if not sim.done and sim.t >= SimBase.MAX_TIME:
		sim.finish(false, "timeout")
	view.queue_redraw()
	if sim.done:
		_on_run_end(sim.outcome)


func _on_run_end(outcome: Dictionary) -> void:
	var lv: Dictionary = levels[index]
	if sim.has_method("ghost"):
		view.ghost = sim.ghost()
	# where the paper ended: a burst of light on the goal, a puff where it came down short
	if "pos" in sim:
		Fx.spawn(view, "collect-burst" if outcome.get("win", false) else "poof", view.m2p(sim.pos))
	if outcome.get("win", false):
		_ui.result.text = UI.tx(String(lv.get("win_text", "Done!")))
		_ui.result.add_theme_color_override("font_color", UI.GREEN)
		var note := String(lv.get("note", ""))
		if not progress.notes.has(note):
			progress.notes.append(note)
		progress.reached = maxi(int(progress.reached), mini(index + 1, levels.size() - 1))
		_save_progress()
		_set_state(State.WON)
		Sfx.play("win")
		await get_tree().create_timer(0.8).timeout
		_show_note(note)
		return
	fails += 1
	var code := String(outcome.get("code", ""))
	var msgs: Dictionary = lv.get("fail", {})
	var text := String(msgs.get(code, DEFAULT_FAIL.get(code, "Not this time.")))
	if fails >= HINT_AFTER and lv.has("hint"):
		text += "\nHint: " + String(lv["hint"])
	_ui.result.text = UI.tx(text)
	_ui.result.add_theme_color_override("font_color", UI.RED)
	_set_state(State.RESULT)
	Sfx.play("fail")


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
		Sfx.play("wall")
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
	var th: float = sim.feet().y
	if shown_h != th:
		shown_h = move_toward(shown_h, th, STACK_SPEED * delta)
		view.ledge_h = shown_h
		view.queue_redraw()
	var w: Dictionary = sim.world.get("wall", {}) if "world" in sim else {}
	if state == State.SOLVED and not w.is_empty():
		if is_nan(shown_wall):
			shown_wall = float(w.h)
		if shown_wall != OPEN_WALL_H:
			shown_wall = move_toward(shown_wall, minf(OPEN_WALL_H, float(w.h)), WALL_SINK * delta)
			view.wall_h = shown_wall
			view.queue_redraw()
	_update_solids()
	hero.min_x = view.left_m() + 0.25
	hero.max_x = INF if state == State.SOLVED else view.right_m() - 0.25
	hero.tick(delta, _ctl() if _can_move() else {})
	_pressed.clear()
	_place_hero()
	if state == State.SOLVED and hero.x_m - hero.HALF_W > view.right_m():
		_next_level()


func _can_move() -> bool:
	return (state == State.EDIT or state == State.RESULT or state == State.SOLVED) and not _ui.journal.visible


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
	_ui.reset.disabled = not editing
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
			elif code != KEY_SPACE and not journal_open:
				_try_launch()
		KEY_R:
			if not journal_open:
				_reset()
		KEY_N:
			_toggle_journal()
		KEY_B:
			_cycle_location()
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- UI (built in code: no scene to keep in sync)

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

	# top left: the page's heading, a paper card over the sky of the field
	var head := _card(root, Vector2(16, 14), 560)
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
	for part in [["left"], ["right"], " walk    ", ["up"], ["Space"], " jump    ", ["up"], " at an edge: climb    ", ["E"], " throw (from the books)"]:
		if part is Array:
			_ui.keys.add_child(UI.keycap(part[0]))
		else:
			var l := _label(_ui.keys, 16, UI.PAPER_LIGHT)
			l.text = UI.tx(part)
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
			l.add_theme_constant_override("shadow_offset_x", 2)
			l.add_theme_constant_override("shadow_offset_y", 2)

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
	var up: bool = (state == State.EDIT or state == State.RESULT) and hero.visible and hero.mode != "auto" \
		and _at_throw_spot() and not _ui.journal.visible
	if not hero.visible:
		up = state == State.EDIT or state == State.RESULT
	var target := TRAY_UP if up else TRAY_DOWN
	var y: float = _ui.tray.position.y
	if y != target:
		_ui.tray.position.y = move_toward(y, target, 900.0 * delta)
	_ui.keys.visible = not up and state != State.NOTE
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
	Sfx.play("tick")
	_show_value(r)
	if state == State.RESULT:
		_set_state(State.EDIT)
	if state == State.EDIT:
		_preview()


func _show_value(r: Dictionary) -> void:
	var v: float = r.slider.value
	r.value_label.text = UI.tx(_fmt(v, r.step) + " " + r.unit)


func _fmt(v: float, st: float) -> String:
	var decimals := 0 if st >= 1.0 else (1 if st >= 0.1 else 2)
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
		progress.reached = int(data.get("reached", 0))
		progress.notes = data.get("notes", [])


func _save_progress() -> void:
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(progress))
	f.close()
	# write then swap: a crash while writing never leaves half a save
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	DirAccess.rename_absolute(tmp, save_path)
