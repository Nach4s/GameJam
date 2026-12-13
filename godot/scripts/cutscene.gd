extends CanvasLayer
## A cutscene as a comic: panels come in one after another, a few to a page, each a picture with a short caption
## under it that types itself out. Space, Enter or a click: the next panel (the first press finishes the one coming
## in). Esc: skip the lot. Over everything, the whole window dark; the game behind waits (main.gd checks _cutscene).
##
## Data: cutscenes/<id>.json, format in cutscenes/README.md. Pictures: art/cutscenes/<id>/<image>, shown at the
## largest whole scale that fits their slot, nearest filtering. A picture not drawn yet shows as a dark placeholder
## frame with the panel number and the file it waits for, so the flow can be seen before the art exists.
##
##   var c := Cutscene.new(); add_child(c); c.finished.connect(...); c.play(["intro"])

signal finished

const UI := preload("res://scripts/ui_theme.gd")
const DIR := "res://cutscenes"
const ART_DIR := "res://art/cutscenes"

# the HUD's colours (main.gd HUD_TEXT, HUD_SOFT, HUD_GOAL)
const TEXT := Color("f4ecd8")
const SOFT := Color("b8b0a0")
const GOLD := Color("f6d27a")
const BACK := Color(0.02, 0.03, 0.05)          # the dark of the fade between levels
const SLATE := Color("12161f")                 # a placeholder's fill: the industrial slate of the palette
const SLATE_LINE := Color("1b2130")

const FRAME := Vector2(1280, 720)
const AREA := Rect2(32, 24, 1216, 632)         # where the page's panels go, inside the 1280x720 frame
const GAP := 24                                # between panels
const COLS := 6                                # the page grid: 6 columns (halves and thirds) by 2 rows
const ROWS := 2
const CAPTION_H := 96                          # under each picture: a gold sign line and up to 3 caption lines
const TYPE_CPS := 45.0                         # caption letters a second
const IN_TIME := 0.4                           # s a panel takes to slide or fade in
const SLIDE := 40.0                            # px it slides
const OUT_TIME := 0.25                         # s the page (or the whole cutscene) takes to fade out

## slot -> [column, row, columns, rows] on the page grid. A panel whose slot overlaps one already on the page
## (or "page": true) turns the page.
const SLOTS := {
	"full": [0, 0, 6, 2],
	"left": [0, 0, 3, 2], "right": [3, 0, 3, 2],
	"top": [0, 0, 6, 1], "bottom": [0, 1, 6, 1],
	"tl": [0, 0, 3, 1], "tr": [3, 0, 3, 1], "bl": [0, 1, 3, 1], "br": [3, 1, 3, 1],
	"left3": [0, 0, 2, 2], "mid3": [2, 0, 2, 2], "right3": [4, 0, 2, 2],
}

var panels: Array = []         # every panel to show, all the cutscenes asked for, in order
var current := -1              # the panel last shown
var _back: ColorRect
var _root: Control             # the 1280x720 frame, centred in the window
var _page: Control             # the panels of the page in view
var _footer: Label
var _used := {}                # page grid cells taken: Vector2i -> true
var _entering: Tween
var _caption: Label            # the caption typing out
var _typed := 0.0
var _held_for := 0.0           # s the last panel has stood complete
var _ending := false


func _init() -> void:
	layer = 50                                 # over the HUD, the fade between levels and the menu


func _ready() -> void:
	_back = ColorRect.new()
	_back.color = BACK
	_back.mouse_filter = Control.MOUSE_FILTER_STOP     # the field under it takes no clicks
	add_child(_back)
	_root = Control.new()
	_root.size = FRAME
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_page)
	_footer = _label(_root, 16, SOFT)
	_footer.position = Vector2(AREA.position.x, 680)
	_footer.size = Vector2(AREA.size.x, 24)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_footer.text = UI.tx("Пробел  дальше      Esc  пропустить")
	get_viewport().size_changed.connect(_fit)
	_fit()


## the cutscenes' JSON path
static func path_of(id: String) -> String:
	return DIR + "/" + id + ".json"


static func exists(id: String) -> bool:
	return id != "" and FileAccess.file_exists(path_of(id))


## a cutscene's data, or {} with a warning if it is missing or broken
static func load_data(id: String) -> Dictionary:
	if not exists(id):
		push_warning("cutscene: no %s" % path_of(id))
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path_of(id)))
	if not data is Dictionary:
		push_warning("cutscene: %s is not a JSON object" % path_of(id))
		return {}
	return data


