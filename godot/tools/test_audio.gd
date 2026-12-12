extends SceneTree
## The sound's wiring: the buses exist and every cue and bed loads onto one of them, the beds and the music loop,
## and the hero's sound signals fire where they should (steps on planted feet, a jump, a landing, a grab and strokes
## on a climb, a mantle, the press).
##   godot --headless --path godot --script res://tools/test_audio.gd

var fails := 0


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	var A = load("res://scripts/audio.gd").new()
	root.add_child(A)
	await process_frame
	for b in A.BUSES:
		_check(AudioServer.get_bus_index(b) > 0, "bus %s exists" % b)
	for cue in A.CUES:
		var p: AudioStreamPlayer = A._cues[cue]
		var r: AudioStreamRandomizer = p.stream
		var ok: bool = r.streams_count == A.CUES[cue][0].size()
		for i in r.streams_count:
			ok = ok and r.get_stream(i) != null
		_check(ok and AudioServer.get_bus_index(p.bus) > 0, "cue %s: %d take(s) on %s" % [cue, r.streams_count, p.bus])
	A.set_scene("floodplain")
	for f in A._beds:
		var s: AudioStreamWAV = A._beds[f].stream
		_check(s.loop_mode == AudioStreamWAV.LOOP_FORWARD and s.loop_end > s.mix_rate, "bed %s loops (%d frames)" % [f, s.loop_end])
	var m: AudioStream = A._music.stream
	_check(A._music.playing and m.resource_path.ends_with(A.MUSIC) and m.get_length() > 60.0, "the music (%s) plays (%.1f s)" % [A.MUSIC, m.get_length()])
	# the loop: seek near the end; the song ends, a pause of MUSIC_GAP, then it comes back from the top
	A._music.seek(m.get_length() - 0.3)
	var ended := false
	for i in 60:                                   # audio runs on its own clock: wait in real time, up to 3 s
		await create_timer(0.05).timeout
		if not A._music.playing:
			ended = true
			break
	_check(ended and A._gap >= A.MUSIC_GAP.x and A._gap <= A.MUSIC_GAP.y, "the song ends into a pause of %.1f s (%.0f-%.0f s)" % [A._gap, A.MUSIC_GAP.x, A.MUSIC_GAP.y])
	A._gap = 0.05
	var back := false
	for i in 40:
		await create_timer(0.05).timeout
		if A._music.playing:
			back = true
			break
	_check(back and A._music.get_playback_position() < 1.0, "after the pause it comes back from the top")

	# the hero: count his sound signals through a walk, a jump, a climb and a mantle
	var H = load("res://scripts/hero.gd").new()
	root.add_child(H)
	var n := { stepped = 0, jumped = 0, landed = 0, grabbed = 0, climb_stroke = 0, mantled = 0 }
	for sig in n:
		H.connect(sig, func(_a = null): n[sig] += 1)
	H.min_x = -100.0
	H.max_x = 100.0
	H.solids = [{ id = "tall", x0 = 5.0, x1 = 6.0, top = 2.0, climb = true }]
	H.mode = "ground"
	for i in 120:                                   # 2 s of walking right
		H.tick(1.0 / 60.0, { x = 1.0 })
		await process_frame
	var steps: int = n.stepped
	_check(steps >= 6 and steps <= 12, "2 s of walking: %d steps" % steps)
	H.tick(1.0 / 60.0, { jump = true, jump_held = true })
	for i in 90:
		H.tick(1.0 / 60.0, { jump_held = true })
		await process_frame
	_check(n.jumped == 1 and n.landed == 1, "a jump: %d jump, %d landing" % [n.jumped, n.landed])
	for i in 300:
		H.tick(1.0 / 60.0, { x = 1.0, up = true })
		await process_frame
		if H.on == "tall":
			break
	_check(n.grabbed == 1 and n.climb_stroke >= 1 and n.mantled == 1, "up the 2 m face: %d grab, %d strokes, %d mantle" % [n.grabbed, n.climb_stroke, n.mantled])
	print("AUDIO TEST: " + ("OK" if fails == 0 else "%d FAIL" % fails))
	quit(0 if fails == 0 else 1)
