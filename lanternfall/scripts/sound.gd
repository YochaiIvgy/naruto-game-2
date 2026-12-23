class_name Sound
extends Node
## Every sound is synthesised at start-up, so there are no audio files to manage.

const RATE := 22050
var _s := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _wind: AudioStreamPlayer
var _music_t := 6.0
var music_on := true: set = _set_music
var sound_on := true: set = _set_sound
var _music: AudioStreamPlayer      # the strings have their own player, so they can stop at once
const PREFS := "user://sound.json"


func _set_music(on: bool) -> void:
	music_on = on
	if _music and not on: _music.stop()
	_keep()


func _set_sound(on: bool) -> void:
	sound_on = on
	AudioServer.set_bus_mute(0, not on)
	_keep()


func _keep() -> void:
	if OS.get_cmdline_user_args().is_empty(): FileAccess.open(PREFS, FileAccess.WRITE).store_string(JSON.stringify({"music": music_on, "sound": sound_on}))


func _ready() -> void:
	_s["step"] = _noise(0.07, 900, 60.0, 0.5)
	_s["land"] = _noise(0.22, 420, 22.0, 0.9)
	_s["jump"] = _noise(0.20, 1500, 16.0, 0.35, 900.0)
	_s["flip"] = _noise(0.36, 1200, 9.0, 0.40, 2200.0)
	_s["dash"] = _noise(0.42, 700, 8.0, 0.75, 3800.0)
	_s["roll"] = _noise(0.34, 500, 9.0, 0.55)
	_s["skid"] = _noise(0.28, 2300, 10.0, 0.4)
	_s["vault"] = _noise(0.16, 900, 20.0, 0.45, 600.0)
	_s["open"] = _noise(0.26, 600, 12.0, 0.6, 1400.0)
	_s["splash"] = _noise(0.50, 2600, 8.0, 0.6, -1700.0)
	_s["snap"] = _noise(0.26, 900, 12.0, 0.65, 3200.0)
	_s["leap"] = _noise(0.55, 500, 6.5, 0.85, 3000.0)
	_s["poof"] = _noise(0.34, 800, 10.0, 0.9, 1500.0)
	_s["thunk"] = _noise(0.18, 330, 24.0, 1.1)
	_s["rustle"] = _noise(0.34, 4200, 10.0, 0.30)
	_s["chime"] = _pluck(880.0, 1.6, 0.997)
	_s["pluck"] = _pluck(220.0, 2.4, 0.9965)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_wind = AudioStreamPlayer.new()
	var w := _noise(3.0, 420, 0.0, 0.5)
	w.loop_mode = AudioStreamWAV.LOOP_PINGPONG
	w.loop_end = int(RATE * 3.0) - 1
	_wind.stream = w
	_wind.volume_db = -60.0
	add_child(_wind)
	_wind.play()
	_music = AudioStreamPlayer.new()
	add_child(_music)
	var f := FileAccess.open(PREFS, FileAccess.READ)
	if f and OS.get_cmdline_user_args().is_empty():
		var got: Variant = JSON.parse_string(f.get_as_text())
		if got is Dictionary:
			var m: bool = got.get("music", true); var a: bool = got.get("sound", true)
			music_on = m; sound_on = a


func _wav(d: PackedFloat32Array) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(d.size() * 2)
	for i in d.size(): b.encode_s16(i * 2, int(clampf(d[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	return w


func _noise(sec: float, cutoff: float, decay: float, gain: float, sweep := 0.0) -> AudioStreamWAV:
	var n := int(sec * RATE)
	var d := PackedFloat32Array()
	d.resize(n)
	var a := 0.0
	var b := 0.0
	for i in n:
		var t := float(i) / RATE
		var c := clampf(TAU * maxf(80.0, cutoff + sweep * sin(PI * t / sec)) / RATE, 0.0, 0.9)
		a += (randf_range(-1, 1) - a) * c
		b += (a - b) * c
		var env := exp(-t * decay) * minf(1.0, t * 120.0) * (minf(1.0, (sec - t) * 40.0) if decay > 0.0 else 1.0)
		d[i] = b * env * gain * 2.6
	return _wav(d)


func _pluck(freq: float, sec: float, damp: float) -> AudioStreamWAV:
	var per := int(RATE / freq)
	var buf := PackedFloat32Array()
	for i in per: buf.append(randf_range(-0.6, 0.6))
	var d := PackedFloat32Array()
	var n := int(sec * RATE)
	d.resize(n)
	for i in n:
		var k := i % per
		var v := buf[k]
		buf[k] = (v + buf[(k + 1) % per]) * 0.5 * damp
		d[i] = v * minf(1.0, float(n - i) / 2000.0)
	return _wav(d)


func play(n: String, pitch := 1.0, db := 0.0) -> void:
	var p := _pool[_i]
	_i = (_i + 1) % _pool.size()
	p.stream = _s[n]
	p.pitch_scale = maxf(pitch, 0.1)
	p.volume_db = db - 6.0
	p.play()


func update(dt: float, speed: float) -> void:
	_wind.volume_db = lerpf(_wind.volume_db, lerpf(-38.0, -11.0, clampf(speed / 26.0, 0.0, 1.0)), 1.0 - exp(-dt * 4.0))
	_wind.pitch_scale = 0.8 + clampf(speed / 40.0, 0.0, 0.8)
	if not music_on: return
	_music_t -= dt
	if _music_t < 0.0: # sparse, random string notes
		var scale := [0, 2, 3, 7, 8, 12, 14, 15]
		_music.stream = _s["pluck"]
		_music.pitch_scale = pow(2.0, scale[randi() % scale.size()] / 12.0)
		_music.volume_db = -17.0
		_music.play()
		_music_t = [0.45, 0.9, 0.9, 1.8, 3.6, 5.5].pick_random()
