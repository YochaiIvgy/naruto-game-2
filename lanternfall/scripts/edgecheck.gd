extends "res://scripts/chaintest.gd"
## Roof edges: the flip over them when he runs up a wall, and E landing on the wall below them.
var rig: Hero
var c: Camera3D


func _ready() -> void:
	p = main.player; main.clock_speed = 0.0; await ticks(20); rig = p.rig
	var filming := DisplayServer.get_name() != "headless"
	if OS.get_cmdline_user_args().has("--count"): await _count(); return
	if OS.get_cmdline_user_args().has("--sides"): await _sides(filming)
	else: await _eaves(filming)


## Running straight up houses with a roof sticking out: he swings out round the edge and has to turn over once on the way.
func _eaves(filming: bool) -> void:
	var flips := 0; var turned := 0; var vaults := 0; var rows := 0; var most := []
	var out := Image.create(1680, 630, false, Image.FORMAT_RGB8)
	if filming: c = Camera3D.new(); c.fov = 50; add_child(c)
	for i in 17:
		for s: float in [1.0, -1.0]:
			if filming and rows >= 3: break
			var at := Vector3(14 * s, 6.0, -112.0 + i * 12.0)
			var hit := p._ray(at, at + Vector3(20 * s, 0, 0))
			if hit.is_empty() or absf(hit.normal.y) > 0.3: continue
			var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
			keys([]); p.place(hit.position + n * 1.0 - Vector3.UP * 2.0, 0.0)
			main.cam.yaw = atan2(n.x, n.z); main.cam.snap(); keys(["fwd", "sprint"]); p.h = -n * 12.0; p.velocity = p.h + Vector3.UP * 4.0; p._go(Player.S.AIR)
			var over := false; var sum := 0.0; var was_up := Vector3.ZERO; var bits: Array[Image] = []; var after := 0
			for f in 150:
				await get_tree().process_frame
				var now: bool = p.state == Player.S.VAULT and p._path_flip
				if p.state == Player.S.VAULT and not p._path_flip and f < 149 and not over: vaults += 1; break
				if now or (over and after < 6):
					if now and not over: over = true
					if not now: after += 1
					var sk := rig.skel
					var up: Vector3 = (sk.to_global(sk.get_bone_global_pose(rig._bone("neck")).origin) - sk.to_global(sk.get_bone_global_pose(rig._bone("Hips")).origin)).normalized()
					if was_up != Vector3.ZERO: sum += rad_to_deg(was_up.signed_angle_to(up, n.cross(Vector3.UP)))
					was_up = up
					if filming and bits.size() < 8 and (bits.is_empty() or f % 4 == 0):
						var to: Vector3 = p.shown + Vector3.UP * 0.9
						c.global_position = to + n.cross(Vector3.UP) * 4.4 + n * 2.6 + Vector3.UP * 0.5; c.look_at(to); c.make_current()
						await RenderingServer.frame_post_draw
						var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var h := im.get_height()
						im = im.get_region(Rect2i((im.get_width() - h * 7 / 10) / 2, h * 15 / 100, h * 7 / 10, h * 7 / 10)); im.resize(210, 210, Image.INTERPOLATE_LANCZOS); bits.append(im)
				elif over: break
			if over: flips += 1; turned += int(absf(sum) > 300.0); most.append(roundi(sum))
			if filming and over:
				for k in bits.size(): out.blit_rect(bits[k], Rect2i(0, 0, 210, 210), Vector2i(k * 210, rows * 210))
				rows += 1; out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/eaves.jpg"), 0.92)
	keys([])
	check("flips over the roof edge", flips > 3 and turned == flips or filming, "%d of %d turned right over, degrees %s; %d plain ledges" % [turned, flips, most, vaults])
	print("RESULT  %d failed" % fails); get_tree().quit()


