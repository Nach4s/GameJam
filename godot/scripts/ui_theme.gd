extends RefCounted
## The look of the interface: a school notebook beside the textbook page. Built in code, no theme file to keep in
## sync. Everything is drawn in whole art pixels of 2 screen px, like the field (ART.md): borders 2 px, steps 2 px,
## small icons drawn as pixel maps and scaled ×2 with nearest filtering.
##   ink: blue-black (print, borders) · red pen: goals, fails, the margin line · pencil yellow: the main button
## Font: Pixelify Sans (SIL OFL 1.1, fonts/PixelifySans_OFL.txt), drawn without smoothing. It has no Cyrillic capital О and П:
## every text shown goes through tx(), which puts the same-looking Latin O and Greek Π in their place (display only:
## saves and level files keep the real letters). It has no arrows either: keys are drawn as key caps (keycap()).

const PX := 2                                   # screen px per art px

const PAPER := Color("efe5cb")
const PAPER_LIGHT := Color("f8f1de")
const PAPER_SHADE := Color("e0d3b3")
const PAPER_SHADE2 := Color("cdbd98")
const PAPER_EDGE := Color("b5a37c")
const GRID := Color("e2ddc8")                    # notebook squares: blue-grey, faint on cream
const MARGIN_LINE := Color("dc9a8c")
const SCRAP := Color("f3e4ad")                   # the note: an old yellowed sheet
const SCRAP_LINE := Color("c9cfd6")
const TAPE := Color(0.93, 0.9, 0.78, 0.75)

const INK := Color("24345a")
const INK_SOFT := Color("66708a")
const INK_FAINT := Color("9aa0ae")
const TEXT := Color("343846")
const RED := Color("b3382c")
const GREEN := Color("2f6b4a")
const PENCIL := Color("e8b24a")
const PENCIL_HI := Color("f6d27a")
const WOOD := Color("d9b26c")
const WOOD_DARK := Color("a7773f")
const COVER := Color("1e2a27")                   # behind everything: the book's cloth cover

const _PALETTE := {
	"o": INK, "y": PENCIL, "Y": PENCIL_HI, "w": Color("ecc99a"), "k": Color("3a3a48"),
	"g": INK_FAINT, "G": Color("c9c9c9"), "l": Color("e2e2e2"),
}


