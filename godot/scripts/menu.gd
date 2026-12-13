extends Control
## The title screen and the pause menu, laid over the live field like the HUD: no cards, light text with a hard
## shadow on a dark wash that fades to the right, so the location stays in view. Items are quiet text: the arrows or
## the mouse pick one, Enter, Space or a click takes it, Esc goes back. Settings: three volumes and full screen,
## kept in user://settings.cfg and applied at start.

signal closed(from_title: bool)          # the player went (back) to the game

const UI := preload("res://scripts/ui_theme.gd")
const SETTINGS_PATH := "user://settings.cfg"
const TEXT := Color("f4ecd8")
const SOFT := Color("b8b0a0")
const GOLD := Color("f6d27a")
const DIM := Color(0.02, 0.02, 0.04)
const STEPS := 10                         # a volume is 0..10 steps

var mode := "title"                       # title | pause
var page := "main"                        # main | settings
var play_text := "Играть"                   # "Continue" once there is progress
var settings := {"music": 10, "ambience": 10, "sounds": 10, "fullscreen": true}   # 10 = the mix as tuned

var _items: Array = []                    # [{ text, kind: action|volume|toggle, key, act }]
var _sel := 0
var _rows: Array = []                     # the row controls, one per item
var _list: VBoxContainer
var _heading: Label
var _tag: Label
var _footer: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP     # the field under it takes no clicks while it is open
	visible = false
	var wash := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(DIM, 0.88), Color(DIM, 0.6), Color(DIM, 0.12)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 4
	wash.texture = gt
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.size = Vector2(1280, 720)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	_heading = _text(self, 64, TEXT)
	_heading.position = Vector2(96, 132)
	_tag = _text(self, 20, GOLD)
	_tag.position = Vector2(100, 214)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.position = Vector2(100, 300)
	add_child(_list)
	_footer = _text(self, 16, SOFT)
	_footer.position = Vector2(100, 668)
	_footer.text = UI.tx("Вверх / Вниз  выбор      Enter  выбрать      Esc  назад")


## open on the title screen or as the pause menu
func open(m: String, play_label := "Играть") -> void:
	mode = m
	play_text = play_label
	visible = true
	_show_page("main")


func _show_page(p: String) -> void:
	page = p
	_items.clear()
	if page == "settings":
		_heading.text = UI.tx("Настройки")
		_tag.text = ""
		_items = [
			{"text": "Музыка", "kind": "volume", "key": "music"},
			{"text": "Атмосфера", "kind": "volume", "key": "ambience"},
			{"text": "Звуки", "kind": "volume", "key": "sounds"},
			{"text": "Полный экран", "kind": "toggle", "key": "fullscreen"},
			{"text": "Назад", "kind": "action", "act": func(): _show_page("main")},
		]
	else:
		_heading.text = UI.tx("THE CONSTANT" if mode == "title" else "Пауза")
		_tag.text = UI.tx("Следуй за вектором." if mode == "title" else "")
		_items = [
			{"text": play_text if mode == "title" else "Продолжить", "kind": "action", "act": _close},
			{"text": "Настройки", "kind": "action", "act": func(): _show_page("settings")},
			{"text": "Выход", "kind": "action", "act": func(): get_tree().quit()},
		]
	_build_rows()
	_select(0)