## every problem of a cutscene's data (tools/test_levels.gd fails on them)
static func validate(id: String) -> Array:
	var e: Array = []
	var data := load_data(id)
	if data.is_empty():
		return ["cutscene %s: missing or not a JSON object" % id]
	var list: Array = data.get("panels", [])
	if list.is_empty():
		e.append("cutscene %s: no panels" % id)
	for i in list.size():
		var p: Variant = list[i]
		if not p is Dictionary:
			e.append("cutscene %s: panel %d is not an object" % [id, i + 1])
			continue
		if not SLOTS.has(String(p.get("slot", "full"))):
			e.append("cutscene %s: panel %d: unknown slot \"%s\" (known: %s)" % [id, i + 1, p.get("slot"), ", ".join(SLOTS.keys())])
		if String(p.get("caption", "")).is_empty() and String(p.get("sign", "")).is_empty():
			e.append("cutscene %s: panel %d has no caption" % [id, i + 1])
		if not String(p.get("enter", "slide")) in ["slide", "fade", "cut"]:
			e.append("cutscene %s: panel %d: enter is slide, fade or cut" % [id, i + 1])
	return e


## play these cutscenes one after another (ids with no file are left out); `finished` when the last is done or skipped
func play(ids: Array) -> void:
	for id in ids:
		var data := load_data(String(id))
		var first := true
		for p in data.get("panels", []):
			if not p is Dictionary:
				continue
			var q: Dictionary = p.duplicate()
			q["_scene"] = String(id)
			q["_n"] = panels.size() + 1
			if first:
				q["page"] = true               # each cutscene starts on a page of its own
				first = false
			panels.append(q)
	if panels.is_empty():
		_end.call_deferred()
		return
	_show(0)


func _process(delta: float) -> void:
	if _ending or current < 0:
		return
	if _caption != null and _caption.visible_characters >= 0:
		_typed += delta * TYPE_CPS
		_caption.visible_characters = int(_typed)
		if _caption.visible_characters >= _caption.get_total_character_count():
			_caption.visible_characters = -1
	var hold := float(panels[current].get("hold", 0.0))
	if hold > 0.0 and not _busy():
		_held_for += delta
		if _held_for >= hold:
			_next()


func _input(event: InputEvent) -> void:
	if _ending:
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	var mb := event as InputEventMouseButton
	if key != null:
		if key.pressed and not key.echo:
			var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			if code == KEY_ESCAPE:
				_sfx("click")
				_end()
			elif code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
				_next()
		get_viewport().set_input_as_handled()     # the game behind hears nothing while the comic is up
	elif mb != null:
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_next()
		get_viewport().set_input_as_handled()


## a panel still coming in or typing
func _busy() -> bool:
	return (_entering != null and _entering.is_running()) or (_caption != null and _caption.visible_characters >= 0)


## a press: finish the panel coming in, or go on to the next one (or out, after the last)
func next() -> void:
	_next()


func _next() -> void:
	if _ending or current < 0:
		return
	if _busy():
		if _entering != null:
			_entering.custom_step(IN_TIME)   # to its end at once
			_entering.kill()
		if _caption != null:
			_caption.visible_characters = -1
		return
	if current + 1 >= panels.size():
		_end()
	else:
		_show(current + 1)


## skip everything left
func skip() -> void:
	_end()


func _show(i: int) -> void:
	current = i
	_held_for = 0.0
	var p: Dictionary = panels[i]
	var slot: Array = SLOTS.get(String(p.get("slot", "full")), SLOTS.full)
	var cells: Array = []
	for cx in range(slot[0], slot[0] + slot[2]):
		for cy in range(slot[1], slot[1] + slot[3]):
			cells.append(Vector2i(cx, cy))
	var turn := bool(p.get("page", false)) or cells.any(func(c): return _used.has(c))
	if turn:
		_turn_page()
	for c in cells:
		_used[c] = true
	var rect := _slot_rect(slot)
	var panel := _build(p, rect)
	_page.add_child(panel)
	# in: slides from the side of the page its slot is on (from below in the middle), or fades, or cuts
	var enter := String(p.get("enter", "slide"))
	var mid := rect.get_center() - AREA.get_center()
	var off := Vector2(signf(roundf(mid.x / 8.0)), signf(roundf(mid.y / 8.0))) * SLIDE
	if off == Vector2.ZERO:
		off = Vector2(0, SLIDE)
	if enter == "fade":
		off = Vector2.ZERO
	_entering = null
	if enter != "cut":
		var base := panel.position
		_entering = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_parallel()
		_entering.tween_method(func(v: float): panel.position = (base + off * v).snapped(Vector2(2, 2)), 1.0, 0.0, IN_TIME)
		_entering.tween_property(panel, "modulate:a", 1.0, IN_TIME).from(0.0)
	_caption = panel.get_meta("caption")
	_typed = 0.0
	_caption.visible_characters = 0
	_sfx("page")


## the old page out (a short fade), the grid free again
func _turn_page() -> void:
	_used.clear()
	var old := _page
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_page)
	_root.move_child(_page, 0)
	if old.get_child_count() == 0:
		old.queue_free()
		return
	var tw := create_tween()
	tw.tween_property(old, "modulate:a", 0.0, OUT_TIME)
	tw.tween_callback(old.queue_free)


