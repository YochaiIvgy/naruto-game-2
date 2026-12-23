extends "res://scripts/standfilm.gd"
## The fabric and the hair from close by: standing, running, sprinting, falling. And his old look next to the new one.


func _ready() -> void:
	p = main.player; main.clock_speed = 0.0; await ticks(30); rig = p.rig
	filming = DisplayServer.get_name() != "headless"
	if filming: c = Camera3D.new(); c.fov = 30; main.hud.hide(); add_child(c)
	if OS.get_cmdline_user_args().has("--costs"): await _costs(); return
	var rows := []; var most := {}; var from := {}
	keys([]); p.place(Vector3(-50, 1.5, 175), PI); main.cam.yaw = PI; main.cam.snap(); await ticks(150)
	for what: String in ["still", "run", "sprint", "fall"]:
		if what == "fall": keys([]); p.place(Vector3(-50, 60, 175), PI)
		else: keys([] if what == "still" else ["fwd"] if what == "run" else ["fwd", "sprint"])
		await ticks(130 if what != "fall" else 100)
		var side := []; var back := []
		for f in 40:
			await get_tree().process_frame
			for k: String in ["cloth", "hair"]: most[k + " " + what] = maxf(most.get(k + " " + what, 0.0), snappedf(rig.loose.swing.get(k, 0.0), 0.1))
			if filming and f % 8 == 0:
				var to: Vector3 = p.shown + Vector3.UP * 0.95; var v := Basis(Vector3.UP, p.facing)
				side.append(await big(to + v * Vector3(3.4, 0.2, -0.6), to, 1.0)); back.append(await big(to + v * Vector3(-1.6, 0.5, 3.0), to, 1.0))
		rows.append(side + back)
	if filming:
		strip(rows, "cloth"); keys([]); p.place(Vector3(-50, 1.5, 175), PI); await ticks(200)
		var row := []; var to: Vector3 = p.shown + Vector3.UP * 0.9
		row.append(await big(to + Vector3(0.8, 0.2, 3.4), to, 1.0))
		for mi in rig.cloth.mat_on: for s in mi.mesh.get_surface_count(): mi.set_surface_override_material(s, null)
		row.append(await big(to + Vector3(0.8, 0.2, 3.4), to, 1.0)); strip([row], "cloth_same")
		for mi in rig.cloth.mat_on: for m in mi.mesh.get_surface_count(): mi.set_surface_override_material(m, null)
		rig.cloth = null; rig.cloth = preload("res://scripts/cloth.gd").new(rig)
		for k in 4: # big ones: two in a sprint on land, two standing
			keys([]); p.place(Vector3(14, 3.4, 60), 0); main.cam.yaw = PI; main.cam.snap(); p.facing = PI
			if k < 2: keys(["fwd", "sprint"])
			await ticks(80 if k < 2 else 560)
			var at: Vector3 = p.shown + Vector3.UP * 0.9; var v := Basis(Vector3.UP, p.facing)
			Engine.time_scale = 0.001; at += rig.global_position - p.shown; c.fov = 34; c.global_position = at + v * ([Vector3(2.4, 0.2, -0.2), Vector3(-1.0, 0.6, 2.3), Vector3(-1.1, 0.1, -2.6), Vector3(2.8, 0.1, 0)][k]); c.look_at(at); c.make_current(); await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_jpg(ProjectSettings.globalize_path("res://../test_shots/cloth_big%d.jpg" % k), 0.93); Engine.time_scale = 1.0
	check("fabric moves with his speed", most.get("cloth sprint", 0.0) > most.get("cloth still", 0.0) + 3.0 and most.get("cloth sprint", 0.0) < 60.0, str(most))
	check("the ripples are on", rig.cloth != null and not rig.cloth.mat_on.is_empty(), "")
	print("RESULT  %d failed" % fails); get_tree().quit()


## How long one picture takes in a sprint, in turns with the moving fabric and with his plain old one.
func _costs() -> void:
	var on: Array = rig.cloth.mat_on; var cloth: Object = rig.cloth; var took := [[], []]; var mats := []
	for mi: MeshInstance3D in on: for m in mi.mesh.get_surface_count(): mats.append([mi, m, mi.get_surface_override_material(m)])
	main.cam.yaw = PI; main.cam.snap()
	for round in 12:
		var plain := round % 2
		rig.cloth = null if plain else cloth
		for x: Array in mats: x[0].set_surface_override_material(x[1], null if plain else x[2])
		p.place(Vector3(14, 3.4, 60), 0); keys(["fwd", "sprint"]); await ticks(40)
		var t := Time.get_ticks_usec()
		for i in 150: await get_tree().process_frame
		took[plain].append((Time.get_ticks_usec() - t) / 150000.0)
	for k in 2: took[k].sort()
	print("RESULT  a picture takes %.2f ms with moving fabric, %.2f ms without: %.0f and %.0f a second" % [took[0][2], took[1][2], 1000.0 / took[0][2], 1000.0 / took[1][2]]); get_tree().quit()