func _build_rows() -> void:
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	for i in _items.size():
		var it: Dictionary = _items[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_entered.connect(_select.bind(i))
		row.gui_input.connect(_on_row_input.bind(i))
		_list.add_child(row)
		var mark := _text(row, 24, GOLD)
		mark.text = ">"
		mark.custom_minimum_size.x = 18
		var name := _text(row, 24, TEXT)
		name.text = UI.tx(String(it.text))
		if it.kind != "action":
			name.custom_minimum_size.x = 272   # 16 px a letter: "Полный экран" + a gap
		var value: Control = null
		if it.kind == "volume":
			value = Bar.new()
			value.custom_minimum_size = Vector2(STEPS * 16, 28)
			value.mouse_filter = Control.MOUSE_FILTER_PASS
			row.add_child(value)
		elif it.kind == "toggle":
			value = _text(row, 24, GOLD)
		_rows.append({"row": row, "mark": mark, "name": name, "value": value})
	_refresh()


func _refresh() -> void:
	for i in _rows.size():
		var r: Dictionary = _rows[i]
		var it: Dictionary = _items[i]
		var on := i == _sel
		r.mark.modulate.a = 1.0 if on else 0.0
		r.name.add_theme_color_override("font_color", GOLD if on else TEXT)
		if it.kind == "volume":
			r.value.level = int(settings[it.key])
			r.value.lit = on
			r.value.queue_redraw()
		elif it.kind == "toggle":
			r.value.text = UI.tx("Вкл" if settings[it.key] else "Выкл")


func _select(i: int) -> void:
	if i != _sel and visible:
		Sfx.play("tick")
	_sel = clampi(i, 0, _items.size() - 1)
	_refresh()


func _take() -> void:
	var it: Dictionary = _items[_sel]
	Sfx.play("click")
	if it.kind == "action":
		it.act.call()
	elif it.kind == "toggle":
		_change(1)
	elif it.kind == "volume":
		_change(1 if int(settings[it.key]) < STEPS else -STEPS)


func _change(d: int) -> void:
	var it: Dictionary = _items[_sel]
	if it.kind == "volume":
		settings[it.key] = clampi(int(settings[it.key]) + d, 0, STEPS)
		Sfx.play("tick")
	elif it.kind == "toggle":
		settings[it.key] = not settings[it.key]
	else:
		return
	apply_settings()
	save_settings()
	_refresh()


func _close() -> void:
	visible = false
	closed.emit(mode == "title")


func _on_row_input(e: InputEvent, i: int) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	_select(i)
	var it: Dictionary = _items[i]
	var r: Dictionary = _rows[i]
	if it.kind == "volume":
		# a click on the bar sets the level under the pointer; on the name it steps up
		var bar: Control = r.value
		var x: float = bar.get_local_mouse_position().x
		if x >= 0.0:
			settings[it.key] = clampi(int(ceil(x / 16.0)), 0, STEPS)
			Sfx.play("tick")
			apply_settings()
			save_settings()
			_refresh()
			return
	_take()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	match code:
		KEY_UP, KEY_W:
			_select((_sel - 1 + _items.size()) % _items.size())
		KEY_DOWN, KEY_S:
			_select((_sel + 1) % _items.size())
		KEY_LEFT, KEY_A:
			_change(-1)
		KEY_RIGHT, KEY_D:
			_change(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			if not key.echo:
				_take()
		KEY_ESCAPE:
			if key.echo:
				pass
			elif page == "settings":
				Sfx.play("click")
				_show_page("main")
			elif mode == "pause":
				Sfx.play("click")
				_close()
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- settings (user://, survive a restart)

func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings:
			settings[k] = cf.get_value("settings", k, settings[k])
	apply_settings()


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_PATH)


func apply_settings() -> void:
	Sfx.set_volume("Музыка", float(settings.music) / STEPS)
	Sfx.set_volume("Атмосфера", float(settings.ambience) / STEPS)
	Sfx.set_volume("SFX", float(settings.sounds) / STEPS)
	Sfx.set_volume("UI", float(settings.sounds) / STEPS)
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if bool(settings.fullscreen) != full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func _text(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", UI.font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## a volume as ten pixel blocks: lit ones gold (light text when the row is not picked), the rest a dark outline
class Bar extends Control:
	var level := 8
	var lit := false

	func _draw() -> void:
		var h := 16.0
		var y := (size.y - h) * 0.5
		for i in STEPS:
			var r := Rect2(i * 16.0, y, 12.0, h)
			draw_rect(Rect2(r.position + Vector2(2, 2), r.size), Color(0, 0, 0, 0.7))   # the hard shadow
			if i < level:
				draw_rect(r, GOLD if lit else TEXT)
			else:
				draw_rect(r, Color(0.08, 0.08, 0.1, 0.8))
				draw_rect(r, SOFT if lit else Color(SOFT, 0.5), false, 2.0)
