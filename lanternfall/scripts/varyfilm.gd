extends Node
## Contact sheets of the same move in many versions, next to each other. Shows the poses only, no playing.
const Vary := preload("res://scripts/vary.gd")
const N := 9
var main: Node
var cast := []
var rows: Array[Image] = []
var c: Camera3D
var _code := "2nrt"


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args(): if a.begins_with("--who="): _code = a.trim_prefix("--who=")
	main.clock_speed = 0.0; main.hud.visible = false
	main.player.set_physics_process(false); main.player.set_process(false); main.cam.set_process(false)
	var floor_at := Vector3(0, 400, 0)
	var m := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = Vector3(60, 0.2, 14); m.mesh = box
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.62, 0.64, 0.66); m.material_override = mat
	add_child(m); m.global_position = floor_at - Vector3.UP * 0.1
	c = Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 2.5; add_child(c)
	for i in N:
		var h := Hero.new(); h.code = _code
		add_child(h); h.global_position = floor_at + Vector3((i - (N - 1) * 0.5) * 1.55, 0, 0)
		cast.append(h)
	c.global_position = floor_at + Vector3(0, 1.05, 6); c.look_at(floor_at + Vector3(0, 0.95, 0))
	c.make_current()
	var sets := {"jump": [["jump", 0.20], ["fall", 0.35]], "ground": [["idle", 1.2], ["move", 0.9]], "land": [["land", 0.05], ["land", 0.13]], "wall": [["wallrun", 0.5], ["leap", 0.4]], "perch": [["perch", 0.9], ["turn", 0.0]]}
	for sheet: String in sets:
		rows.clear()
		for side_view: bool in [false, true]:
			for r: Array in sets[sheet]: await _row(r[0], r[1], side_view)
		var out := Image.create(rows[0].get_width(), rows[0].get_height() * rows.size(), false, Image.FORMAT_RGB8)
		for i in rows.size(): out.blit_rect(rows[i], Rect2i(Vector2i.ZERO, rows[i].get_size()), Vector2i(0, i * rows[0].get_height()))
		out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/vary_%s.jpg" % sheet), 0.9)
	print("vary saved")
	get_tree().quit()


func _row(what: String, time: float, side_view: bool) -> void:
	for i in N:
		var h: Hero = cast[i]
		h.rotation.y = PI * 0.75 if not side_view else -PI * 0.5
		h.vary.fixed = i; h.vary._rng.seed = 11 + i; h.vary.off = false
		h._land = 0.0; h.speed = 0.0; h.vy = 0.0; h.look = Vector2.ZERO; h.step_u = -1.0; h.side = 1.0; h._dice.seed = i * 7 + 1
		h.state = ""; h.set_state("idle", 0.01); h.vary._was = ""
		for k in 6: h.animate(1.0 / 60.0)
		var s := what
		if what in ["move", "wallrun"]: h.speed = 13.0; h.phase = i * 0.7 if what == "wallrun" else 0.0
		if what == "land": s = "idle"; h.land(1.0); h.set_state("idle", 0.01)
		elif what == "turn":
			h.set_state("perch", 0.05)
			for k in 60: h.animate(1.0 / 60.0)
			s = "perch"
		else: h.set_state(s, 0.06)
		if what in ["jump", "fall"]: h.vary._twin = i % 2 == 1; h.vary._rng.seed = 5 + i
		if what == "wallrun": h.vary._touching = i % 3 != 0; h.vary._touch_left = 9.0
		if what == "leap": h.vy = 12.0
		if what == "fall":
			h.set_state("jump", 0.06); h.vy = 8.0
			for k in 20: h.animate(1.0 / 60.0)
			h.set_state("fall", 0.2); h.vy = -10.0
		if what == "turn": # the head first, then the feet, left to right through one turn
			h.step_dir = 1.0; h.look = Vector2(lerpf(70, 0, i / 8.0), 0)
			for k in 12: h.step_u = i / 8.0; h.animate(1.0 / 60.0)
		else:
			for k in int(time * 60.0):
				h.animate(1.0 / 60.0)
				if what in ["jump", "fall"]: h.vary._twin = i % 2 == 1
		if what == "wallrun" and not side_view: print("hand to wall %.2f m, touching %s" % [0.42 - h.to_local(h.socket("handR")).x, h.vary._touching])
		if what == "land" and not side_view: print("landing: lowest hand %.2f, feet %.2f %.2f" % [minf(h.to_local(h.socket("handR")).y, h.to_local(h.socket("handL")).y), h.to_local(h.socket("footR")).y, h.to_local(h.socket("footL")).y])
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	var tall := im.get_height(); var wide := im.get_width()
	c.size = 14.2 * tall / wide
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	im = get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
	var band := int(tall * 2.45 / c.size)
	im = im.get_region(Rect2i(0, (tall - band) / 2, wide, band))
	im.resize(1500, int(1500.0 * band / wide))
	rows.append(im)
