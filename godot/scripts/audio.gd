extends Node
## All of the game's sound, as the autoload Sfx. Every sound is synthesized by sound/gen.mjs (original, no samples):
## godot/audio/{amb,sfx,music}/*.wav. Buses: Master <- Music, Ambience, SFX, UI; a limiter on Master at -1 dB.
## A level's background picks its ambience; the hero's signals play his sounds; main.gd calls a handful of cues.
##
##   Sfx.play("win")                 a one-shot cue from CUES (variation and level are set there)
##   Sfx.set_scene("floodplain")     the background's ambience beds (none for an unknown background)
##   Sfx.attach_hero(hero)           steps, jump, landing, climb, mantle, the console press
##   Sfx.set_volume("Music", 0.8)    a 0..1 slider value, squared onto the bus

const BUSES := ["Music", "Ambience", "SFX", "UI"]

## cue -> [files, bus, dB, pitch spread in semitones]
const CUES := {
	"step": [["step_1", "step_2", "step_3", "step_4", "step_5"], "SFX", -12.0, 1.0],
	"jump": [["jump"], "SFX", -12.0, 0.6],
	"land": [["land"], "SFX", -10.0, 0.6],
	"land_hard": [["land_hard"], "SFX", -6.0, 0.4],
	"climb": [["climb_1", "climb_2"], "SFX", -12.0, 1.0],
	"grab": [["grab"], "SFX", -10.0, 0.5],
	"mantle": [["mantle"], "SFX", -10.0, 0.5],
	"press": [["press"], "SFX", -10.0, 0.0],
	"launch": [["launch"], "SFX", -9.0, 0.8],
	"win": [["win"], "SFX", -8.0, 0.0],
	"fail": [["fail"], "SFX", -12.0, 0.0],
	"wall": [["wall"], "SFX", -8.0, 0.0],
	"tick": [["tick"], "UI", -14.0, 1.5],
	"click": [["click"], "UI", -10.0, 0.3],
	"page": [["page"], "UI", -10.0, 0.0],
	"creak": [["creak_1", "creak_2", "creak_3"], "SFX", -12.0, 1.0],
	"snap": [["snap"], "SFX", -4.0, 0.0],
	"thruster": [["thruster"], "SFX", -8.0, 0.8],
	"clang": [["clang"], "SFX", -5.0, 0.5],
}
## machine loops (audio/sfx/<name>.wav), their dB at full level: machine() fades each in and out with what drives it
const MACHINES := { "engine": -6.0, "slide": -12.0, "roll": -11.0 }
## background -> its beds: [file, dB]
const SCENES := {
	"floodplain": [["rain", 0.0], ["hum", -4.0], ["drone", -6.0]],
}
## the level music: "Dark Ambient Synthwave" (Soundverse, generated for the team on the user's free plan, 12.12);
## the synthesized "overtime.wav" (sound/gen.mjs) stays as the fallback
const MUSIC := "dark_ambient_synthwave.mp3"
const MUSIC_FALLBACK := "overtime.wav"
const MUSIC_DB := -2.0
const MUSIC_TRIM := -3.7               # the MP3 measures -14.3 LUFS (decoded through Godot, BS.1770): this brings it to -18
const MUSIC_GAP := Vector2(10.0, 20.0) # s of rain only between two passes of the song (a random length each time):
                                       # the quiet keeps one 2-minute track from wearing thin over a long level
const MUSIC_IN := 2.5                  # s: the fade-in when it comes back (the track opens on a hit)
const TICK_GAP := 0.05                 # s: a dragged slider ticks at most this often

var _machines := {}                    # name -> AudioStreamPlayer (looped), faded by machine()
var _cues := {}                        # cue -> AudioStreamPlayer (its stream an AudioStreamRandomizer)
var _beds := {}                        # file -> AudioStreamPlayer
var _music: AudioStreamPlayer
var _gap := 0.0                        # s of the pause left before the song comes back; 0 = not pausing
var _scene := ""
var _last_tick := -1.0
var _t := 0.0


func _ready() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, lim)
	for cue in CUES:
		var c: Array = CUES[cue]
		var r := AudioStreamRandomizer.new()
		for f in c[0]:
			r.add_stream(-1, load("res://audio/sfx/%s.wav" % f))
		r.random_pitch = pow(2.0, float(c[3]) / 12.0)
		r.random_volume_offset_db = 1.5 if float(c[3]) > 0.0 else 0.0
		var p := AudioStreamPlayer.new()
		p.stream = r
		p.bus = c[1]
		p.volume_db = c[2]
		p.max_polyphony = 4
		add_child(p)
		_cues[cue] = p
	var m := "res://audio/music/" + MUSIC
	var trim := MUSIC_TRIM
	if not ResourceLoader.exists(m):
		m = "res://audio/music/" + MUSIC_FALLBACK
		trim = 0.0
	var song: AudioStream = load(m)
	_music = AudioStreamPlayer.new()
	_music.stream = song                     # not looped: it ends, a pause of rain, then it comes back (_process)
	_music.bus = "Music"
	_music.volume_db = -60.0
	_music.set_meta("db", MUSIC_DB + trim)
	add_child(_music)
	_music.finished.connect(func() -> void: _gap = randf_range(MUSIC_GAP.x, MUSIC_GAP.y))


