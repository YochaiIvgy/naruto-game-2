extends Node
## Films each move as a strip, left to right through time, and measures how much the body turns.
const N := 10
const D := 1.0 / 60.0
var main: Node
var cast := []
var rows: Array[Image] = []
var c: Camera3D
var view := PI * 0.70


func _ready() -> void:
	main.clock_speed = 0.0; main.hud.visible = false
	main.player.set_physics_process(false); main.player.set_process(false); main.cam.set_process(false)
	c = Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(c)
	var at := Vector3(0, 400, 0)
	var m := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = Vector3(60, 0.2, 14); m.mesh = box
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.62, 0.64, 0.66); m.material_override = mat
	add_child(m); m.global_position = at - Vector3.UP * 0.1
	for i in N:
		var h := Hero.new(); h.code = "2nrt"; add_child(h); h.global_position = at + Vector3((i - (N - 1) * 0.5) * 1.5, 0, 0); cast.append(h)
	c.global_position = at + Vector3(0, 1.05, 6); c.look_at(at + Vector3(0, 0.95, 0)); c.make_current(); c.size = N * 1.54 * 9.0 / 16.0
	if DisplayServer.get_name() == "headless":
		for w: String in ["tap", "half", "held", "jump", "zip", "stop", "stance"]: _measure(w)
		print("measured"); get_tree().quit(); return
	for v: float in [PI * 0.70, -PI * 0.5, PI]:
		view = v
		await _sheet("legs_%d" % (2 if v == PI else int(v < 0)), ["tapland", "heldland", "zigzag", "walls", "trunk", "cling"])
		await _sheet("air_%d" % int(v < 0), ["tap", "half", "held", "jump", "zip"])
		await _sheet("ground_%d" % int(v < 0), ["stop", "turnrun", "hill", "stance", "round"])
	print("poses saved"); get_tree().quit()


func _sheet(name: String, what: Array) -> void:
	rows.clear()
	for w: String in what:
		for i in N: _play(cast[i], w, i)
		if view > 0.0: _measure(w)
		await get_tree().process_frame
		for k in 3: await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		var tall := im.get_height(); var wide := im.get_width(); var band := int(tall * 2.4 / c.size)
		im = im.get_region(Rect2i(0, (tall - band) / 2, wide, band)); im.resize(1600, int(1600.0 * band / wide)); rows.append(im)
	var out := Image.create(1600, rows[0].get_height() * rows.size(), false, Image.FORMAT_RGB8)
	for i in rows.size(): out.blit_rect(rows[i], Rect2i(Vector2i.ZERO, rows[i].get_size()), Vector2i(0, i * rows[0].get_height()))
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/poses_%s.jpg" % name), 0.9)


func _run(h: Hero, t: float) -> void:
	h.set_state("move", 0.1); h.speed = 14.0
	for k in int(t * 60): h.animate(D)


