extends Node3D
## Boots the game: lighting, world, then the player and HUD.

const DAY_LENGTH := 720.0

var world: World
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var clock := 0.335 # 0 midnight, 0.5 noon
var clock_speed := 1.0
var player: Player
var cam: CameraRig
var hud: Hud
var fx: Fx
var sound: Sound
var wisps: Array[Node3D] = []
var found := {}
var playing := false
const SAVE := "user://lanterns.json"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_inputs()
	var args := OS.get_cmdline_user_args()
	var card := _loading_card()
	for i in 3: await get_tree().process_frame
	_lighting()
	var t0 := Time.get_ticks_msec()
	world = World.new()
	add_child(world)
	world.build()
	print("world built in %d ms, %d wisps, %d updrafts" % [Time.get_ticks_msec() - t0, world.wisp_spots.size(), world.updrafts.size()])
	_set_time(clock)
	if args.has("--worldshots"):
		card.queue_free(); _world_shots(); return
	fx = Fx.new(); add_child(fx)
	sound = Sound.new(); add_child(sound)
	player = Player.new()
	player.world = world; player.fx = fx; player.sound = sound
	cam = CameraRig.new()
	cam.world_3d_ready(player)
	player.cam = cam
	add_child(cam)
	add_child(player)
	hud = Hud.new()
	hud.player = player; hud.world = world
	add_child(hud)
	_make_wisps()
	respawn()
	playing = true
	for i in 4: await get_tree().process_frame
	card.queue_free()
	if args.has("--autotest"):
		var t: Node = load("res://scripts/autotest.gd").new()
		t.main = self
		add_child(t)
	elif args.has("--chaintest"):
		var t: Node = load("res://scripts/chaintest.gd").new()
		t.main = self
		add_child(t)
	elif args.has("--loose"):
		var t: Node = load("res://scripts/loosetest.gd").new()
		t.main = self
		add_child(t)
	elif args.has("--hair"):
		var t: Node = load("res://scripts/hairfilm.gd").new()
		t.main = self
		add_child(t)
	elif args.has("--look"):
		var t: Node = load("res://scripts/looktest.gd").new()
		t.main = self
		add_child(t)
	elif args.has("--varyfilm"):
		var t: Node = load("res://scripts/varyfilm.gd").new()
		t.main = self
		add_child(t)
	elif args.has("--posefilm"):
		var t: Node = load("res://scripts/posefilm.gd").new()
		t.main = self
		add_child(t)
	elif args.has("--edgecheck"):
		var t: Node = load("res://scripts/edgecheck.gd").new(); t.main = self; add_child(t)
	elif args.has("--standpick"):
		var t: Node = load("res://scripts/standpick.gd").new(); t.main = self; add_child(t)
	elif args.has("--afterstand"):
		var t: Node = load("res://scripts/afterstand.gd").new(); t.main = self; add_child(t)
	elif args.has("--clothfilm"):
		var t: Node = load("res://scripts/clothfilm.gd").new(); t.main = self; add_child(t)
	elif args.has("--standfilm"):
		var t: Node = load("res://scripts/standfilm.gd").new(); t.main = self; add_child(t)
	elif args.has("--movefilm"):
		var t: Node = load("res://scripts/movefilm.gd").new(); t.main = self; add_child(t)
	elif args.has("--hillfilm"):
		var t: Node = load("res://scripts/hillfilm.gd").new(); t.main = self; add_child(t)
	elif args.has("--legcheck"):
		var t: Node = load("res://scripts/legcheck.gd").new(); t.main = self; add_child(t)
	elif args.has("--legfilm"):
		var t: Node = load("res://scripts/legfilm.gd").new(); t.main = self; add_child(t)
	elif args.has("--posecheck"):
		var t: Node = load("res://scripts/posecheck.gd").new()
		t.main = self
		add_child(t)
	elif args.has("--strips"):
		var t: Node = load("res://scripts/strips.gd").new()
		t.main = self
		add_child(t)
	else: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func respawn() -> void:
	player.place(Vector3(14, 3.4, 84), 0.0)
	cam.yaw = 0.0
	cam.snap()


func _loading_card() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = 20
	var r := ColorRect.new()
	r.color = Color("17111c")
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_child(r)
	var t := Label.new()
	t.text = "Lanternfall\nLighting the lanterns..."
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", Color("f4c98a"))
	l.add_child(t)
	add_child(l)
	return l