## E at every edge of the town he can fly along: does he plant his feet on the wall below it, and does he get away from there?
func _sides(filming: bool) -> void:
	if filming: c = Camera3D.new(); c.fov = 50; add_child(c)
	var out := Image.create(1680, 630, false, Image.FORMAT_RGB8); var rows := 0
	var good := 0; var stood := 0; var left := 0; var why := {}; var seen := {}; var all: Array = []
	for at: Vector3 in [Vector3(14, 3.4, 84), Vector3(14, 3.4, 40), Vector3(14, 3.4, 0), Vector3(14, 3.4, -40)]:
		keys([]); p.place(at, 0); p.lit = true
		for k in 90: main.cam.yaw += 0.07; await ticks(1)
		for from: Dictionary in [main.world.perches, p.edges.found, main.world.extras]:
			for cell: Array in from.values():
				for q: Array in cell:
					if q[1] == World.P.TOP and q.size() > 4 and (q[4] as Vector3).length() > 0.5 and q[0].distance_to(at) < 45.0 and not seen.has(q[0]): seen[q[0]] = true; all.append(q)
	var tried := 0
	for q: Array in all:
		if good >= (3 if filming else 14) or tried > 500: break
		for s: float in [1.0, -1.0]:
			var n: Vector3 = ((q[4] as Vector3) * Vector3(1, 0, 1)).normalized(); var go := n.cross(Vector3.UP) * s
			var a: Vector3 = q[0] - go * 13.0 + n * 3.0 + Vector3.UP * 0.5
			tried += 1
			if not p._ray(a, a - Vector3.UP * 0.5).is_empty() or not p._ray(a + Vector3.UP, q[0] + n * 1.2).is_empty(): continue
			keys([]); p.place(a, 0.0); p.h = go * 26.0; p.velocity = p.h + Vector3.UP * 8.0; p.lit = true; p._leaping = true; p._t = 0.2; p.state = Player.S.AIR
			var look := (go + n * 0.25).normalized(); main.cam.yaw = atan2(-look.x, -look.z); main.cam.pitch = -0.16; main.cam.snap(); p.facing = main.cam.yaw
			var no: String = p._why_not(q); why[no] = why.get(no, 0) + 1
			if no != "good": continue
			good += 1; p.target = q; p.target_t = 9.0; p._start_hop(true); p._holding = true; p.charge = 0.0; p._held = -9.0; Input.action_press("launch")
			var bits: Array[Image] = []; var was := Vector3.ZERO; var on := false
			for f in 110:
				await get_tree().process_frame
				if p.state == Player.S.PERCH:
					if not on: on = true; was = p.global_position; stood += int(p._perch[1] == World.P.TRUNK and not p._ray(was + Vector3.UP, was + Vector3.UP - p._n * 0.9).is_empty())
					if p._t > 0.25: Input.action_release("launch"); p._holding = false
				if filming and bits.size() < 8 and (on or p._path_len - p._t < 0.30) and f % 4 == 0:
					var to: Vector3 = p.shown + Vector3.UP * 0.8; c.global_position = to - go * 3.4 + n * 3.4 + Vector3.UP * 0.8; c.look_at(to); c.make_current()
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var h := im.get_height()
					im = im.get_region(Rect2i((im.get_width() - h * 7 / 10) / 2, h * 15 / 100, h * 7 / 10, h * 7 / 10)); im.resize(210, 210, Image.INTERPOLATE_LANCZOS); bits.append(im)
				if on and p.state == Player.S.AIR and p._t > 0.25: break
			Input.action_release("launch")
			left += int(on and p.global_position.distance_to(was) > 5.0)
			if filming:
				for i in bits.size(): out.blit_rect(bits[i], Rect2i(0, 0, 210, 210), Vector2i(i * 210, rows * 210))
				rows += 1; out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/sides.jpg"), 0.92)
			break
	print("   ", all.size(), " edges, ", why)
	check("E lands on the wall below an edge", good > 2 and stood == good, "%d of %d" % [stood, good])
	check("and gets away from there", left == good, "%d of %d" % [left, good])
	print("RESULT  %d failed" % fails); get_tree().quit()


## Where E comes down all over town: on top, in a treetop, on a trunk, on a wall below an edge. And why a wall was not taken.
func _count() -> void:
	var got := {}; var why := {}; var flights := 0; var off := 0.0
	var rng := RandomNumberGenerator.new(); rng.seed = 4
	for start: Vector3 in [Vector3(14, 3.4, 84), Vector3(14, 3.4, 20)]:
		keys([]); p.place(start, 0); turn_to(Vector3(20, 6, -60), 1.0); await ticks(40); press("hop"); await ticks(110)
		for n in 16:
			main.cam.yaw += rng.randf_range(-0.7, 0.7); main.cam.pitch = -0.2
			Input.action_press("launch"); await ticks(4); Input.action_release("launch")
			for k in 40: await ticks(1); if p._leaping and p.state == Player.S.AIR: break
			await ticks(rng.randi_range(6, 60))
			if not p.target.is_empty():
				var t: Array = p.target
				if t[1] == World.P.TOP: var r: String = p._why_not(t); why[r] = why.get(r, 0) + 1
			Input.action_press("launch"); await ticks(4); Input.action_release("launch")
			for k in 14: await ticks(1); if p.state == Player.S.HOP: break
			for k in 260: await ticks(1); if p.state in [Player.S.PERCH, Player.S.GROUND]: break
			if p.state == Player.S.PERCH:
				flights += 1; var k: String = ["top", "treetop", "trunk"][p._perch[1]]
				if p._perch[1] == World.P.TRUNK and p._perch.size() > 5: k = "wall"
				got[k] = got.get(k, 0) + 1
			await ticks(20)
	print("E landings: ", got, "   edges: ", why); print("RESULT  %d failed" % fails); get_tree().quit()
