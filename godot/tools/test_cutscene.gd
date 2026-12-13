extends SceneTree
## The intro from the title, as a player gets it: a new save, "Играть" on the title, the comic plays over the field
## (the HUD hidden, the game waiting), Space goes through it frame by frame, and the first level's briefing comes up
## after it. With --esc, Esc skips the whole cutscene and must not open the pause menu. Needs a window (cutscenes are
## off in headless runs), and saves frame 3 (a speaker on the bottom bar) to builds/cutscene.png.
##
##   godot --path godot --script res://tools/test_cutscene.gd -- --menu --save=<fresh file> [--esc] [--shots=<folder>]
## Prints CUTSCENE TEST: OK / FAIL; exit code 0 / 1.

var main: Node
var fails: Array = []
var shots := ""
var esc := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
		elif a == "--esc":
			esc = true
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = KEY_NONE
		ev.pressed = down
		root.push_input(ev)               # through the viewport, as a real key: whoever takes it first keeps it
		await process_frame


func _save(path: String) -> void:
	await _frames(3)
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("shot  " + path)


func _run() -> void:
	await _frames(10)
	_check(DisplayServer.get_name() != "headless", "a window (cutscenes are off headless)")
	_check(main._menu.visible, "the game opens on its title")
	_check(main._menu.play_text == "Играть", "a fresh save: \"Играть\"")
	for ch in "«»„“—…:.%":
		if not main.UI.font().has_char(ch.unicode_at(0)):
			print("note  Press Start 2P has no " + ch)
	await _key(KEY_ENTER)
	await _frames(2)
	var cs: Node = main._cutscene
	_check(cs != null, "\"Играть\" starts the intro")
	_check(not main._menu.visible and not main._ui.root.visible, "the menu and the HUD step aside for it")
	if cs == null:
		_done()
		return
	var hero_x: float = main.hero.x_m
	if esc:
		await _frames(20)
		await _key(KEY_ESCAPE)
		for i in 600:                     # its fade out
			if main._cutscene == null:
				break
			await process_frame
		await _frames(5)
		_check(main._cutscene == null, "Esc skips the whole cutscene")
		_check(not main._menu.visible, "the skipping Esc does not open the pause menu")
		_check(main._ui.root.visible and main._ui.brief.visible, "the HUD and the first level's briefing are up")
		_done()
		return
	# Space: the first press finishes the line, the next goes on; a frame on the same picture changes only the line
	await _frames(40)
	_check(cs.current == 0, "frame 1 is up")
	var first: Control = cs._pic
	await _key(KEY_SPACE)
	_check(cs.current == 0 and not cs._busy(), "Space finishes the line")
	await _key(KEY_SPACE)
	_check(cs.current == 1 and cs._pic == first, "Space: frame 2, the same picture, a new line")
	await _key(KEY_SPACE)
	await _key(KEY_SPACE)
	for i in 600:                         # the fade and the typing done
		if not cs._busy():
			break
		await process_frame
	await _frames(10)
	_check(cs.current == 2 and cs._pic != first, "frame 3: a new picture")
	_check(cs._speaker.visible and cs._speaker.text != "", "a speaker over the line")
	# Godot 4.3 can leave a few thousandths of a pixel after the slide.
	_check(absf(cs._bottom.position.y - (cs.FRAME.y - cs.BAR_H)) < 0.01
		and absf(cs._top.position.y) < 0.01, "the letterbox bars are in")
	await _save(ProjectSettings.globalize_path("res://").path_join("../builds/cutscene.png").simplify_path())
	_check(is_equal_approx(main.hero.x_m, hero_x), "the game waits behind the cutscene")
	var presses := 0
	while main._cutscene != null and presses < 40:
		await _key(KEY_SPACE)
		await _frames(30)
		presses += 1
		if shots != "" and main._cutscene != null and not cs._busy():
			await _save(shots.path_join("cutscene_%d.png" % (cs.current + 1)))
	await _frames(30)
	_check(main._cutscene == null, "Space through the frames ends the intro")
	_check(not main._menu.visible, "no menu after it")
	_check(main.index == 0 and main._ui.root.visible and main._ui.brief.visible, "the first level, its briefing up")
	# a level that names a cutscene_before plays it as it opens (here level 2 borrows the intro), not again on R
	main.levels[1]["cutscene_before"] = "intro"
	main._next_level()
	await _frames(2)
	_check(main._cutscene != null and main.index == 1, "cutscene_before plays as level 2 opens")
	await _key(KEY_ESCAPE)
	for i in 600:
		if main._cutscene == null:
			break
		await process_frame
	main._open_level(1)
	_check(main._cutscene == null, "reopening the same level does not replay it")
	# the end of the game: the final cutscene, then the title
	main._end_game()
	await _frames(2)
	_check(main._cutscene != null, "the final cutscene plays at the end")
	await _key(KEY_ESCAPE)
	for i in 600:
		if main._cutscene == null:
			break
		await process_frame
	_check(main._menu.visible and main._menu.mode == "title", "then the title")
	_done()


func _done() -> void:
	print("CUTSCENE TEST: " + ("OK" if fails.is_empty() else "FAIL (%d)" % fails.size()))
	quit(0 if fails.is_empty() else 1)