## a small pixel map → a texture at ×PX. Rows of palette letters, "." is clear.
static func pixmap(rows: Array, palette := _PALETTE) -> ImageTexture:
	var h := rows.size()
	var w := String(rows[0]).length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row := String(rows[y])
		for x in w:
			var c := row[x]
			if palette.has(c):
				img.set_pixel(x, y, palette[c])
	img.resize(w * PX, h * PX, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


static var _font: FontFile = null


static func font() -> FontFile:
	if _font == null:
		# the imported font resource: an exported build has no raw .ttf to read, only what the importer made of it
		_font = (load("res://fonts/PressStart2P-Regular.ttf") as FontFile).duplicate()
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.fallbacks = [ThemeDB.fallback_font]          # anything else it lacks: never a blank box
	return _font


## text as shown
static func tx(s: String) -> String:
	# keep a number with its unit and a unit like м/с on one line: a no-break space after the number, a word
	# joiner after the slash between letters
	if _num_unit == null:
		_num_unit = RegEx.create_from_string("(\\d) (?=[\\p{L}°%])")
		_slash = RegEx.create_from_string("(?<=\\p{L})/(?=\\p{L})")
	return _slash.sub(_num_unit.sub(s, "$1\u00a0", true), "/\u2060", true)

static var _num_unit: RegEx
static var _slash: RegEx


## a key cap: an arrow drawn in pixels ("left", "right", "up", "down") or a letter or word
static func keycap(label: String) -> Control:
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", _box(PAPER_LIGHT, INK, PX * 2, Vector4(6, 2, 6, 2)))
	var arrows := {
		"left": ["..o..", ".oo..", "ooooo", ".oo..", "..o.."],
		"right": ["..o..", "..oo.", "ooooo", "..oo.", "..o.."],
		"up": ["..o..", ".ooo.", "ooooo", "..o..", "..o.."],
		"down": ["..o..", "..o..", "ooooo", ".ooo.", "..o.."],
	}
	if arrows.has(label):
		var r := TextureRect.new()
		r.texture = pixmap(arrows[label])
		r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		r.custom_minimum_size = Vector2(10, 18)
		cap.add_child(r)
	else:
		var l := Label.new()
		l.text = tx(label)
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_child(l)
	return cap


## a paper card (a StyleBox): cream with an ink edge and a hard shadow down-right, like the lamp's
static func card(bg := PAPER, pad := Vector4(16, 10, 16, 12)) -> StyleBoxFlat:
	var s := _box(bg, PAPER_EDGE, PX, pad)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 0
	s.shadow_offset = Vector2(PX * 2, PX * 2)
	return s


static func _box(bg: Color, border: Color, bottom := PX, pad := Vector4(10, 6, 10, 6)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(PX)
	s.border_width_bottom = bottom
	s.set_corner_radius_all(0)
	s.anti_aliasing = false
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	return s


## the button set for one face colour: a stamped label with a 2-art-px ink foot that is pressed into the page
static func _button_styles(t: Theme, type: String, face: Color, hover: Color) -> void:
	t.set_stylebox("normal", type, _box(face, INK, PX * 3))
	t.set_stylebox("hover", type, _box(hover, INK, PX * 3))
	t.set_stylebox("pressed", type, _box(face.darkened(0.08), INK, PX, Vector4(10, 6 + PX * 2, 10, 6)))
	t.set_stylebox("disabled", type, _box(PAPER_SHADE, INK_FAINT, PX * 3))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, type, INK)
	t.set_color("font_disabled_color", type, INK_FAINT)


static func make() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)

	_button_styles(t, "Button", PAPER_LIGHT, Color("fffaf0"))
	t.set_type_variation("MainButton", "Button")
	_button_styles(t, "MainButton", PENCIL, PENCIL_HI)
	t.set_font_size("font_size", "MainButton", 16)

	# sliders: a wooden ruler with ink ticks; the grabber is a pencil pointing at the value
	var track := _box(WOOD, WOOD_DARK, PX, Vector4(0, 4, 0, 4))
	t.set_stylebox("slider", "HSlider", track)
	var filled := _box(Color("c99a55"), WOOD_DARK, PX, Vector4(0, 4, 0, 4))
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	var pencil := [
		".ooo.",
		"oyYyo",
		"oyYyo",
		"oyYyo",
		"oyyyo",
		"owwwo",
		".owo.",
		".oko.",
		"..o..",
	]
	t.set_icon("grabber", "HSlider", pixmap(pencil))
	t.set_icon("grabber_highlight", "HSlider", pixmap(pencil, _PALETTE.merged({ "y": PENCIL_HI, "Y": Color("fff0b8") }, true)))
	t.set_icon("grabber_disabled", "HSlider", pixmap(pencil, _PALETTE.merged({ "o": INK_FAINT, "y": Color("c9c9c9"),
		"Y": Color("e2e2e2"), "w": Color("e2e2e2"), "k": INK_FAINT }, true)))
	t.set_icon("tick", "HSlider", pixmap(["o", "o"], { "o": WOOD_DARK.darkened(0.25) }))
	t.set_constant("center_grabber", "HSlider", 0)

	# the parameter scales (param_bar.gd draws them itself)
	t.set_type_variation("ParamBar", "HSlider")
	for st in ["slider", "grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(st, "ParamBar", StyleBoxEmpty.new())
	var none := pixmap(["."])
	for ic in ["grabber", "grabber_highlight", "grabber_disabled", "tick"]:
		t.set_icon(ic, "ParamBar", none)

	# separators: a ruled ink line
	var sep := StyleBoxLine.new()
	sep.color = INK_FAINT
	sep.thickness = PX
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 10)

	# panels draw nothing: the paper under them is drawn by paper.gd
	t.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())

	# the scroll bar of the result text: a thin ink line
	var bar := StyleBoxFlat.new()
	bar.bg_color = INK_FAINT
	bar.content_margin_left = PX
	bar.content_margin_right = PX
	t.set_stylebox("grabber", "VScrollBar", bar)
	t.set_stylebox("grabber_highlight", "VScrollBar", bar)
	t.set_stylebox("grabber_pressed", "VScrollBar", bar)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	return t
