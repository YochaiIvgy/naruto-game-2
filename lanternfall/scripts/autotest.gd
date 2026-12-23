extends Node
## Plays through every move with fake key presses, measures it and takes pictures.
var main: Node
var p: Player
var tiles: Array[Image] = []
var fails := 0


func hold(names: Array) -> void:
	for a in ["fwd", "back", "left", "right", "jump", "sprint", "dash", "roll"]:
		if a in names: Input.action_press(a)
		else: Input.action_release(a)


func sec(t: float) -> void:
	await get_tree().create_timer(t).timeout


func tap(a: String, t := 0.05) -> void:
	Input.action_press(a); await sec(t); Input.action_release(a)


func snap(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(640, 360)
	im.convert(Image.FORMAT_RGB8)
	tiles.append(im)
	print("   [pic %d] %s" % [tiles.size(), label])


func check(n: String, ok: bool, info: String) -> void:
	if not ok: fails += 1
	print(("PASS  " if ok else "FAIL  ") + n + "  " + info)


func start(pos: Vector3, yaw: float) -> void:
	hold([])
	p.log_states.clear()
	p.place(pos, yaw)
	main.cam.yaw = yaw
	main.cam.pitch = -0.16
	await sec(0.35)
	main.cam.snap()


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--moves"):
		var snd: Sound = main.sound
		snd._music_t = -1.0; snd.update(0.01, 0.0); await get_tree().process_frame
		var played := snd._music.playing
		snd.music_on = false; snd._music_t = -1.0; snd.update(0.01, 0.0)
		var quiet := not snd._music.playing
		snd.sound_on = false; var muted := AudioServer.is_bus_mute(0)
		snd.sound_on = true; snd.music_on = true
		check("music and sound switches", played and quiet and muted and not AudioServer.is_bus_mute(0), "played %s, silent after %s, all muted %s" % [played, quiet, muted])
	if OS.get_cmdline_user_args().has("--random"):
		p = main.player
		await sec(0.5)
		for n in (11 if OS.get_cmdline_user_args().has("--spot") else 3): await random_play(int(Time.get_ticks_usec()) + n)
		print("RESULT  %d failed" % fails); get_tree().quit(); return
	p = main.player
	main.clock_speed = 0.0
	var w: World = main.world
	p.choose_character("original")
	await start(Vector3(14, 3.3, 80), 0)
	await snap("idle")
	hold(["fwd"]); await sec(0.9)
	check("run", p.h.length() > 7.5, "%.1f m/s" % p.h.length())
	await snap("run")
	hold(["fwd", "sprint"]); await sec(1.3)
	check("sprint", p.h.length() > 15.5, "%.1f m/s" % p.h.length())
	await snap("sprint")
	var y0 := p.global_position.y
	Input.action_press("jump"); await sec(0.22); await snap("jump"); await sec(0.12)
	var y1 := p.global_position.y
	Input.action_release("jump"); await get_tree().physics_frame; Input.action_press("jump"); await sec(0.17); await snap("double jump"); await sec(0.2)
	check("jump + double jump", p.global_position.y - y0 > 4.0, "first %.1f m, both %.1f m" % [y1 - y0, p.global_position.y - y0])
	Input.action_release("jump")
	await tap("dash"); await sec(0.03); await snap("air dash")
	check("air dash", p.log_states.has("DASH"), "")
	await sec(1.2)

	await start(Vector3(-6.0, 5.4, 224.6), -PI * 0.5)
	main.cam.yaw = -PI * 0.5
	hold(["fwd", "sprint"]); await sec(0.25)
	await tap("jump", 0.16)
	hold(["fwd", "sprint", "left"]); await sec(0.30)
	await snap("wall run"); await sec(0.2)
	check("wall run", p.log_states.has("WALLRUN"), str(p.log_states.keys()))

	await start(Vector3(1.6, 5.4, 226.5), 0)
	hold(["fwd", "sprint"]); await sec(0.50)
	await snap("climb"); await sec(0.45)
	await snap("eave flip"); await sec(0.7)
	check("climb over a roof edge", p.global_position.y > 10.5 and p.log_states.has("VAULT"), "height %.1f  %s" % [p.global_position.y - 5.3, str(p.log_states.keys())])
	await sec(1.6)
	check("keep climbing the tower", p.global_position.y > 17.0, "height %.1f" % (p.global_position.y - 5.3))

	var s: Vector4 = w.spires[11]
	await start(Vector3(s.x, w.height(s.x, s.z + s.w * 1.6 + 6) + 0.2, s.z + s.w * 1.6 + 6), 0)
	hold(["fwd", "sprint"]); await sec(1.0)
	await snap("rock climb")
	var best := 0.0
	for i in 48:
		await sec(0.05)
		best = maxf(best, p.global_position.y) # up there he runs on, and down the other side
		if p.stamina < 1.2 and p.state == Player.S.CLIMB: await tap("jump")
	hold([]); await sec(0.3)
	check("climb a rock spire", best > s.y - 1.5, "reached %.1f of %.1f" % [best, s.y])

	s = w.spires[0]
	await start(Vector3(s.x, s.y + 1.5, s.z), 0)
	hold(["fwd", "sprint"]); await sec(0.5)
	await tap("jump", 0.2); hold(["fwd"]); await sec(0.35)
	hold(["fwd", "jump"]); await sec(1.6)
	check("holding jump just falls", p.state in [Player.S.AIR, Player.S.GROUND, Player.S.ROLL] and (p.velocity.y < -14.0 or p.state != Player.S.AIR), "fall %.1f m/s" % p.velocity.y)

	await start(Vector3(-50, 0.3, 175), PI)
	p.h = Vector3(0, 0, 9)
	hold(["fwd", "sprint"]); await sec(1.1)
	await snap("water run")
	check("water run", p.state == Player.S.WATER, "%.1f m/s" % p.h.length())
	hold([]); await sec(1.4)
	await snap("stands on the water")
	check("stands on the water", p.state == Player.S.WATER and p.h.length() < 0.1 and absf(p.global_position.y) < 0.02, "")
	hold(["fwd", "sprint"]); await sec(1.0)
	check("and runs on", p.state in [Player.S.WATER, Player.S.AIR], "")

	await start(Vector3(53, 26, -60), PI)
	p.h = Vector3(0, 0, 9)
	hold(["fwd", "sprint"])
	for i in 200:
		await get_tree().physics_frame
		if p.state == Player.S.ROLL: break
	await sec(0.12); await snap("landing roll")
	check("landing roll", p.log_states.has("ROLL"), str(p.log_states.keys()))

	await start(Vector3(14, 3.3, 20), 0)
	hold(["fwd", "sprint"]); await sec(0.9)
	hold(["back", "sprint"]); await sec(0.09); await snap("skid turn"); await sec(0.8)
	check("skid turn", p.h.z > 8.0, "%.1f m/s back" % p.h.z)

	if not OS.get_cmdline_user_args().has("--moves"): await random_play(5)
	print("RESULT  %d failed, %.0f fps" % [fails, Performance.get_monitor(Performance.TIME_FPS)])
	var cols := 4
	var rows := ceili(tiles.size() / float(cols))
	var sheet := Image.create(640 * cols, 360 * rows, false, Image.FORMAT_RGB8)
	for i in tiles.size(): sheet.blit_rect(tiles[i], Rect2i(0, 0, 640, 360), Vector2i(i % cols * 640, i / cols * 360))
	sheet.save_jpg(ProjectSettings.globalize_path("res://../test_shots/moves.jpg"), 0.85)
	get_tree().quit()

## Mashes keys to catch getting stuck, falling through or losing control.
func random_play(n: int) -> void:
	var w: World = main.world
	seed(n)
	var bad := 0
	var stuck := 0
	for spot: Vector3 in ([Vector3(-80, 3.4, -20)] as Array[Vector3] if OS.get_cmdline_user_args().has("--spot") else [Vector3(30, 3.4, -30), Vector3(-80, 3.4, -20), Vector3(-330, w.height(-330, 40) + 1, 40), Vector3(330, w.height(330, 0) + 1, 0)] as Array[Vector3]):
		await start(spot, randf() * TAU)
		var from := p.global_position
		var far := 0.0
		for k in 12:
			var keys := ["fwd", "sprint"]
			if randf() < 0.5: keys.append("jump")
			if randf() < 0.3: keys.append("left")
			if randf() < 0.3: keys.append("right")
			if randf() < 0.3: keys.append("dash")
			main.cam.yaw += randf_range(-0.7, 0.7)
			hold(keys); await sec(0.3)
			far = maxf(far, p.global_position.distance_to(from))
			var q := p.global_position
			if not q.is_finite() or q.y < w.height(q.x, q.z) - 1.5: bad += 1
		if far < (6.0 if p.state in [Player.S.CLIMB, Player.S.WALLRUN] else 12.0):
			stuck += 1
			print("   stuck near %s, got %.1f m, state %s, at %s, wall %s" % [from, far, Player.S.keys()[p.state], p.global_position, p.is_on_wall()])
	check("random play stays in the world", bad == 0, "%d bad samples" % bad)
	check("random play never gets stuck", stuck == 0, "%d stuck" % stuck)
