extends "res://scripts/chaintest.gd"
## Three moves on their own: running into a wall in the air, the speed up and along a wall, and the clone that throws him.
var rig: Hero
var c: Camera3D
var out: Image
var filming := false


func shot(from: Vector3, at: Vector3) -> Image:
	c.global_position = from; c.look_at(at); c.make_current()
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var h := im.get_height()
	im = im.get_region(Rect2i((im.get_width() - h * 7 / 10) / 2, h * 15 / 100, h * 7 / 10, h * 7 / 10)); im.resize(210, 210, Image.INTERPOLATE_LANCZOS); return im


func save(rows: Array, n: String) -> void:
	out = Image.create(210 * 9, 210 * rows.size(), false, Image.FORMAT_RGB8)
	for r in rows.size(): for i in mini(rows[r].size(), 9): out.blit_rect(rows[r][i], Rect2i(0, 0, 210, 210), Vector2i(i * 210, r * 210))
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/%s.jpg" % n), 0.92)


func _ready() -> void:
	p = main.player; main.clock_speed = 0.0; await ticks(30); rig = p.rig
	filming = DisplayServer.get_name() != "headless"
	if filming: c = Camera3D.new(); c.fov = 50; main.hud.hide(); add_child(c)
	if "--spires" in OS.get_cmdline_user_args(): await _spires()
	else: await _walls(); await _speed(); await _stop(); await _clone()
	print("RESULT  %d failed" % fails); get_tree().quit()


## A bare house wall, reached from straight ahead, half from the side, and nearly along it, with and without holding the key.
func _walls() -> void:
	var rows := []; var tried := 0; var caught := 0; var feet := []
	for i in 17:
		if tried >= (4 if filming else 16): break
		var at := Vector3(14, 6.0, -112.0 + i * 12.0)
		var hit := p._ray(at, at + Vector3(20, 0, 0))
		if hit.is_empty() or absf(hit.normal.y) > 0.3: continue
		var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
		var ways := [[-n, true], [(-n + n.cross(Vector3.UP) * 0.9).normalized(), false], [-n, false], [(-n - n.cross(Vector3.UP) * 1.6).normalized(), false]]
		var way: Array = ways[tried % 4]; tried += 1
		keys(["fwd"] if way[1] else []); p.place(hit.position + n * 3.2 - way[0].slide(n) * 2.0 - Vector3.UP * 1.5, 0.0)
		p.h = way[0] * 18.0; p.velocity = p.h + Vector3.UP * 6.0; p.facing = atan2(-p.h.x, -p.h.z); p._go(Player.S.AIR)
		main.cam.yaw = p.facing; main.cam.snap()
		var bits: Array = []; var seen := false; var hits := 0
		for f in 60:
			await get_tree().process_frame
			if p.state == Player.S.VAULT and not seen: tried -= 1; hits = 99 # that was the edge of a roof
			if rig.state == "wallhit":
				seen = true; hits += 1
				if hits > 3 and hits < 14 and (p.state == Player.S.CLIMB or p._hug > 0.0):
					var gap := 9.0
					for k: String in ["footR", "footL"]: gap = minf(gap, (rig.socket(k) - p.shown).dot(p._hit_n) + rig.hit_gap)
					feet.append(snappedf(gap, 0.01))
			if filming and bits.size() < 9 and (seen or (p.global_position - hit.position).dot(n) < 1.6) and f % 3 == 0:
				var to: Vector3 = p.shown + Vector3.UP * 0.9; bits.append(await shot(to + n.cross(Vector3.UP) * 3.0 + n * 3.0 + Vector3.UP * 0.7, to))
			if hits > 25: break
		if hits < 99: caught += int(seen); rows.append(bits)
	keys([])
	if filming: save(rows, "wallhit")
	feet.sort()
	check("catches himself on a wall", tried > 3 and caught == tried, "%d of %d" % [caught, tried])
	check("his feet are on it", not feet.is_empty() and feet[0] > -0.12 and feet[feet.size() / 2] < 0.30, "from %.2f to %.2f m, mostly %.2f" % [feet[0], feet[-1], feet[feet.size() / 2]] if feet else "never")