## Plays the same move on everybody, and stops each one a bit later than the one before.
func _play(h: Hero, what: String, i: int, each := Callable()) -> void:
	h.rotation.y = view; h.vary._rng.seed = 21; h.vary.fixed = -1; h.vary.playing = ""; h.vary._shown.clear(); h.vary._melt = 1.0
	h._land = 0.0; h.speed = 0.0; h.vy = 0.0; h.accel = 0.0; h.turn = 0.0; h.slope = Vector2.ZERO; h.look = Vector2.ZERO; h.step_u = -1.0; h.side = 1.0; h.kick_lean = Vector2.ZERO; h.hop_tilt = 0.0
	h.near = 9.0; h.swing = 0.0; h.push = -1.0; h.reach = 1.0; h.lean_to = 0.0; h.zip = 0.0
	h.state = ""; h.set_state("idle", 0.01)
	for k in 20: h.animate(D)
	match what:
		"jump":
			_run(h, 0.55); h.vy = 14.0; h.set_state("jump", 0.06)
			for k in i * 6 + 2:
				h.vy -= 30.0 * D; h.set_state("jump" if h.vy > -2.0 else "fall", 0.1); h.animate(D); if each: each.call(h)
		"tap", "half", "held", "tapland", "heldland":
			h.load_up = {"tap": 0.0, "half": 0.5, "held": 1.0, "tapland": 0.0, "heldland": 1.0}[what]; h.vary._led = false
			h.set_state("perch", 0.05)
			for k in 6: h.animate(D)
			h.vy = 30.0 + 20.0 * h.load_up; var top := h.vy; h.world_vel = Vector3(0, h.vy, -32); h.fresh_leap()
			var air := int(2.0 * top / 42.0 * 60.0)
			var stop: int = int(i * air / 9.0) + 3 if not what.ends_with("land") else air + [-14, -7, -2, 1, 4, 8, 13, 19, 26, 60][i]
			for k in stop:
				if k >= air:
					h.near = 9.0; h.set_state("perch", 0.05); h.animate(D)
					if each: each.call(h)
					continue
				if what.ends_with("land"): h.near = (air - k) * D
				h.vy -= 42.0 * D; h.world_vel = Vector3(0, h.vy, -32); h.set_state("leap" if h.vy > -18.0 else "fall" if h.vy > -24.0 else "dive", 0.05); h.animate(D); if each: each.call(h)
		"leap":
			_run(h, 0.55); h.set_state("perch", 0.05)
			for k in 5: h.animate(D)
			h.vy = 29.0
			for k in i * 9 + 2:
				h.vy -= 42.0 * D; h.set_state("leap" if h.vy > -18.0 else "fall", 0.05); h.animate(D); if each: each.call(h)
		"zip":
			h.hop_len = 0.5; h.hop_tilt = 0.0; h.zip = lerpf(-1.0, 1.0, i / float(N - 1)); h.set_state("hop", 0.05)
			for k in 14:
				if h.state_t >= h.hop_len: h.set_state("perch", 0.05)
				h.animate(D); if each: each.call(h)
		"zigzag": # to the right off the left foot, a touch, to the left off the right foot, a touch, to the right
			var k := 0; var shot: int = [4, 9, 15, 18, 21, 26, 32, 36, 39, 44][i]
			for leg in 3:
				h.push = -1.0 if leg % 2 == 0 else 1.0; h.reach = -h.push; h.zip = -h.push; h.hop_len = 0.28; h.lean_to = 0.0; h.hop_tilt = 0.0
				h.state = ""; h.set_state("swoop", 0.05)
				for q in 17:
					h.animate(D); if each: each.call(h)
					k += 1; if k >= shot: return
				h.kick_lean = Vector2.ZERO; h.set_state("kick", 0.03)
				for q in 3:
					h.animate(D); if each: each.call(h)
					k += 1; if k >= shot: return
		"trunk":
			h.side = 1.0 if i < 6 else -1.0; h.lean_to = 57.0 * h.side; h.push = -h.side; h.reach = h.side; h.zip = 0.3 * h.side; h.hop_len = 0.35; h.set_state("hop", 0.05)
			for k in 21: h.animate(D); if i == 0 and k == 17: return
			h.set_state("trunk", 0.05)
			for k in [0, 1, 4, 9, 40, 100, 1, 6, 40, 100][i]: h.animate(D); if each: each.call(h)
		"walls":
			var wall: float = [1, 1, 1, -1, -1, -1, 0, 0, 0, 0][i]
			h.side = wall if wall else 1.0; h.lean_to = 57.0 * wall; h.push = -h.side; h.reach = h.side; h.hop_len = 0.28; h.set_state("swoop", 0.05)
			for k in 17: h.animate(D); if i % 3 == 0 and i < 9 and k == 14: return
			h.kick_lean = Vector2(absf(wall), 0.0 if wall or i > 7 else 0.8); h.set_state("kick", 0.03)
			for k in 1 + i % 3: h.animate(D)
		"cling":
			h.set_state("climb", 0.1); h.speed = 10.0
			for k in 20 + i: h.animate(D)
			h.set_state("cling", 0.1)
			for k in i * 5: h.animate(D)
		"touch":
			if i < 3: h.kick_lean = [Vector2(1, 0.2), Vector2(0, 0), Vector2(0.6, 0.6)][i]; h.set_state("kick", 0.03); for k in 4: h.animate(D)
			elif i < 6:
				h.set_state("trunk", 0.05); h.side = 1.0 if i != 4 else -1.0
				for k in [5, 40, 90][i - 3]: h.animate(D)
			elif i < 8: h.set_state("cling", 0.05); for k in 30 + i: h.animate(D)
			else: h.set_state("wallrun", 0.05); h.speed = 14.0; for k in 20 + i * 3: h.animate(D)
		"stop":
			_run(h, 0.55)
			for k in i * 4 + 1:
				var was := h.speed; h.speed = maxf(0.0, h.speed - 60.0 * D); h.accel = lerpf(h.accel, clampf((h.speed - was) / D, -40, 40), 0.13)
				if h.speed <= 0.7: h.set_state("idle", 0.2)
				h.animate(D); if each: each.call(h)
		"turnrun": h.turn = [0.0, 1.0, 2.0, 3.0, 4.0, 0.0, -1.0, -2.0, -3.0, -4.0][i]; h.swing = h.turn * 0.8; h.look = Vector2(h.turn * 12.0, 0); _run(h, 0.9)
		"hill": h.slope = Vector2(0, [0.0, 0.3, 0.7, 1.1, 1.5, 0.0, -0.3, -0.7, -1.1, -1.5][i]); _run(h, 0.9 + (i % 5) * 0.05)
		"stance":
			h.set_state("hop", 0.05); h.hop_len = 0.2
			for k in 12: h.animate(D)
			h.set_state("perch", 0.05)
			for k in [2, 5, 9, 14, 20, 30, 60, 120, 200, 320][i]: h.animate(D); if each: each.call(h)
		"round":
			h.set_state("perch", 0.05)
			for k in 60: h.animate(D)
			for k in i * 3: h.look = Vector2(70, 0); h.step_dir = 1.0; h.step_u = -1.0 if k < 6 else (k - 6) / 21.0; h.animate(D)


