extends Control
## A sheet of paper drawn under a part of the interface, in whole art pixels (2 screen px), from ui_theme.gd colours.
##   kind "page":  a notebook page in squares, a red margin line on the left, the spine's shade on the left edge
##   kind "scrap": the note: an old yellowed ruled sheet with a strip of tape at the top and a hard shadow

const UI := preload("res://scripts/ui_theme.gd")
const P := UI.PX

@export var kind := "page"
var margin_x := 40                     # screen px: the red margin line of a page
var cell := 16                         # screen px: one notebook square


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := int(size.x) / P * P
	var h := int(size.y) / P * P
	if kind == "scrap":
		_scrap(w, h)
	else:
		_page(w, h)


func _page(w: int, h: int) -> void:
	draw_rect(Rect2(0, 0, w, h), UI.PAPER)
	# squares: from the margin line to the right edge
	var x := margin_x + cell
	while x < w - P:
		draw_rect(Rect2(x, P, P, h - 2 * P), UI.GRID)
		x += cell
	var y := cell
	while y < h - P:
		draw_rect(Rect2(margin_x, y, w - margin_x - P, P), UI.GRID)
		y += cell
	draw_rect(Rect2(margin_x, 0, P, h), UI.MARGIN_LINE)
	# the spine: the page turns into the fold, two steps of shade
	draw_rect(Rect2(0, 0, 3 * P, h), UI.PAPER_SHADE2)
	draw_rect(Rect2(3 * P, 0, 4 * P, h), UI.PAPER_SHADE)
	# the page's cut edge on the other three sides
	draw_rect(Rect2(0, 0, w, P), UI.PAPER_EDGE)
	draw_rect(Rect2(0, h - P, w, P), UI.PAPER_EDGE)
	draw_rect(Rect2(w - P, 0, P, h), UI.PAPER_EDGE)
	draw_rect(Rect2(0, h - 2 * P, w, P), UI.PAPER_SHADE)


func _scrap(w: int, h: int) -> void:
	draw_rect(Rect2(4 * P, 4 * P, w, h), Color(0, 0, 0, 0.35))          # a hard shadow, down-right like the lamp's
	draw_rect(Rect2(0, 0, w, h), UI.SCRAP)
	# a torn-off notebook header: one red rule under the top (text never has to sit on lines)
	draw_rect(Rect2(P * 2, 12, w - P * 4, P), UI.MARGIN_LINE)
	draw_rect(Rect2(0, 0, w, P), UI.SCRAP.darkened(0.12))
	draw_rect(Rect2(0, h - P, w, P), UI.SCRAP.darkened(0.18))
	draw_rect(Rect2(0, 0, P, h), UI.SCRAP.darkened(0.12))
	draw_rect(Rect2(w - P, 0, P, h), UI.SCRAP.darkened(0.18))
	# a strip of tape holding it, a little crooked: two steps
	var tw := 96
	var tx := w / 2 - tw / 2
	draw_rect(Rect2(tx, -5 * P, tw / 2, 9 * P), UI.TAPE)
	draw_rect(Rect2(tx + tw / 2, -4 * P, tw / 2, 9 * P), UI.TAPE)