func _inputs() -> void:
	var keys := {"fwd": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE], "sprint": [KEY_SHIFT],
		"dash": [], "launch": [KEY_E], "hop": [KEY_Q], "roll": [KEY_CTRL], "walk": [KEY_ALT], "time": [KEY_T], "reset": [KEY_R], "help": [KEY_H], "pause": [KEY_ESCAPE],
		"look_l": [], "look_r": [], "look_u": [], "look_d": []}
	for a: String in keys:
		InputMap.add_action(a, 0.18)
		for k: int in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k as Key
			InputMap.action_add_event(a, e)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("dash", mb)
	for q: Array in [["jump", JOY_BUTTON_A], ["launch", JOY_BUTTON_X], ["hop", JOY_BUTTON_LEFT_SHOULDER], ["roll", JOY_BUTTON_B], ["sprint", JOY_BUTTON_RIGHT_SHOULDER], ["pause", JOY_BUTTON_START], ["time", JOY_BUTTON_Y], ["reset", JOY_BUTTON_BACK]]:
		var e := InputEventJoypadButton.new()
		e.button_index = q[1]
		InputMap.action_add_event(q[0], e)
	for q: Array in [["left", JOY_AXIS_LEFT_X, -1], ["right", JOY_AXIS_LEFT_X, 1], ["fwd", JOY_AXIS_LEFT_Y, -1], ["back", JOY_AXIS_LEFT_Y, 1], ["look_l", JOY_AXIS_RIGHT_X, -1], ["look_r", JOY_AXIS_RIGHT_X, 1], ["look_u", JOY_AXIS_RIGHT_Y, -1], ["look_d", JOY_AXIS_RIGHT_Y, 1], ["sprint", JOY_AXIS_TRIGGER_RIGHT, 1]]:
		var e := InputEventJoypadMotion.new()
		e.axis = q[1]
		e.axis_value = q[2]
		InputMap.action_add_event(q[0], e)


func _make_wisps() -> void:
	var b := MeshBuilder.new()
	b.ball(Transform3D.IDENTITY, Vector3(0.20, 0.25, 0.20), Color("ffc766"), MeshBuilder.LANTERN)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), 0.12, 0.12, 0.05, Color("3a2a22"), 0, false)
	b.cyl(Transform3D(Basis.IDENTITY, Vector3(0, -0.25, 0)), 0.12, 0.12, 0.05, Color("3a2a22"), 0, false)
	var em := ShaderMaterial.new(); em.shader = load("res://shaders/fx.gdshader")
	var halo := MeshBuilder.new()
	halo.ball(Transform3D.IDENTITY, Vector3.ONE * 0.42, Color(1.0, 0.72, 0.32, 0.20), 1, false)
	var m := b.mesh(world._mat)
	var hm := halo.mesh(em)
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f and not OS.get_cmdline_user_args().has("--autotest"): found = JSON.parse_string(f.get_as_text())
	for i in world.wisp_spots.size():
		var n := MeshInstance3D.new()
		n.mesh = m
		n.position = world.wisp_spots[i]
		var hn := MeshInstance3D.new()
		hn.mesh = hm
		hn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(hn)
		n.visible = not found.has(str(i))
		add_child(n)
		wisps.append(n)
	hud.total = wisps.size()
	hud.got = found.size()


func _lighting() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 260.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.6
	sun.shadow_normal_bias = 1.2
	sun.light_angular_distance = 0.0 # set to 0.6: shadows are crisp at the feet and soften with distance, like the real sun
	sun.light_volumetric_fog_energy = 1.3
	add_child(sun)
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.0
	env.ssao_light_affect = 0.08
	# light that bounces: off the ground onto walls, off walls into the shade
	env.sdfgi_enabled = OS.get_cmdline_user_args().has("--rich") # real bounced light, too heavy for this PC: the sky fakes it instead
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.4
	env.sdfgi_use_occlusion = true
	env.sdfgi_read_sky_light = true
	env.sdfgi_bounce_feedback = 0.4
	env.sdfgi_energy = 1.25
	env.ssil_enabled = env.sdfgi_enabled
	env.ssil_radius = 4.0
	env.ssil_intensity = 1.0
	RenderingServer.gi_set_use_half_resolution(true)
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_16)
	RenderingServer.environment_set_sdfgi_frames_to_converge(RenderingServer.ENV_SDFGI_CONVERGE_IN_15_FRAMES)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, 50.0, 300.0)
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.00062
	env.fog_sun_scatter = 0.05
	env.fog_sky_affect = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0016
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_anisotropy = 0.65
	env.volumetric_fog_ambient_inject = 0.05
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.16
	env.adjustment_contrast = 1.14
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _set_time(t: float) -> void:
	clock = fposmod(t, 1.0)
	var elev := -cos(clock * TAU)                     # -1 midnight .. 1 noon
	var night := 1.0 - smoothstep(-0.18, 0.10, elev)
	var dusk := smoothstep(-0.12, 0.08, elev) * (1.0 - smoothstep(0.12, 0.55, elev))
	RenderingServer.global_shader_parameter_set("night_amount", night)
	sky_mat.set_shader_parameter("sunset", dusk)
	if world.water_mat: world.water_mat.set_shader_parameter("sunset", dusk)
	var a := clock * TAU - PI * 0.5
	var dir := Vector3(-cos(a), maxf(sin(a), 0.0) * 0.95 + 0.22, 0.45)
	if elev < -0.05: dir = Vector3(cos(a) * 0.7, 0.75, 0.4)
	sun.look_at_from_position(Vector3.ZERO, -dir.normalized(), Vector3.UP)
	var day_c := Color(1.0, 0.92, 0.76).lerp(Color(1.0, 0.68, 0.42), dusk)
	sun.light_color = day_c.lerp(Color(0.52, 0.64, 1.0), night)
	sun.light_energy = lerpf(lerpf(3.3, 2.9, dusk), 0.42, night)
	env.ambient_light_color = Color(0.60, 0.70, 0.78).lerp(Color(0.60, 0.56, 0.72), dusk).lerp(Color(0.20, 0.28, 0.52), night)
	env.ambient_light_energy = lerpf(0.85, 0.70, night)
	env.fog_light_color = Color(0.46, 0.60, 0.66).lerp(Color(0.66, 0.46, 0.42), dusk).lerp(Color(0.05, 0.08, 0.17), night)
	for l in world.lamps:
		l.light_energy = night * 2.4
		l.visible = night > 0.02


