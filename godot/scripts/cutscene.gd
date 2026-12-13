extends CanvasLayer
## A cutscene as a classic game intro: one full-screen picture at a time, black letterbox bars slide in at the top
## and the bottom, and on the bottom bar the line types itself out (a speaker's name over it in gold when someone
## speaks). Space, Enter or a click: the first press finishes the line, the next one goes on (a new picture fades in
## over the old; the same picture stays and only the line changes). Esc skips the whole scene. Over everything, the
## whole window dark; the game behind waits (main.gd checks _cutscene).
##
## Data: cutscenes/<id>.json, format in cutscenes/README.md. A picture is a 640x360 PNG in the art layer's pixels,
## shown x2 with nearest filtering, never stretched. A frame may also loop a pixelfx sprite sheet (a PNG with its
## JSON beside it, as art/fx); without the sheet it shows the still. A picture not drawn yet shows as a dark
## placeholder with the frame's number and the file it waits for.
##
##   var c := Cutscene.new(); add_child(c); c.finished.connect(...); c.play(["intro"])

signal finished

const UI := preload("res://scripts/ui_theme.gd")
const DIR := "res://cutscenes"

# the HUD's colours (main.gd HUD_TEXT, HUD_SOFT, HUD_GOAL)
const TEXT := Color("f4ecd8")
const SOFT := Color("b8b0a0")
const GOLD := Color("f6d27a")
const BLACK := Color(0.0, 0.0, 0.0)
const SLATE := Color("12161f")                 # a placeholder's fill: the industrial slate of the palette
const SLATE_LINE := Color("1b2130")

const FRAME := Vector2(1280, 720)
const ART := Vector2(640, 360)                 # a picture, in art px; shown x2
const BAR_H := 88.0                            # each letterbox bar: about 12 % of the height
const TEXT_X := 64.0                           # the line's left and right margin on the bottom bar
const TYPE_CPS := 45.0                         # letters a second
const BARS_TIME := 0.45                        # s the bars take to slide in
const FADE_TIME := 0.35                        # s a new picture takes to fade in
const OUT_TIME := 0.3                          # s the whole scene takes to fade out at its end

var frames: Array = []         # every frame to show, all the cutscenes asked for, in order
var current := -1              # the frame on screen
var _back: ColorRect
var _root: Control             # the 1280x720 frame, centred in the window
var _pics: Control             # the pictures (the newest on top)
var _pic: Picture              # the picture in view
var _top: ColorRect
var _bottom: ColorRect
var _speaker: Label
var _line: Label
var _hint: Label
var _fading: Tween
var _typed := 0.0
var _held_for := 0.0           # s the line has stood complete
var _ending := false


func _init() -> void:
	layer = 50                                 # over the HUD, the fade between levels and the menu


func _ready() -> void:
	_back = ColorRect.new()
	_back.color = BLACK
	_back.mouse_filter = Control.MOUSE_FILTER_STOP     # the field under it takes no clicks
	add_child(_back)
	_root = Control.new()
	_root.size = FRAME
	_root.clip_contents = true
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_pics = Control.new()
	_pics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_pics)
	_top = _bar(-BAR_H)
	_bottom = _bar(FRAME.y)
	_hint = _label(_top, SOFT)
	_hint.position = Vector2(TEXT_X, 36)
	_hint.size = Vector2(FRAME.x - TEXT_X * 2, 16)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.text = UI.tx("Пробел  дальше      Esc  пропустить")
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.position = Vector2(TEXT_X, 0)
	words.size = Vector2(FRAME.x - TEXT_X * 2, BAR_H)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(words)
	_speaker = _label(words, GOLD)
	_line = _label(words, TEXT)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size.x = words.size.x
	_line.add_theme_constant_override("line_spacing", 4)
	get_viewport().size_changed.connect(_fit)
	_fit()
	# the bars slide in over the first picture
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_parallel()
	tw.tween_property(_top, "position:y", 0.0, BARS_TIME)
	tw.tween_property(_bottom, "position:y", FRAME.y - BAR_H, BARS_TIME)


## the cutscene's JSON path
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
	var list: Array = data.get("frames", [])
	if list.is_empty():
		e.append("cutscene %s: no frames" % id)
	for i in list.size():
		var f: Variant = list[i]
		if not f is Dictionary:
			e.append("cutscene %s: frame %d is not an object" % [id, i + 1])
			continue
		if String(f.get("text", "")).is_empty():
			e.append("cutscene %s: frame %d has no text" % [id, i + 1])
		if not String(f.get("image", "")).begins_with("res://"):
			e.append("cutscene %s: frame %d: image is a res:// path" % [id, i + 1])
		if not String(f.get("enter", "fade")) in ["fade", "cut"]:
			e.append("cutscene %s: frame %d: enter is fade or cut" % [id, i + 1])
	return e


## play these cutscenes one after another (ids with no file are left out); `finished` when the last is done or skipped
func play(ids: Array) -> void:
	for id in ids:
		for f in load_data(String(id)).get("frames", []):
			if f is Dictionary:
				var q: Dictionary = f.duplicate()
				q["_n"] = frames.size() + 1
				frames.append(q)
	if frames.is_empty():
		_end.call_deferred()
		return
	_show(0)


func _process(delta: float) -> void:
	if _ending or current < 0:
		return
	if _line.visible_characters >= 0:
		_typed += delta * TYPE_CPS
		_line.visible_characters = int(_typed)
		if _line.visible_characters >= _line.get_total_character_count():
			_line.visible_characters = -1
	var hold := float(frames[current].get("hold", 0.0))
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
		get_viewport().set_input_as_handled()     # the game behind hears nothing while the scene is up
	elif mb != null:
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_next()
		get_viewport().set_input_as_handled()