func _measure(what: String) -> void:
	if what in ["touch", "turnrun", "hill", "walls", "cling"]: return
	var h: Hero = cast[N - 1]
	var low := [999.0, 999.0]; var high := [-999.0, -999.0]; var last := []; var most := [0.0, "", 0.0]; var foot := [0.0]
	var see := func(x: Hero) -> void:
		var s := x.skel
		var spot := func(k: String) -> Vector3: return x.to_local(s.to_global(s.get_bone_global_pose(x._bone(k)).origin))
		for n in 2:
			var d: Vector3 = spot.call(["RightUpLeg", "RightArm"][n]) - spot.call(["LeftUpLeg", "LeftArm"][n])
			var a := rad_to_deg(atan2(-d.z, d.x)); low[n] = minf(low[n], a); high[n] = maxf(high[n], a)
		foot[0] = maxf(foot[0], 0.0)
		var now := []
		for b: int in x.vary._bones: now.append(s.get_bone_pose_rotation(b))
		if last:
			for i in now.size():
				var a: float = rad_to_deg(last[i].angle_to(now[i]))
				if a > 14.0 and OS.get_cmdline_user_args().has("--snaps"): print("   snap %s %.2f %s %d deg, melt %.2f len %.2f twin %s, clip pose moved %d" % [x.vary.playing, x.state_t, s.get_bone_name(x.vary._bones[i]), a, x.vary._melt, x.vary._melt_len, x.vary._twin, rad_to_deg(x.get_meta("src", x.vary._shown)[i].angle_to(x.vary._shown[i]))])
				if a > most[0]: most[0] = a; most[1] = s.get_bone_name(x.vary._bones[i]); most[2] = x.state_t
		last.assign(now); x.set_meta("src", x.vary._shown.duplicate())
	_play(h, what, N - 1, see)
	print("%s: hips turn %d to %d, shoulders %d to %d degrees; fastest joint %d degrees in one frame (%s, %.2f s into %s)" % [what, low[0], high[0], low[1], high[1], most[0], most[1], most[2], h.state])
