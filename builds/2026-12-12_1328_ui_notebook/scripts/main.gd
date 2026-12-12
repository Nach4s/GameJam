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
const LevelData := preload("res://scripts/level_data.gd")
const WorldView := preload("res://scripts/world_view.gd")
const SimBase := preload("res://scripts/sims/sim_base.gd")
const Hero := preload("res://scripts/hero.gd")

const SAVE_PATH := "user://progress.json"   # players; a test run passes  -- --save=<path>  to keep it elsewhere
const PLAY_SPEED := 1.0              # sim seconds per real second while a run plays
const HINT_AFTER := 3                # failed tries before the level's hint shows
const STACK_SPEED := 4.0             # m/s: how fast the ledge (and the hero on it) eases to a new height
const OPEN_WALL_H := 2.0             # m: the ruler sinks to this once the level is solved, so he can climb it
const WALL_SINK := 1.5               # m/s
const MOVE_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S, KEY_SPACE]

const DEFAULT_FAIL := {
	"wall": "Удар о стену.",
	"short": "Недолёт.",
	"long": "Перелёт.",
	"timeout": "Ничего не произошло.",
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
	_load_progress()
	# the field: a small art-px viewport shown x2 with nearest filtering, so the art stays on its grid
	var box := SubViewportContainer.new()
	box.position = Vector2(20, 20)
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
	_build_ui()
	if levels.is_empty():
		_ui.title.text = "Нет уровней в res://levels"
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
	_ui.section.text = String(lv.get("section", ""))
	_ui.title.text = String(lv.get("title", ""))
	_ui.intro.text = String(lv.get("intro", ""))
	_ui.goal.text = "Цель: " + String(lv.get("goal", ""))
	_ui.result.text = ""
	_ui.level.text = "Уровень %d из %d" % [index + 1, levels.size()]
	_fill_rows(lv)
	_set_state(State.EDIT)
	_preview()
	if hero.visible:
		hero.walk_to(sim.feet().x, view.left_m() - 0.6)   # in from the page edge
		_place_hero()


func _preview() -> void:
	sim = LevelData.make_sim(levels[index])
	sim.setup(levels[index], params)
	view.show_sim(sim, false)
	hero.visible = sim.has_method("feet")
	view.hide_body = hero.visible          # the body is still in his hand
	if hero.visible:
		hero.target_m = sim.feet().x
		if is_nan(shown_h):
			_snap_ledge()
		_place_hero()


func _snap_ledge() -> void:
	shown_h = sim.feet().y
	view.ledge_h = shown_h
	_update_solids()


func _place_hero() -> void:
	hero.position = view.m2p(Vector2(hero.x_m, hero.y_m))


func _update_solids() -> void:
	hero.solids = sim.solids(shown_h, shown_wall, state == State.SOLVED) if sim.has_method("solids") else []


## E / Enter / the button: a throw, only from the throw spot (on the stack of books)
func _try_launch() -> void:
	if state != State.EDIT and state != State.RESULT:
		return
	if hero.visible and not _at_throw_spot():
		_ui.result.text = "Бросать можно только со стопки книг. Залезь на неё: подойди к её краю и держи ↑."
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
	view.show_sim(sim, true)
	if hero.visible:
		_snap_ledge()
		hero.throw()
		view.hide_body = true
		_place_hero()


func _physics_process(delta: float) -> void:
	if hero.visible:
		_hero_tick(delta)              # the hero runs on the fixed tick: his jump windows count ticks


func _process(delta: float) -> void:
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
	if outcome.get("win", false):
		_ui.result.text = String(lv.get("win_text", "Получилось!"))
		_ui.result.add_theme_color_override("font_color", UI.GREEN)
		var note := String(lv.get("note", ""))
		if not progress.notes.has(note):
			progress.notes.append(note)
		progress.reached = maxi(int(progress.reached), mini(index + 1, levels.size() - 1))
		_save_progress()
		_set_state(State.WON)
		await get_tree().create_timer(0.8).timeout
		_show_note(note)
		return
	fails += 1
	var code := String(outcome.get("code", ""))
	var msgs: Dictionary = lv.get("fail", {})
	var text := String(msgs.get(code, DEFAULT_FAIL.get(code, "Не вышло.")))
	if fails >= HINT_AFTER and lv.has("hint"):
		text += "\nПодсказка: " + String(lv["hint"])
	_ui.result.text = text
	_ui.result.add_theme_color_override("font_color", UI.RED)
	_set_state(State.RESULT)


func _show_note(note: String) -> void:
	_set_state(State.NOTE)
	_ui.note_title.text = "Заметка %d" % (progress.notes.find(note) + 1)
	_ui.note_text.text = note
	_ui.note_next.text = "Дальше" if index + 1 < levels.size() else "Конец демо"
	_ui.note_layer.visible = true


func _on_note_next() -> void:
	_ui.note_layer.visible = false
	_pressed.clear()
	if hero.visible:
		# the way on opens: the ruler sinks, and the player takes him over it and off the right edge of the page
		_set_state(State.SOLVED)
		_ui.result.text = "Путь открыт: линейка опустилась. Перелезь через неё и иди направо →"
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

func _build_ui() -> void:
	RenderingServer.set_default_clear_color(UI.COVER)
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.theme = UI.make()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(1280, 720)
	layer.add_child(root)

	# the right page: a notebook sheet beside the textbook's page
	var page := Paper.new()
	page.position = Vector2(852, 12)
	page.size = Vector2(416, 696)
	root.add_child(page)
	var margin := MarginContainer.new()
	margin.position = page.position
	margin.size = page.size
	margin.add_theme_constant_override("margin_left", 54)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	root.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	_ui.section = _label(box, 13, UI.INK_SOFT)
	_ui.title = _label(box, 24, UI.INK)
	_ui.intro = _label(box, 14, UI.TEXT, true)
	_ui.goal = _label(box, 15, UI.RED, true)
	box.add_child(HSeparator.new())
	_ui.rows = VBoxContainer.new()
	_ui.rows.add_theme_constant_override("separation", 6)
	box.add_child(_ui.rows)
	box.add_child(HSeparator.new())

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	_ui.launch = _button(buttons, "Бросок  [E]", _try_launch)
	_ui.launch.theme_type_variation = "MainButton"
	_ui.reset = _button(buttons, "Сброс  [R]", _reset)
	_ui.keys = _label(box, 13, UI.INK_SOFT, true)
	_ui.keys.text = "← → ходить · ↑/Пробел — прыжок · E — бросок
↑ у края книг или линейки — лезть, ↓ — вниз"
	# result and hint take the free height and scroll, so a long hint never stretches the page
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_ui.result = _label(scroll, 15, UI.RED, true)
	_ui.result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var foot := HBoxContainer.new()
	box.add_child(foot)
	_ui.level = _label(foot, 13, UI.INK_SOFT)
	_ui.level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ui.level.size_flags_vertical = Control.SIZE_SHRINK_END
	_button(foot, "Заметки  [N]", _toggle_journal)

	# the note that a solved level gives: an old sheet taped over the page
	_ui.note_layer = _overlay(root, "scrap")
	var nbox: VBoxContainer = _ui.note_layer.get_meta("box")
	_ui.note_title = _label(nbox, 20, UI.RED)
	_ui.note_text = _label(nbox, 17, UI.INK, true)
	_ui.note_next = _button(nbox, "Дальше  [Пробел]", _on_note_next)
	_ui.note_next.size_flags_horizontal = Control.SIZE_SHRINK_END

	# the journal: every note found so far, on a notebook page
	_ui.journal = _overlay(root, "page")
	var jbox: VBoxContainer = _ui.journal.get_meta("box")
	_label(jbox, 22, UI.INK).text = "Заметки"
	_ui.journal_text = _label(jbox, 15, UI.TEXT, true)
	var close := _button(jbox, "Закрыть  [N]", _toggle_journal)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END


func _overlay(root: Control, kind: String) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.05, 0.04, 0.62)
	dim.size = Vector2(1280, 720)
	dim.visible = false
	root.add_child(dim)
	var card := PanelContainer.new()
	card.position = Vector2(340, 170)
	card.custom_minimum_size = Vector2(600, 0)
	dim.add_child(card)
	var sheet := Paper.new()
	sheet.kind = kind
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(sheet)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 58 if kind == "page" else 30)
	m.add_theme_constant_override("margin_right", 30)
	m.add_theme_constant_override("margin_top", 26)
	m.add_theme_constant_override("margin_bottom", 24)
	card.add_child(m)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 14)
	m.add_child(b)
	dim.set_meta("box", b)
	return dim