func _slot_rect(slot: Array) -> Rect2:
	var cw := (AREA.size.x - GAP * (COLS - 1)) / COLS
	var rh := (AREA.size.y - GAP * (ROWS - 1)) / ROWS
	var pos := AREA.position + Vector2(slot[0] * (cw + GAP), slot[1] * (rh + GAP))
	var size := Vector2(slot[2] * cw + (slot[2] - 1) * GAP, slot[3] * rh + (slot[3] - 1) * GAP)
	return Rect2(pos.snapped(Vector2(2, 2)), (size / 2.0).floor() * 2.0)


## one panel: the picture (or its placeholder) in a light frame with a hard shadow, the sign and caption under it
func _build(p: Dictionary, rect: Rect2) -> Control:
	var box := Vector2(rect.size.x, rect.size.y - CAPTION_H)
	var image := String(p.get("image", ""))
	var path := image if image.begins_with("res://") else ART_DIR.path_join(String(p._scene)).path_join(image)
	var tex: Texture2D = null
	if image != "" and ResourceLoader.exists(path):
		tex = load(path)
	var size := box
	var cropped := false
	if tex != null:
		var s := maxi(1, int(floor(minf(box.x / tex.get_width(), box.y / tex.get_height()))))
		size = Vector2(tex.get_size() * s)
		if size.x > box.x or size.y > box.y:   # bigger than its slot even at x1: shown 1:1, cropped round its middle
			push_warning("cutscene: %s is %dx%d, its slot \"%s\" holds %dx%d" % [path, size.x, size.y, p.get("slot", "full"), box.x, box.y])
			size = size.min(box)
			cropped = true
	var panel := Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = rect.position + Vector2(floorf((box.x - size.x) / 4.0) * 2.0, 0)
	panel.size = Vector2(size.x, rect.size.y)
	var art := Placeholder.new()
	art.size = size
	art.number = int(p._n)
	art.empty = tex == null
	art.file = String(p._scene) + "/" + image if image != "" else ""
	art.font = UI.font()
	panel.add_child(art)
	if tex != null:
		var r := TextureRect.new()
		r.texture = tex
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED if cropped else TextureRect.STRETCH_SCALE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.clip_contents = cropped
		r.size = size
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(r)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 8)
	words.position = Vector2(0, size.y + 14)
	words.size = Vector2(size.x, CAPTION_H - 14)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(words)
	var sign_text := String(p.get("sign", ""))
	if sign_text != "":
		var sl := _label(words, 16, GOLD)
		sl.text = UI.tx(sign_text)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.custom_minimum_size.x = size.x
	var cl := _label(words, 16, TEXT)
	cl.text = UI.tx(String(p.get("caption", "")))
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cl.custom_minimum_size.x = size.x
	cl.add_theme_constant_override("line_spacing", 8)
	panel.set_meta("caption", cl)
	return panel


func _end() -> void:
	if _ending:
		return
	_ending = true
	if _entering != null:
		_entering.kill()
	var tw := create_tween().set_parallel()
	tw.tween_property(_root, "modulate:a", 0.0, OUT_TIME)
	tw.tween_property(_back, "modulate:a", 0.0, OUT_TIME)
	tw.chain().tween_callback(func():
		finished.emit()
		queue_free())


## the frame in the middle of whatever the window shows, the dark over all of it
func _fit() -> void:
	var vs := get_viewport().get_visible_rect().size
	_back.position = Vector2.ZERO
	_back.size = vs
	_root.position = ((vs - FRAME) * 0.5).floor()


## a sound from the Sfx autoload (looked up, not named: test scripts load this before the autoloads exist)
func _sfx(name: String) -> void:
	var s := get_node_or_null("/root/Sfx")
	if s != null:
		s.play(name)


func _label(parent: Node, size: int, color: Color) -> Label:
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


## the panel's frame: a hard shadow, a light 2 px border; inside, while the picture is not drawn yet, a dark slate
## ruled like a storyboard sheet with the panel's number and the file it waits for
class Placeholder extends Control:
	var number := 1
	var empty := true              # no picture yet: the placeholder; false: only the frame, the picture lies over it
	var file := ""                 # the file it waits for, as shown
	var font: Font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(6, 6), r.size), Color(0, 0, 0, 0.6))   # the hard shadow
		draw_rect(r.grow(2), TEXT)                                                    # the frame
		draw_rect(r, SLATE)
		if empty and font != null:
			for y in range(16, int(size.y), 16):
				draw_rect(Rect2(8, y, size.x - 16, 2), SLATE_LINE)
			var n := str(number)
			var nw := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(font, Vector2(floorf((size.x - nw) / 4.0) * 2.0, floorf(size.y / 4.0) * 2.0), n,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 24, SOFT)
			if file == "":
				return
			var fw := font.get_string_size(file, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_string(font, Vector2(floorf((size.x - fw) / 4.0) * 2.0, floorf(size.y / 4.0) * 2.0 + 32), file,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(SOFT, 0.6))
