extends "res://scripts/movefilm.gd"
## Standing up out of the wide stance, standing on a wall, the throw, and everything on water.
const W := 300


func big(from: Vector3, at: Vector3, part := 0.8) -> Image:
	Engine.time_scale = 0.001; at += rig.global_position - p.shown; c.global_position = from; c.look_at(at); c.make_current()
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var h := int(im.get_height() * part); Engine.time_scale = 1.0
	im = im.get_region(Rect2i((im.get_width() - h) / 2, (im.get_height() - h) / 2, h, h)); im.resize(W, W, Image.INTERPOLATE_LANCZOS); return im


func strip(rows: Array, n: String) -> void:
	var wide := 0
	for r: Array in rows: wide = maxi(wide, r.size())
	if wide == 0: return
	out = Image.create(W * wide, W * rows.size(), false, Image.FORMAT_RGB8)
	for r in rows.size(): for i in rows[r].size(): out.blit_rect(rows[r][i], Rect2i(0, 0, W, W), Vector2i(i * W, r * W))
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/%s.jpg" % n), 0.92)


func _ready() -> void:
	p = main.player; main.clock_speed = 0.0; await ticks(30); rig = p.rig
	filming = DisplayServer.get_name() != "headless"
	if filming: c = Camera3D.new(); c.fov = 42; main.hud.hide(); add_child(c)
	await _rise(); await _throw(); await _on_water()
	print("RESULT  %d failed" % fails); get_tree().quit()


func _feet() -> Array: return [rig.socket("footR"), rig.socket("footL")]


func _rise() -> void:
	keys([]); p.place(Vector3(14, 3.4, 84), 0); main.cam.yaw = PI; main.cam.snap(); p.facing = PI; await ticks(20)
	keys(["fwd", "sprint"]); await ticks(50); keys([])
	var rows := [[], [], []]; var slid := 0.0; var was := []; var t := 0.0; var high := []; var most := 0.0; var bones := []
	while t < 9.0:
		await get_tree().process_frame; var dt := get_process_delta_time(); t += dt
		var now := _feet()
		if was and t > 1.5 and dt > 0.004:
			for k in 2: if now[k].y - p.shown.y < 0.125: slid = maxf(slid, Vector2(now[k].x - was[k].x, now[k].z - was[k].z).length() / dt)
		was = now
		if t > 4.5: high.append(rig.socket("handR").y - p.shown.y)
		if filming and rows[0].size() < 10 and t > [1.8, 2.35, 2.5, 2.65, 2.8, 2.95, 3.1, 3.3, 3.6, 6.0][rows[0].size()]:
			var to: Vector3 = p.shown + Vector3.UP * 0.88
			var f := Vector3(-sin(p.facing), 0, -cos(p.facing)); var r := Vector3(-f.z, 0, f.x)
			rows[0].append(await big(to + f * 3.2 + r * 1.2 + Vector3.UP * 0.2, to)); rows[1].append(await big(to - r * 3.4 + Vector3.UP * 0.2, to)); rows[2].append(await big(to - f * 3.4 - r * 0.8 + Vector3.UP * 0.5, to))
	if filming: strip(rows, "stand")
	high.sort()
	check("stands at ease", rig.state == "idle" and rig.calm >= 1.0, "")
	check("a foot on the ground never slides", slid < 0.45 or filming, "%.2f m/s" % slid)
	check("and he keeps moving a little", high[-1] - high[0] > 0.004 and high[-1] - high[0] < 0.09, "hand up and down %.3f m" % (high[-1] - high[0]))
	keys(["fwd"]); await ticks(6); await get_tree().process_frame; await get_tree().process_frame; check("moves off at once", p.h.length() > 2.0 and (filming or rig.calm == 0.0), "%.1f m/s after 0.05 s" % p.h.length()); keys([])
	if not filming: return
	for i in 17:
		var at := Vector3(14, 6.0, -112.0 + i * 12.0); var hit := p._ray(at, at + Vector3(20, 0, 0))
		if hit.is_empty() or absf(hit.normal.y) > 0.3: continue
		var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized(); var a := n.cross(Vector3.UP); var d := (a - n * 0.35).normalized()
		p.place(hit.position + n * 0.55 - Vector3.UP * 1.8, 0.0); main.cam.yaw = atan2(-d.x, -d.z); main.cam.snap(); keys(["fwd", "sprint"]); p.h = d * 16.5; p._go(Player.S.AIR); await ticks(24); keys([]); await ticks(200)
		if not p._stands: continue
		var to: Vector3 = p.shown + Vector3.UP * 0.9 + n * 0.4; var row := []
		for v: Vector3 in [a * 3.2 + n * 1.0, -a * 3.2 + n * 1.0, Vector3.UP * 3.0 + n * 1.6, -Vector3.UP * 3.0 + n * 1.6 + a, a * 2.0 + n * 2.6 + Vector3.UP * 0.5]:
			row.append(await big(to + v, to)); await ticks(40)
		strip([row], "stand_wall"); break