func _speed() -> void:
	var up := 0.0; var along := 0.0
	for i in 17:
		var at := Vector3(14, 6.0, -112.0 + i * 12.0)
		var hit := p._ray(at, at + Vector3(20, 0, 0))
		if hit.is_empty() or absf(hit.normal.y) > 0.3: continue
		var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
		for way in 2:
			var d: Vector3 = -n if way == 0 else (n.cross(Vector3.UP) - n * 0.35).normalized()
			keys([]); p.place(hit.position + n * 0.55 - Vector3.UP * (2.0 if way == 0 else 1.5), 0.0); main.cam.yaw = atan2(-d.x, -d.z); main.cam.snap(); keys(["fwd", "sprint"]); p.h = d * 16.5; p._go(Player.S.AIR)
			for f in 60:
				await ticks(1)
				if way == 0 and p.state == Player.S.CLIMB: up = maxf(up, p.velocity.y)
				if way == 1 and p.state == Player.S.WALLRUN: along = maxf(along, p.h.length())
		if filming: break
	keys([])
	check("walls are as fast as the ground", up > 16.0 and along > 16.0 or filming, "up %.1f, along %.1f, ground %.1f m/s" % [up, along, Player.SPRINT])


## Space tapped, held as long as people hold a normal jump, and held long: standing and running.
func _clone() -> void:
	var high := []; var rows := []; var held := []; var t_first := 0
	for what: Array in [[0.05, false], [0.20, false], [0.60, false], [0.60, true]]:
		keys([]); p.place(Vector3(14, 3.4, 84), 0); main.cam.yaw = 0.0; main.cam.snap(); await ticks(40)
		if what[1]: keys(["fwd", "sprint"]); await ticks(60)
		var y0 := p.global_position.y; var top := 0.0; var bits: Array = []; var off := 9.0; var seen := 0
		Input.action_press("jump"); var ms := 0.0
		for f in 190:
			await get_tree().process_frame; ms += get_process_delta_time()
			if ms > what[0]: Input.action_release("jump")
			top = maxf(top, p.global_position.y - y0)
			if p._ride >= 0.05 and p._twin_t > 0.04: # are its hands under his feet?
				seen += 1; off = 0.0
				for k in 2: off = maxf(off, (p.twin.socket(["handR", "handL"][k]) as Vector3).distance_to(rig.socket(["footR", "footL"][k])))
				held.append(snappedf(off, 0.01))
			if filming and what[0] > 0.5 and bits.size() < 9 and p._t > 0.20 and f % 2 == 0:
				var to: Vector3 = p.shown + Vector3.UP * -0.1; bits.append(await shot(to + Vector3(4.6, 0.6, -1.6), to))
			if f > 20 and p.state == Player.S.GROUND: break
		high.append(snappedf(top, 0.1)); if bits: rows.append(bits)
		if what[0] < 0.3: t_first += seen
	keys([])
	if filming: save(rows, "clone")
	held.sort()
	check("a short Space is the jump he knows", t_first == 0 and high[0] < 3.0 and high[1] < 5.0, "heights %s m" % [high])
	check("a long one is a throw", high[2] > 18.0 and high[3] > 18.0, "%s m" % [high.slice(2)])
	check("he stands on the clone's hands", held.size() > 4 and held[held.size() * 8 / 10] < 0.30, "hand to ankle %s m" % [held])
	check("and the clone is gone again", p._twin_t < 0.0 and not p.twin.visible, "")


