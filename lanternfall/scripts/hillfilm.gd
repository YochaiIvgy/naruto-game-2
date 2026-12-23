extends "res://scripts/chaintest.gd"
## Runs up, down and across the steepest real hills: films him from the side and measures how his feet meet the ground.
var rig: Hero
const WAYS := ["up", "down", "across"]
const GRADES := [0.5, 0.85, 1.15, 1.45]


func _h(x: float, z: float) -> float: return main.world.height(x, z)


func _slope(x: float, z: float) -> Vector2: return Vector2(_h(x + 0.8, z) - _h(x - 0.8, z), _h(x, z + 0.8) - _h(x, z - 0.8)) / 1.6


## A place where the ground stays about this steep for a while.
func _spot(grade: float) -> Array:
	var best := []; var least := 1e9
	for i in 160:
		for k in 160:
			var x := -440.0 + i * 5.5; var z := -440.0 + k * 5.5
			var g := _slope(x, z)
			if absf(g.length() - grade) > 0.18 or _h(x, z) < 3.0: continue
			var up := g.normalized(); var off := 0.0
			for s: float in [-9.0, -6.0, -3.0, 3.0, 6.0, 9.0]:
				off += absf(_slope(x + up.x * s, z + up.y * s).length() - grade) + absf(_slope(x - up.y * s, z + up.x * s).length() - grade) * 0.6
			if off < least:
				var free := true
				for q: Vector2 in [up * 7.0, -up * 7.0, Vector2(-up.y, up.x) * 7.0]:
					if not p._ray(Vector3(x, _h(x, z) + 1.3, z), Vector3(x + q.x, _h(x + q.x, z + q.y) + 1.3, z + q.y)).is_empty(): free = false
				if free: least = off; best = [Vector3(x, _h(x, z), z), up]
	return best


## Running on flat ground while the mouse swings: from behind, as he is seen in the game.
func _turns(c: Camera3D) -> void:
	var rows: Array[Image] = []
	var lean := 0.0; var after := 0.0
	for way in 3: # slow curves, quick flicks, one hard turn
		keys([]); p.place(Vector3(-332, main.world.height(-332, -184) + 0.1, -184), 0); main.cam.yaw = 0.0; main.cam.pitch = -0.16; main.cam.snap(); await ticks(20)
		keys(["fwd", "sprint"]); await ticks(90)
		var bits: Array[Image] = []; var said := []
		for f in 80:
			var dt := get_process_delta_time(); var t := f / 60.0
			main.cam.yaw += [cos(t * 4.7) * 2.2, signf(sin(t * 9.4)) * 3.2 * float(fmod(t, 0.334) < 0.17), 5.0 * float(t > 0.15 and t < 0.50)][way] / 60.0
			var back := Vector3(sin(p.facing), 0, cos(p.facing)); var to: Vector3 = p.shown + Vector3.UP * 0.9
			c.global_position = to + back * 7.0 + Vector3.UP * 1.0; c.look_at(to); c.make_current()
			await get_tree().process_frame
			lean = maxf(lean, absf(rad_to_deg(rig._bank))); if way == 2 and t > 0.55: after = minf(after, rad_to_deg(rig._bank))
			if f % 8 == 0 and bits.size() < 10:
				said.append("%d/%d" % [rad_to_deg(rig._bank), rad_to_deg(rig.swing)])
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var s := im.get_height()
					im = im.get_region(Rect2i((im.get_width() - s * 6 / 10) / 2, s * 20 / 100, s * 6 / 10, s * 6 / 10)); im.resize(168, 168); bits.append(im)
		print(["curves", "flicks", "one turn"][way], " lean/mouse degrees: ", said)
		var row := Image.create(1680, 168, false, Image.FORMAT_RGB8)
		for i in bits.size(): row.blit_rect(bits[i], Rect2i(0, 0, 168, 168), Vector2i(i * 168, 0))
		rows.append(row)
	print("leans up to %d degrees, swings %d degrees past upright after a turn" % [lean, -after])
	if DisplayServer.get_name() != "headless":
		var out := Image.create(1680, 168 * rows.size(), false, Image.FORMAT_RGB8)
		for i in rows.size(): out.blit_rect(rows[i], Rect2i(0, 0, 1680, 168), Vector2i(0, i * 168))
		out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/turns.jpg"), 0.9)
	keys([]); print("turns done"); get_tree().quit()