func _throw() -> void:
	var rows := []
	for run in 2:
		keys([]); p.place(Vector3(14, 3.4, 84), 0); main.cam.yaw = 0.0; main.cam.snap(); await ticks(40)
		if run: keys(["fwd", "sprint"]); await ticks(60)
		Input.action_press("jump"); var front := []; var side := []; var t := 0.0; var was: Dictionary = {}; var quick := 0.0; var out_most := 0.0; var uneven := 0.0
		for f in 400:
			await get_tree().process_frame; var dt := get_process_delta_time()
			if p._thrown or p._ride >= 0.0: t += dt
			if t > 0.1 and p._thrown:
				Input.action_release("jump")
				var inv := rig.global_transform.affine_inverse()
				for k: String in ["handR", "handL"]:
					var at: Vector3 = inv * rig.socket(k)
					if was.has(k) and t > 0.3: quick = maxf(quick, at.distance_to(was[k]) / maxf(dt, 0.004))
					was[k] = at
				uneven = maxf(uneven, absf(was["handR"].y - was["handL"].y))
			if filming and front.size() < 9 and t > [0.08, 0.20, 0.30, 0.55, 0.85, 1.15, 1.5, 1.9, 2.25][front.size()]:
				var to: Vector3 = p.shown + Vector3.UP * 0.9; var v := Basis(Vector3.UP, p.facing)
				front.append(await big(to + v * Vector3(-1.2, 0.0, -3.6), to)); side.append(await big(to + v * Vector3(3.8, 0.1, -0.4), to))
			if t > 0.4 and p.state != Player.S.AIR: break
		keys([]); Input.action_release("jump"); rows.append(front); rows.append(side)
		check("the throw: arms move smoothly and stay level", quick < 5.0 and uneven < 0.35, "fastest hand %.1f m/s, one hand higher by %.2f m" % [quick, uneven])
	if filming: strip(rows, "throw")


func _on_water() -> void:
	var rows := [[], [], []]; var at := Vector3(-50, 1.5, 175)
	keys([]); p.place(at, PI); main.cam.yaw = PI; main.cam.snap(); await ticks(120)
	check("lands on the water and stands", p.state == Player.S.WATER and p.h.length() < 0.05 and absf(p.global_position.y) < 0.01 and rig.state == "idle", "%s at %.2f m" % [Player.S.keys()[p.state], p.global_position.y])
	var low := 9.0; var fast := {}
	for what: String in ["walk", "run", "sprint"]:
		keys(["fwd"] + ([] if what == "run" else [what])); await ticks(50 if what == "walk" else 110)
		fast[what] = snappedf(p.h.length(), 0.1)
		for f in 24:
			await get_tree().process_frame
			for q: Vector3 in _feet(): low = minf(low, q.y)
			if filming and f % 6 == 0:
				var to: Vector3 = p.shown + Vector3.UP * 0.8; rows[["walk", "run", "sprint"].find(what)].append(await big(to + Vector3(3.0, 0.5, 2.6), to, 1.0))
	check("walks, runs and sprints on it", p.state == Player.S.WATER and fast["walk"] > 2.0 and fast["run"] > 7.5 and fast["sprint"] > 15.0, str(fast))
	check("his feet do not sink in", low > 0.0, "lowest ankle %.2f m" % low)
	keys([]); var stop := p.global_position; await ticks(110); var row := []
	check("stops and stays up", p.state == Player.S.WATER and p.h.length() < 0.05, "after %.1f m" % stop.distance_to(p.global_position))
	if filming:
		for k in 5:
			var to: Vector3 = p.shown + Vector3.UP * 0.8; row.append(await big(to + Vector3(2.2, 0.7, 3.2), to, 1.0)); await ticks(75)
		row.append(await big(p.shown + Vector3(1.0, 0.9, 1.5), p.shown + Vector3.UP * 0.1, 1.0)); rows.append(row)
	# a fall from high up
	keys([]); p.place(at + Vector3.UP * 26.0, PI); row = []; var down := 0.0
	for f in 260:
		await get_tree().process_frame; low = minf(low, p.global_position.y)
		if p.state == Player.S.WATER:
			down += get_process_delta_time()
			if filming and row.size() < 6 and down > [0.0, 0.08, 0.18, 0.32, 0.55, 0.9][row.size()]: var to: Vector3 = p.shown + Vector3.UP * 0.9; row.append(await big(to + Vector3(3.0, 0.9, 4.2), to, 1.0))
	if filming: rows.append(row); strip(rows, "onwater")
	check("a long fall ends on the water", p.state == Player.S.WATER, "")
	# in and out over beaches
	var beaches := 0; var bad := []; var swaps := 0
	for i in 6000:
		if beaches >= 6: break
		var s := Vector3(randf_range(-250, 250), 0, randf_range(-250, 250)); var d := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var h0: float = main.world.height(s.x, s.z); var h1: float = main.world.height(s.x + d.x * 14, s.z + d.z * 14)
		if h0 < 0.4 or h0 > 3.0 or h1 > -0.8 or main.world.height(s.x + d.x * 7, s.z + d.z * 7) > 1.0: continue
		if not p._ray(s + Vector3.UP * (h0 + 1.0), s + d * 14 + Vector3.UP * 0.8).is_empty() or not p._ray(s + Vector3.UP * 30, s + Vector3.UP * (h0 + 0.5)).is_empty(): continue
		beaches += 1; keys([]); p.place(Vector3(s.x, h0 + 0.2, s.z), 0); main.cam.yaw = atan2(-d.x, -d.z); main.cam.snap(); await ticks(30); keys(["fwd"])
		var log := []; var last := p.state; var n := 0; var deep := 0.0; var drift := false
		for f in 220:
			await ticks(1); deep = minf(deep, p.global_position.y)
			if p.state != last: n += 1; last = p.state; log.append([Player.S.keys()[last], p.global_position.snappedf(0.01), snappedf(main.world.height(p.global_position.x, p.global_position.z), 0.01)])
		drift = p.state != Player.S.WATER
		main.cam.yaw += PI; main.cam.snap()
		for f in 260:
			await ticks(1); deep = minf(deep, p.global_position.y)
			if p.state != last: n += 1; last = p.state
		if n > 12 or deep < -0.35: bad.append([s.snappedf(0.1), n, snappedf(deep, 0.01), drift, Player.S.keys()[p.state], log.slice(0, 7)])
	keys([])
	check("no flicker and no sinking at the water's edge", beaches > 2 and bad.is_empty(), "%d beaches, wrong: %s" % [beaches, bad])