## Lets go of the keys on a wall, running along it both ways and running up it: he has to stop, stay, and stand upright on it.
func _stop() -> void:
	var rows := []; var ran := 0; var stayed := 0; var tilt := []; var feet := []; var way_on := []; var bad := []; var went_on := 0
	for i in 17:
		if ran >= (3 if filming else 12): break
		var at := Vector3(14, 6.0, -112.0 + i * 12.0)
		var hit := p._ray(at, at + Vector3(20, 0, 0))
		if hit.is_empty() or absf(hit.normal.y) > 0.3: continue
		var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
		var way: int = ran % 3; var a := n.cross(Vector3.UP) * (1.0 if way == 0 else -1.0)
		var d := (a - n * 0.35).normalized() if way < 2 else -n
		keys([]); p.place(hit.position + n * 0.55 - Vector3.UP * 1.8, 0.0); main.cam.yaw = atan2(-d.x, -d.z); main.cam.snap(); keys(["fwd", "sprint"]); p.h = d * 16.5; p._go(Player.S.AIR)
		var on := 0
		for f in 40:
			await ticks(1)
			if p.state in [Player.S.WALLRUN, Player.S.CLIMB]: on += 1
			if on >= 14: break
		if on < 14: continue
		ran += 1; keys([])
		var bits: Array = []; var from := p.global_position; var spot := Vector3.ZERO
		for f in 110:
			await get_tree().process_frame
			if filming and bits.size() < 9 and f % 5 == 0:
				var to: Vector3 = p.shown + Vector3.UP * 0.9 + n * 0.3; bits.append(await shot(to + a * 3.4 + n * 2.2 + Vector3.UP * 0.9, to))
			if f == 80: spot = p.global_position
		await ticks(120)
		rows.append(bits)
		var still: bool = p._stands and p.global_position.distance_to(spot) < 0.03 and rig.state == "wallstand"
		if not still: bad.append([Player.S.keys()[p.state], rig.state, p.global_position.snappedf(0.1)]); continue
		stayed += 1; way_on.append(snappedf(from.distance_to(p.global_position), 0.1))
		var up: Vector3 = (rig.skel.to_global(rig.skel.get_bone_global_pose(rig._bone("Head")).origin) - (rig.socket("footR") + rig.socket("footL")) * 0.5).normalized()
		tilt.append(roundi(rad_to_deg(up.angle_to(p._n))))
		for k: String in ["footR", "footL"]: feet.append(snappedf((rig.socket(k) - p.shown).dot(p._n) + rig.hit_gap, 0.01))
		keys(["fwd", "sprint"]); await ticks(12); went_on += int(p.state in [Player.S.WALLRUN, Player.S.CLIMB, Player.S.VAULT] and p.velocity.length() > 6.0 or p.state == Player.S.VAULT)
	keys([])
	if filming: save(rows, "wallstand")
	tilt.sort(); feet.sort(); way_on.sort()
	check("stops and stays on the wall", ran > 2 and stayed == ran, "%d of %d, needs %s m to stop %s" % [stayed, ran, way_on, bad])
	check("stands upright on it", not tilt.is_empty() and tilt[-1] < 22, "degrees off straight out %s" % [tilt])
	check("with both feet on it", not feet.is_empty() and feet[0] > 0.0 and feet[-1] < 0.22, "ankles %s m from the wall" % [feet])
	check("and runs on from there", went_on == stayed, "%d of %d" % [went_on, stayed])


## Holds forward against every rock spire, four sides each: he has to come out on top.
func _spires() -> void:
	var up := 0; var tries := 0; var bad := []
	for i: int in [11, 5, 7, 9]:
		var s: Vector4 = main.world.spires[i]
		for side in 2:
			var d := Vector3.FORWARD.rotated(Vector3.UP, side * PI * 0.5 + i)
			var at := Vector3(s.x, 0, s.z) - d * (s.w * 1.6 + 6)
			keys([]); p.place(Vector3(at.x, maxf(main.world.height(at.x, at.z), 0.0) + 0.3, at.z), 0); main.cam.yaw = atan2(-d.x, -d.z); main.cam.snap(); await ticks(20)
			keys(["fwd", "sprint"]); tries += 1
			var way := []; var ok := false; var t := 0
			while t < 440 and not ok:
				t += 4; await ticks(4); ok = p.global_position.y > s.y - 1.5
				var now := "%s%s" % [Player.S.keys()[p.state], "*" if p._stands else ""]
				if way.is_empty() or way[-1][0] != now: way.append([now, snappedf(p.global_position.y, 0.1)])
			up += int(ok)
			if not ok: print("   ", [i, side, snappedf(s.y, 0.1), way.slice(0, 14)]); bad.append([i, side, snappedf(s.y, 0.1), way.slice(0, 14)])
	keys([]); check("climbs the rock spires", up == tries, "%d of %d" % [up, tries])