## a machine loop at a level 0..1 (0: silent, stopped once faded); called every frame by the game
func machine(name: String, level: float) -> void:
	var p: AudioStreamPlayer = _machines.get(name)
	if p == null:
		if level <= 0.0:
			return
		p = AudioStreamPlayer.new()
		p.stream = _looped(load("res://audio/sfx/%s.wav" % name))
		p.bus = "SFX"
		p.volume_db = -60.0
		add_child(p)
		_machines[name] = p
	var target := -60.0 if level <= 0.0 else float(MACHINES[name]) + linear_to_db(clampf(level, 0.05, 1.0))
	p.volume_db = move_toward(p.volume_db, target, 120.0 * get_process_delta_time())
	if level > 0.0 and not p.playing:
		p.play(randf() * p.stream.get_length())
	elif level <= 0.0 and p.playing and p.volume_db <= -59.0:
		p.stop()


## a WAV loops in Godot only with its loop set: the whole file, start to end (the files are baked seamless)
func _looped(s: AudioStream) -> AudioStream:
	if s is AudioStreamMP3 or s is AudioStreamOggVorbis:
		s.loop = true
		return s
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(round(s.get_length() * s.mix_rate))
	return s


func play(cue: String, db := 0.0) -> void:
	var p: AudioStreamPlayer = _cues.get(cue)
	if p == null:
		push_warning("Sfx: no cue " + cue)
		return
	if cue == "tick":
		if _t - _last_tick < TICK_GAP:
			return
		_last_tick = _t
	p.volume_db = float(CUES[cue][2]) + db
	p.play()


## the background's beds, faded in over 1.5 s; music starts with the first scene
func set_scene(bg: String) -> void:
	if bg == _scene:
		return
	_scene = bg
	for f in _beds:
		var old: AudioStreamPlayer = _beds[f]
		var tw := create_tween()
		tw.tween_property(old, "volume_db", -60.0, 1.5)
		tw.tween_callback(old.queue_free)
	_beds.clear()
	for bed in preload("res://scripts/locations.gd").row(bg).get("beds", SCENES.get(bg, [])):
		var p := AudioStreamPlayer.new()
		p.stream = _looped(load("res://audio/amb/%s.wav" % bed[0]))
		p.bus = "Ambience"
		p.volume_db = -60.0
		add_child(p)
		p.play(randf() * p.stream.get_length())
		var tw := create_tween()
		tw.tween_property(p, "volume_db", float(bed[1]), 1.5)
		tw.tween_callback(p.set_meta.bind("live", true))     # faded in: _process may move it now
		_beds[bed[0]] = p
	if not _music.playing and _gap <= 0.0:
		_music.play()
		create_tween().tween_property(_music, "volume_db", float(_music.get_meta("db")), 3.0)


func set_volume(bus: String, v01: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	var g := clampf(v01, 0.0, 1.0)
	AudioServer.set_bus_mute(i, g <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(g * g) if g > 0.0 else -80.0)


func attach_hero(hero: Node) -> void:
	hero.stepped.connect(func(): play("step"))
	hero.jumped.connect(func(): play("jump"))
	hero.landed.connect(_on_landed)
	hero.grabbed.connect(func(): play("grab"))
	hero.climb_stroke.connect(func(): play("climb"))
	hero.mantled.connect(func(): play("mantle"))
	hero.pressed.connect(func():
		play("press")
		play("launch", -2.0))


## louder the harder he lands; a drop from high up gets the heavy take
func _on_landed(impact: float) -> void:
	if impact > 5.5:
		play("land_hard", clampf((impact - 5.5) * 1.5, 0.0, 4.0))
	else:
		play("land", clampf((impact - 4.4) * 3.0, -8.0, 0.0))


func _process(delta: float) -> void:
	_t += delta
	# the pause between passes: when it runs out the song comes back from the top, faded in
	if _gap > 0.0:
		_gap -= delta
		if _gap <= 0.0:
			_gap = 0.0
			_music.volume_db = -40.0
			_music.play()
			create_tween().tween_property(_music, "volume_db", float(_music.get_meta("db")), MUSIC_IN)
	var d: AudioStreamPlayer = _beds.get("drone")
	if d != null and d.has_meta("live"):
		# the drone's 8 s loop over the floodplain (ambience.gd): nearer on the front half of it
		d.volume_db = -6.0 + 4.0 * sin(_t / 8.0 * TAU)