func _fill_rows(lv: Dictionary) -> void:
	for c in _ui.rows.get_children():
		c.queue_free()
	_rows.clear()
	for pr in lv.get("params", []):
		var row := VBoxContainer.new()
		_ui.rows.add_child(row)
		var top := HBoxContainer.new()
		row.add_child(top)
		var locked := bool(pr.get("locked", false))
		var name_label := _label(top, 14, UI.INK if not locked else UI.INK_FAINT)
		name_label.text = String(pr["name"]) + ("  [заперто]" if locked else "")
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value_label := _label(top, 14, UI.INK if not locked else UI.INK_FAINT)
		var slider := HSlider.new()
		slider.min_value = float(pr["min"])
		slider.max_value = float(pr["max"])
		slider.step = float(pr["step"])
		slider.value = float(pr["start"])
		slider.editable = not locked
		slider.focus_mode = Control.FOCUS_NONE   # the arrow keys walk the hero
		var steps := int(round((slider.max_value - slider.min_value) / slider.step))
		slider.tick_count = steps + 1 if steps <= 12 else 11   # the ruler's marks
		slider.ticks_on_borders = true
		row.add_child(slider)
		var r := {"id": String(pr["id"]), "slider": slider, "value_label": value_label, "locked": locked,
			"unit": String(pr.get("unit", "")), "step": float(pr["step"])}
		_rows.append(r)
		_show_value(r)
		slider.value_changed.connect(_on_slider.bind(r))


func _on_slider(v: float, r: Dictionary) -> void:
	params[r.id] = v
	_show_value(r)
	if state == State.RESULT:
		_set_state(State.EDIT)
	if state == State.EDIT:
		_preview()


func _show_value(r: Dictionary) -> void:
	var v: float = r.slider.value
	var decimals := 0 if r.step >= 1.0 else (1 if r.step >= 0.1 else 2)
	r.value_label.text = ("%." + str(decimals) + "f %s") % [v, r.unit]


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
	_ui.journal_text.text = "\n\n".join(lines) if not lines.is_empty() else "Пока ничего."
	j.visible = true


func _label(parent: Node, size: int, color: Color, wrap := false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 330
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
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
