extends Node2D
## The core loop: a level is one obstacle with five parameters. The player sets them, presses Launch, watches
## the run, and either reaches the goal (a note about the hero's past, then the next level) or sees why not
## (a hint; the path stays as a ghost for the next try).
##
## Everything a level holds is data (levels/*.json, format in levels/README.md). Keys: Space = launch,
## R = back to the start values, N = the notes found so far.

const LevelData := preload("res://scripts/level_data.gd")
const WorldView := preload("res://scripts/world_view.gd")
const SimBase := preload("res://scripts/sims/sim_base.gd")
const Hero := preload("res://scripts/hero.gd")

const SAVE_PATH := "user://progress.json"   # players; a test run passes  -- --save=<path>  to keep it elsewhere
const PLAY_SPEED := 1.0              # sim seconds per real second while a run plays
const HINT_AFTER := 3                # failed tries before the level's hint shows
const STACK_SPEED := 4.0             # m/s: how fast the ledge (and the hero on it) eases to a new height
const EXIT_PACE := 1.6               # the walk out after a note: x the walk speed and its frame rate

const DEFAULT_FAIL := {
	"wall": "Удар о стену.",
	"short": "Недолёт.",
	"long": "Перелёт.",
	"timeout": "Ничего не произошло.",
}

enum State { EDIT, RUNNING, RESULT, WON, NOTE, EXIT }   # WON: the pause before the note; EXIT: the hero walks off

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
var hero_y := 0.0                   # the hero's feet height, metres (the ledge, or the ground after he drops)
var _fall_v := 0.0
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
	hero_y = shown_h


func _place_hero() -> void:
	hero.position = view.m2p(Vector2(hero.x_m, hero_y))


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


func _process(delta: float) -> void:
	if hero.visible:
		_hero_tick(delta)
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
		_ui.result.add_theme_color_override("font_color", Color("9fe0a0"))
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
	_ui.result.add_theme_color_override("font_color", Color("f0a080"))
	_set_state(State.RESULT)


func _show_note(note: String) -> void:
	_set_state(State.NOTE)
	_ui.note_title.text = "Заметка %d" % (progress.notes.find(note) + 1)
	_ui.note_text.text = note
	_ui.note_next.text = "Дальше" if index + 1 < levels.size() else "Конец демо"
	_ui.note_layer.visible = true


func _on_note_next() -> void:
	_ui.note_layer.visible = false
	if hero.visible:
		# he walks to the end of the ledge, drops to the ground and goes off the right edge of the page
		_set_state(State.EXIT)
		_fall_v = 0.0
		hero.pace = EXIT_PACE
		hero.speed_scale = EXIT_PACE
		hero.walk_to(view.right_m() + 0.6)
		return
	_next_level()


func _next_level() -> void:
	hero.pace = 1.0
	hero.speed_scale = 1.0
	if index + 1 < levels.size():
		_open_level(index + 1)
	else:
		_set_state(State.RESULT)


## the hero each frame: the ledge eases to its height with him on it; on EXIT he walks off and drops
func _hero_tick(delta: float) -> void:
	if state == State.EXIT:
		hero.tick(delta)
		if hero_y > 0.0 and hero.x_m > sim.ledge_end() + 0.15:
			_fall_v += 9.8 * delta
			hero_y = maxf(0.0, hero_y - _fall_v * delta)
		_place_hero()
		if not hero.is_walking():
			_next_level()
		return
	var moved: bool = hero.tick(delta)
	var th: float = sim.feet().y
	if shown_h != th:
		shown_h = move_toward(shown_h, th, STACK_SPEED * delta)
		view.ledge_h = shown_h
		hero_y = shown_h
		view.queue_redraw()
		moved = true
	if moved:
		_place_hero()


func _skip_exit() -> void:
	hero.arrive()
	_next_level()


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

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var journal_open: bool = _ui.journal.visible
	match key.keycode:
		KEY_SPACE, KEY_ENTER:
			if state == State.NOTE:
				_on_note_next()
			elif state == State.EXIT and not journal_open:
				_skip_exit()             # no waiting for the walk off
			elif not journal_open:
				_launch()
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
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(860, 20)
	panel.size = Vector2(400, 680)
	layer.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	_ui.section = _label(box, 13, Color("8a93a8"))
	_ui.title = _label(box, 22, Color("f2e6c9"))
	_ui.intro = _label(box, 14, Color("c8cdd8"), true)
	_ui.goal = _label(box, 15, Color("d8b36a"), true)
	box.add_child(HSeparator.new())
	_ui.rows = VBoxContainer.new()
	_ui.rows.add_theme_constant_override("separation", 6)
	box.add_child(_ui.rows)
	box.add_child(HSeparator.new())

	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	_ui.launch = _button(buttons, "Запуск  [Пробел]", _launch)
	_ui.reset = _button(buttons, "Сброс  [R]", _reset)
	# result and hint take the free height and scroll, so a long hint never stretches the panel
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_ui.result = _label(scroll, 15, Color("f0a080"), true)
	_ui.result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var foot := HBoxContainer.new()
	box.add_child(foot)
	_ui.level = _label(foot, 13, Color("8a93a8"))
	_ui.level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(foot, "Заметки  [N]", _toggle_journal)

	# the note that a solved level gives
	_ui.note_layer = _overlay(layer)
	var nbox: VBoxContainer = _ui.note_layer.get_meta("box")
	_ui.note_title = _label(nbox, 20, Color("d8b36a"))
	_ui.note_text = _label(nbox, 17, Color("f2e6c9"), true)
	_ui.note_next = _button(nbox, "Дальше", _on_note_next)

	# the journal: every note found so far
	_ui.journal = _overlay(layer)
	var jbox: VBoxContainer = _ui.journal.get_meta("box")
	_label(jbox, 20, Color("d8b36a")).text = "Заметки"
	_ui.journal_text = _label(jbox, 15, Color("f2e6c9"), true)
	_button(jbox, "Закрыть  [N]", _toggle_journal)


func _overlay(layer: CanvasLayer) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.size = Vector2(1280, 720)
	dim.visible = false
	layer.add_child(dim)
	var card := PanelContainer.new()
	card.position = Vector2(340, 180)
	card.custom_minimum_size = Vector2(600, 0)
	dim.add_child(card)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 24)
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
		var name_label := _label(top, 14, Color("c8cdd8") if not locked else Color("6f7686"))
		name_label.text = String(pr["name"]) + ("  [заперто]" if locked else "")
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value_label := _label(top, 14, Color("f2e6c9"))
		var slider := HSlider.new()
		slider.min_value = float(pr["min"])
		slider.max_value = float(pr["max"])
		slider.step = float(pr["step"])
		slider.value = float(pr["start"])
		slider.editable = not locked
		slider.focus_mode = Control.FOCUS_ALL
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
		l.custom_minimum_size.x = 360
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