func _ready() -> void:
	p = main.player; p.choose_character("2nrt"); main.clock_speed = 0.0; main.hud.visible = false
	await ticks(20)
	rig = p.rig
	var pics := DisplayServer.get_name() != "headless"
	var c := Camera3D.new(); c.fov = 30; add_child(c)
	if OS.get_cmdline_user_args().has("--turns"): await _turns(c); return
	for w in WAYS.size():
		var rows: Array[Image] = []
		for grade: float in GRADES:
			var spot := _spot(grade)
			if spot.is_empty(): print("no hill of %.2f" % grade); continue
			var up: Vector2 = spot[1]
			var dir: Vector2 = [up, -up, Vector2(-up.y, up.x)][w]
			var from: Vector3 = spot[0] - Vector3(dir.x, 0, dir.y) * 9.0; from.y = _h(from.x, from.z) + 0.1
			keys([]); p.place(from, atan2(-dir.x, -dir.y)); main.cam.yaw = atan2(-dir.x, -dir.y); main.cam.pitch = -0.1; main.cam.snap()
			await ticks(20); keys(["fwd", "sprint"])
			var seen := {}; var deep := 0.0; var high := 0.0; var sum := 0.0; var n := 0; var bits: Array[Image] = []; var both := 0.0
			for f in 54:
				if pics:
					var to := Vector3(p.shown.x, p.shown.y + 0.9, p.shown.z)
					var beside := Vector3(-dir.y, 0, dir.x) if w < 2 else Vector3(-dir.x, 0, -dir.y)
					if w < 2 and _h(to.x + beside.x * 8, to.z + beside.z * 8) > to.y + 0.6: beside = -beside
					c.global_position = to + beside * 8.0 + Vector3.UP * 0.8; c.look_at(to); c.make_current()
				await get_tree().process_frame
				seen[rig.state] = seen.get(rig.state, 0) + 1
				if f > 14 and rig.state == "move":
					var gaps := []
					for k: String in ["footR", "footL"]:
						var at: Vector3 = rig.socket(k); gaps.append(at.y - _h(at.x, at.z) - 0.10)
					var low: float = minf(gaps[0], gaps[1]); deep = minf(deep, low); high = maxf(high, low); sum += absf(low); n += 1; both = maxf(both, rig.slope.length())
				if pics and f > 14 and f % 5 == 0 and bits.size() < 8:
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var s := im.get_height()
					im = im.get_region(Rect2i((im.get_width() - s * 7 / 10) / 2, s * 15 / 100, s * 7 / 10, s * 7 / 10)); im.resize(210, 210); bits.append(im)
			print("%s %.0f deg: %s, %.1f m/s, lowest foot %.2f m into the ground to %.2f m above it, %.2f off on average, slope known %.2f" % [WAYS[w], rad_to_deg(atan(grade)), seen, p.velocity.length(), -deep, high, sum / maxi(n, 1), both])
			if pics:
				var row := Image.create(1680, 210, false, Image.FORMAT_RGB8)
				for i in bits.size(): row.blit_rect(bits[i], Rect2i(0, 0, 210, 210), Vector2i(i * 210, 0))
				rows.append(row)
		if pics and rows:
			var out := Image.create(1680, 210 * rows.size(), false, Image.FORMAT_RGB8)
			for i in rows.size(): out.blit_rect(rows[i], Rect2i(0, 0, 1680, 210), Vector2i(0, i * 210))
			out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/hill_%s.jpg" % WAYS[w]), 0.9)
	keys([]); print("hills done"); get_tree().quit()