## the line still typing or the picture still fading in
func _busy() -> bool:
	return _line.visible_characters >= 0 or (_fading != null and _fading.is_running())


## a press: finish the line (and the fade), or go on to the next frame (or out, after the last)
func next() -> void:
	_next()


func _next() -> void:
	if _ending or current < 0:
		return
	if _busy():
		if _fading != null and _fading.is_running():
			_fading.custom_step(FADE_TIME)
		_line.visible_characters = -1
		return
	if current + 1 >= frames.size():
		_end()
	else:
		_show(current + 1)


## skip everything left
func skip() -> void:
	_end()


func _show(i: int) -> void:
	current = i
	_held_for = 0.0
	var f: Dictionary = frames[i]
	var image := String(f.get("image", ""))
	var sheet := String(f.get("sheet", ""))
	if _pic == null or _pic.image != image or _pic.sheet_path != sheet:
		var old := _pic
		_pic = Picture.new()
		_pic.setup(image, sheet, int(f._n))
		_pics.add_child(_pic)
		if old != null and String(f.get("enter", "fade")) == "fade":
			_fading = create_tween()
			_fading.tween_property(_pic, "modulate:a", 1.0, FADE_TIME).from(0.0)
			_fading.tween_callback(old.queue_free)
		elif old != null:
			old.queue_free()
		elif current == 0:
			_fading = create_tween()                # the first picture comes up out of the dark
			_fading.tween_property(_pic, "modulate:a", 1.0, FADE_TIME).from(0.0)
		_sfx("page")
	var who := String(f.get("speaker", ""))
	_speaker.text = UI.tx(who)
	_speaker.visible = who != ""
	_line.text = UI.tx(String(f.get("text", "")))
	_typed = 0.0
	_line.visible_characters = 0


func _end() -> void:
	if _ending:
		return
	_ending = true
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


func _bar(y: float) -> ColorRect:
	var b := ColorRect.new()
	b.color = BLACK
	b.position = Vector2(0, y)
	b.size = Vector2(FRAME.x, BAR_H)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(b)
	return b


func _label(parent: Node, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", UI.font())
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## a sound from the Sfx autoload (looked up, not named: test scripts load this before the autoloads exist)
func _sfx(name: String) -> void:
	var s := get_node_or_null("/root/Sfx")
	if s != null:
		s.play(name)


## one picture in the 640x360 art layer, shown x2: a still PNG, a looping pixelfx sheet (PNG + JSON beside it, frame
## rects and fps as in art/fx), or a placeholder while neither exists. Drawn 1:1 in art px, centred, never stretched.
class Picture extends Control:
	var image := ""
	var sheet_path := ""
	var number := 1
	var tex: Texture2D
	var rects: Array[Rect2] = []   # the sheet's frames; one rect (the whole PNG) for a still
	var fps := 0.0
	var t := 0.0

	func setup(image_path: String, sheet: String, n: int) -> void:
		image = image_path
		sheet_path = sheet
		number = n
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = ART
		scale = Vector2(2, 2)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var meta_path := sheet.get_basename() + ".json"
		if sheet != "" and ResourceLoader.exists(sheet) and FileAccess.file_exists(meta_path):
			var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
			if meta is Dictionary and meta.has("frames"):
				tex = load(sheet)
				for fr in meta["frames"]:
					var r: Dictionary = fr["frame"]
					rects.append(Rect2(r["x"], r["y"], r["w"], r["h"]))
				var px: Dictionary = meta.get("meta", {}).get("pixelfx", {})
				var ms := float(meta["frames"][0].get("duration", 100))
				fps = float(px.get("fps", 1000.0 / maxf(ms, 1.0)))
		if rects.is_empty() and image != "" and ResourceLoader.exists(image):
			tex = load(image)
			rects = [Rect2(Vector2.ZERO, tex.get_size())]
		if tex != null and rects[0].size != ART:
			push_warning("cutscene: %s is %dx%d, a picture is %dx%d (shown 1:1, centred)" % [
				sheet if rects.size() > 1 else image, rects[0].size.x, rects[0].size.y, ART.x, ART.y])

	func _process(delta: float) -> void:
		if rects.size() > 1:
			t += delta
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, ART), Color.BLACK)
		if tex != null:
			var r: Rect2 = rects[int(floorf(t * fps)) % rects.size()]
			var src := r
			var at := ((ART - r.size) / 2.0).floor()
			if r.size.x > ART.x or r.size.y > ART.y:   # bigger than the screen: its middle, cropped
				var over := ((r.size - ART) / 2.0).floor().max(Vector2.ZERO)
				src = Rect2(r.position + over, r.size.min(ART))
				at = at.max(Vector2.ZERO)
			draw_texture_rect_region(tex, Rect2(at, src.size), src)
			return
		# not drawn yet: a dark slate ruled like a storyboard sheet, the frame's number and the file it waits for
		draw_rect(Rect2(Vector2.ZERO, ART), SLATE)
		for y in range(8, int(ART.y), 8):
			draw_rect(Rect2(4, y, ART.x - 8, 1), SLATE_LINE)
		var font := UI.font()
		var n := str(number)
		draw_string(font, Vector2(floorf((ART.x - font.get_string_size(n, 0, -1, 16).x) / 2.0), 150), n, 0, -1, 16, SOFT)
		var file := (sheet_path if sheet_path != "" else image).get_file()
		draw_string(font, Vector2(floorf((ART.x - font.get_string_size(file, 0, -1, 8).x) / 2.0), 172), file, 0, -1, 8,
			Color(SOFT, 0.6))
