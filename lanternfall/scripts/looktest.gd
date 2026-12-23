extends Node
## Fixed views of the world with GPU timings, to compare the light before and after a change.
var main: Node3D
const VIEWS := [
	[Vector3(14, 3.4, 60), 0.0, Vector3(3.2, 2.3, 6.5), Vector3(-1, 1.6, -9)],        # street
	[Vector3(20.6, 14.7, 46), 0.0, Vector3(-3.5, 2.6, 6.0), Vector3(-2, -1.0, -12)],  # over the roofs
	[Vector3(-190, 0, 40), 0.0, Vector3(2.6, 1.6, 5.5), Vector3(-2, 2.6, -10)],       # forest
	[Vector3(-332, 0, -184), 0.0, Vector3(2.2, 1.8, 5.5), Vector3(-3, 2.0, -12)],     # meadow
	[Vector3(4, 0.6, 226), 0.0, Vector3(9.0, 3.0, 14.0), Vector3(0, 3.0, -10)],       # lake
	[Vector3(14, 3.4, 20), PI, Vector3(-0.9, 1.5, -2.3), Vector3(0, 1.25, 0)],        # close on the hero
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := "now"
	for a in args: if a.begins_with("--tag="): tag = a.substr(6)
	var p: Player = main.player
	if not args.has("--mine"): p.choose_character("original")
	main.clock_speed = 0.0
	if args.has("--seen"): await _seen(p); get_tree().quit(); return
	main.hud.visible = false
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var c := Camera3D.new(); c.fov = 62; add_child(c)
	var out := Image.create(960 * 2, 540 * 3, false, Image.FORMAT_RGB8)
	var sum := 0.0; var said := ""
	if args.has("--costs"): await _costs(c, vp); get_tree().quit(); return
	for i in VIEWS.size():
		var v: Array = VIEWS[i]
		var at: Vector3 = v[0]
		at.y = maxf(at.y, main.world.height(at.x, at.z))
		p.place(at, v[1]); p.locked = true; main.cam.yaw = v[1]; main.cam.snap()
		await get_tree().create_timer(0.8).timeout
		c.global_position = p.shown + v[2]; c.look_at(p.shown + v[3]); c.current = true
		await get_tree().create_timer(2.6).timeout
		if args.has("--dots"): _dots(p)
		if args.has("--dots"): await get_tree().create_timer(0.3).timeout
		var gpu := 0.0
		for k in 20:
			await RenderingServer.frame_post_draw
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 20.0
		sum += gpu; said += " %.1f" % gpu
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(i % 2 * 960, i / 2 * 540))
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/look_%s.jpg" % tag), 0.92)
	print("look saved ", tag, " at ", get_viewport().get_visible_rect().size, " GPU ms per view:", said, "  average %.1f" % (sum / VIEWS.size()))
	get_tree().quit()


## What the player sees standing there, marks and all.
func _seen(p: Player) -> void:
	var sheet := Image.create(1600 * 2, 900 * 2, false, Image.FORMAT_RGB8)
	for i in 4: # a house from below, the forest, then in the middle of an E leap over the town and over the forest
		var at: Vector3 = [Vector3(14, 3.4, 60), VIEWS[2][0], Vector3(14, 22, 70), Vector3(-190, 0, 40)][i]; at.y = maxf(at.y, main.world.height(at.x, at.z) + (26.0 if i == 3 else 0.0))
		var yaw: float = [-0.55, 0.0, 0.0, PI * 0.5][i]
		p.place(at, yaw); main.cam.yaw = yaw; main.cam.pitch = [0.34, 0.12, -0.22, -0.22][i]; main.cam.snap(); p.lit = false
		p.locked = i > 1
		if i > 1: # let him feel the place out first
			for k in 200: p.place(at, yaw); await get_tree().physics_frame
			p.lit = true; p.locked = false; p.h = Vector3(-sin(yaw), 0, -cos(yaw)) * 26.0; p.velocity = p.h + Vector3.UP * 14.0; p._leaping = true
			for k in 45: await get_tree().physics_frame
		else: await get_tree().create_timer(3.0).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(1600, 900)
		sheet.blit_rect(im, Rect2i(0, 0, 1600, 900), Vector2i(i % 2 * 1600, i / 2 * 900))
		print("target ", p.target)
	sheet.save_jpg(ProjectSettings.globalize_path("res://../test_shots/look_seen.jpg"), 0.92)
	print("look saved seen")


func _dots(p: Player) -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1, 0.2, 1); m.disable_fog = true
	var b := SphereMesh.new(); b.radius = 0.22; b.height = 0.44; b.material = m
	for q: Array in p.edges.near(p.global_position, 56.0) + main.world.perches_near(p.global_position, 56.0):
		var s := MeshInstance3D.new(); s.mesh = b; s.position = q[0] + Vector3.UP * 0.2; add_child(s)


func _ms(vp: RID) -> float:
	await get_tree().create_timer(0.9).timeout
	var best := []
	for k in 30:
		await RenderingServer.frame_post_draw
		best.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	best.sort()
	return best[15]


func _costs(c: Camera3D, vp: RID) -> void:
	var p: Player = main.player; var e: Environment = main.env; var sun: DirectionalLight3D = main.sun
	for i in [0, 2]:
		var v: Array = VIEWS[i]
		var at: Vector3 = v[0]; at.y = maxf(at.y, main.world.height(at.x, at.z))
		p.place(at, 0.0); p.locked = true
		await get_tree().create_timer(0.5).timeout
		c.global_position = p.shown + v[2]; c.look_at(p.shown + v[3]); c.current = true
		await get_tree().create_timer(1.0).timeout
		var said := "view %d  all on %.1f ms" % [i, await _ms(vp)]
		for n: String in ["sdfgi_enabled", "ssil_enabled", "ssao_enabled", "volumetric_fog_enabled", "glow_enabled"]:
			e.set(n, false); said += " | without %s %.1f" % [n.trim_suffix("_enabled"), await _ms(vp)]; e.set(n, true)
		sun.light_angular_distance = 0.0; said += " | without soft sun %.1f" % await _ms(vp); sun.light_angular_distance = 0.6
		print("saved cost ", said)
