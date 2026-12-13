extends SceneTree
## Drive a real game scene through keyboard input and slider signals.

var main
var failures := 0
var save_path := "user://console-test-%s-%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.save_path = save_path
	root.add_child(main)
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	print(("ok    " if ok else "FAIL  ") + message)
	if not ok:
		failures += 1


func _wait_until(predicate: Callable, frames := 1200) -> bool:
	for frame in frames:
		if predicate.call():
			return true
		await physics_frame
	return predicate.call()


func _send(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	main._input(event)


func _key(code: Key) -> void:
	_send(code, true)
	_send(code, false)


func _walk(code: Key, predicate: Callable, frames := 1200) -> bool:
	_send(code, true)
	var reached := await _wait_until(predicate, frames)
	_send(code, false)
	return reached


func _finish(suite: String) -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print(suite + " TEST: " + ("OK" if failures == 0 else "FAIL (%d)" % failures))
	quit(0 if failures == 0 else 1)