func _process(dt: float) -> void:
	if world == null or sun == null or not world.is_inside_tree(): return
	_set_time(clock + dt / DAY_LENGTH * clock_speed)
	if not playing: return
	cam.update(dt)
	sound.update(dt, player.velocity.length())
	hud.update(dt)
	var t := Time.get_ticks_msec() * 0.001
	for i in wisps.size():
		var w := wisps[i]
		if not w.visible: continue
		w.position.y = world.wisp_spots[i].y + sin(t * 1.6 + i) * 0.14
		if w.position.distance_squared_to(player.shown + Vector3.UP * 0.9) < 3.2:
			w.visible = false
			found[str(i)] = 1
			hud.got = found.size(); hud.pop()
			sound.play("chime", [1.0, 1.122, 1.335, 1.498, 1.682][found.size() % 5])
			fx.ring(w.position, 1.8, 0.6, Color(1, 0.78, 0.4, 0.9))
			for k in 24: fx.ember(w.position, Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized() * randf_range(2, 6), 0.05, 0.9)
			if not OS.get_cmdline_user_args().has("--autotest"):
				FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify(found))


func _unhandled_input(e: InputEvent) -> void:
	if not playing: return
	if e.is_action_pressed("pause"): hud.toggle_pause()
	elif e.is_action_pressed("reset"): respawn()
	elif e.is_action_pressed("time"): _set_time(clock + 0.12)
	elif e.is_action_pressed("help"): hud.toggle_help()


func _world_shots() -> void:
	clock_speed = 0.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../test_shots"))
	var cam := Camera3D.new()
	cam.far = 1600.0
	cam.fov = 65
	add_child(cam)
	cam.current = true
	var ink := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var im := ShaderMaterial.new()
	im.shader = load("res://shaders/ink.gdshader")
	im.render_priority = -100
	q.material = im
	ink.mesh = q
	ink.extra_cull_margin = 16000.0
	cam.add_child(ink)
	ink.position.z = -1
	var shots := [
		["town", Vector3(3, 15, -150), Vector3(0, 8, 60), 0.36],
		["street", Vector3(14, 5, -60), Vector3(8, 6, 40), 0.42],
		["lake", Vector3(-70, 22, 95), Vector3(0, 26, 215), 0.40],
		["needles", Vector3(225, 40, 40), Vector3(345, 40, -30), 0.38],
		["forest", Vector3(-250, world.height(-250, 60) + 5.0, 60), Vector3(-330, world.height(-330, 40) + 9.0, 40), 0.45],
		["falls", Vector3(40, 16, -330), Vector3(-5, 25, -432), 0.45],
		["overview", Vector3(180, 170, 400), Vector3(0, 0, -60), 0.40],
		["bank", Vector3(-34, 5.2, 128), Vector3(-90, 6, 205), 0.38],
		["ground", Vector3(-150, world.height(-150, 150) + 1.9, 150), Vector3(-90, 4, 215), 0.36],
		["market", Vector3(-62, 5.0, -24), Vector3(-82, 6, -4), 0.40],
		["dusk", Vector3(60, 34, 120), Vector3(-40, 6, -40), 0.745],
		["night", Vector3(5, 12, 100), Vector3(-2, 8, -40), 0.95]]
	for s: Array in shots:
		cam.look_at_from_position(s[1], s[2])
		_set_time(s[3])
		for i in 12: await get_tree().process_frame
		var t := Time.get_ticks_usec()
		for i in 30: await get_tree().process_frame
		print("%s  %.1f fps  draws %d" % [s[0], 30e6 / (Time.get_ticks_usec() - t), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://../test_shots/%s.jpg" % s[0]), 0.85)
	get_tree().quit()
