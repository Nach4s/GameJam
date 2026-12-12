extends HSlider
## One parameter's slider, drawn as a scale of cells: one cell per step, filled with pencil yellow up to the value,
## so the player sees at once how far along the range it is (empty = the minimum, all full = the maximum). A small
## ink caret marks the value. The HSlider underneath does the input (click or drag anywhere on it); its own look is
## switched off by the theme ("ParamBar" variation: empty styles and icons).

const UI := preload("res://scripts/ui_theme.gd")
const P := UI.PX
const BAR_H := 14                       # screen px: the cells' height
const CARET_H := 6


func _ready() -> void:
	theme_type_variation = "ParamBar"
	custom_minimum_size = Vector2(0, BAR_H + CARET_H + 2 * P)
	value_changed.connect(func(_v): queue_redraw())
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := int(size.x) / P * P
	var y0 := CARET_H + P
	var n := maxi(1, int(round((max_value - min_value) / step)))
	var filled := int(round((value - min_value) / step))
	var locked := not editable
	# cells: as many as the steps when they fit at 4 px or more, else a continuous fill
	var cells := n if (w - 2 * P) / n >= 4 * P else 0
	draw_rect(Rect2(0, y0, w, BAR_H), UI.INK if not locked else UI.INK_FAINT)          # the frame
	draw_rect(Rect2(P, y0 + P, w - 2 * P, BAR_H - 2 * P), UI.PAPER_SHADE)
	var inner := w - 2 * P
	var fill_col := UI.PENCIL if not locked else UI.PAPER_SHADE2
	if cells > 0:
		var cw := float(inner) / cells
		for i in cells:
			var x0 := P + int(round(i * cw))
			var x1 := P + int(round((i + 1) * cw)) - P          # one art px gap between cells
			if i < filled:
				draw_rect(Rect2(x0, y0 + P, x1 - x0, BAR_H - 2 * P), fill_col)
				draw_rect(Rect2(x0, y0 + P, x1 - x0, P), UI.PENCIL_HI if not locked else UI.PAPER_SHADE)
			if i < cells - 1:
				draw_rect(Rect2(x1, y0 + P, P, BAR_H - 2 * P), UI.PAPER_SHADE2)
	else:
		var fw := int(round(inner * float(filled) / n)) / P * P
		draw_rect(Rect2(P, y0 + P, fw, BAR_H - 2 * P), fill_col)
	# the caret over the value: a small ink triangle pointing down at the edge of the fill
	var cx := P + int(round(inner * float(filled) / n)) / P * P
	cx = clampi(cx, 2 * P, w - 2 * P)
	var col := UI.RED if not locked else UI.INK_FAINT
	draw_rect(Rect2(cx - 2 * P, 0, 4 * P, P), col)
	draw_rect(Rect2(cx - P, P, 2 * P, P), col)
