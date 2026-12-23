class_name Hud
extends CanvasLayer
## Minimap, lantern count, stamina ring, area names, help and pause menu.

var player: Player
var world: World
var got := 0
var total := 0
var _map: ColorRect
var _mat: ShaderMaterial
var _draw_on: Control
var _count: Label
var _area: Label
var _help: Label
var _pause: Control
var _area_now := ""
var _area_t := 0.0
var _help_t := 16.0
var _pop := 0.0
const CREAM := Color("f4e6c8")
const HELP := "WASD  move     SHIFT  sprint     SPACE  jump, again in the air for a flip, hold: a clone throws you up\nRIGHT MOUSE / E  dash     CTRL  roll     Q then E  jump to the marked spot and launch, then E in the air to keep chaining\nSprint at a wall to run up it, or along it from a jump     Sprint across water     T  skip time     R  back to town     H  help     ESC  pause"


func _label(size: int, pos: Vector2, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", CREAM)
	l.add_theme_color_override("font_outline_color", Color("1c1420"))
	l.add_theme_constant_override("outline_size", 7)
	l.position = pos
	l.horizontal_alignment = al
	add_child(l)
	return l


func _ready() -> void:
	var sp := ColorRect.new()
	sp.set_anchors_preset(Control.PRESET_FULL_RECT)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/speed.gdshader")
	sp.material = sm
	add_child(sp)
	player.cam.speed_mat = sm
	var w := World.N + 1
	var img := Image.create(w, w, false, Image.FORMAT_RGB8)
	for y in w:
		for x in w:
			var hh := world.heights[y * w + x]
			var m := world.mask.get_pixel(x, y)
			var c := Color("6f9150").lerp(Color("a9b878"), clampf(hh / 45.0, 0, 1)).lerp(Color("d6d2c8"), smoothstep(45.0, 120.0, hh))
			if m.a > 0.1: c = c.lerp(Color("3f6f55"), m.a * 0.6)
			c = c.lerp(Color("d8bd8c"), clampf(m.r, 0, 1)).lerp(Color("cbb596"), m.b)
			if hh < 0.0: c = Color("4f93a8")
			img.set_pixel(x, y, c)
	for b in world._blocked:
		if absf(b.x) < 125 and b.y > -132 and b.y < 100:
			img.fill_rect(Rect2i(int((b.x + 600) / 3) - 1, int((b.y + 600) / 3) - 1, 3, 3), Color("9a5a48"))
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/minimap.gdshader")
	_mat.set_shader_parameter("map", ImageTexture.create_from_image(img))
	_map = ColorRect.new()
	_map.size = Vector2(190, 190)
	_map.material = _mat
	add_child(_map)
	_draw_on = Control.new()
	_draw_on.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_draw_on)
	_draw_on.draw.connect(_paint)
	_count = _label(26, Vector2(62, 26))
	_area = _label(46, Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER)
	_help = _label(18, Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER)
	_help.text = HELP
	_build_pause()


func _build_pause() -> void:
	_pause = ColorRect.new()
	_pause.color = Color(0.06, 0.04, 0.08, 0.72)
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	_pause.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(380, 0)
	box.position = Vector2(-190, -246)
	box.add_theme_constant_override("separation", 12)
	_pause.add_child(box)
	var t := Label.new()
	t.text = "Lanternfall"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 44)
	t.add_theme_color_override("font_color", CREAM)
	box.add_child(t)
	var add := func(txt: String, f: Callable) -> void:
		var b := Button.new()
		b.text = txt
		b.custom_minimum_size.y = 44
		b.pressed.connect(f)
		box.add_child(b)
	add.call("Resume", toggle_pause)
	preload("res://scripts/roster.gd").picker(player, box)
	var sl := Label.new(); sl.text = "Mouse speed"; box.add_child(sl)
	var s := HSlider.new()
	s.min_value = 0.0008; s.max_value = 0.006; s.step = 0.0001; s.value = player.cam.sensitivity
	s.value_changed.connect(func(v: float) -> void: player.cam.sensitivity = v)
	box.add_child(s)
	add.call("Fullscreen on / off", func() -> void:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN))
	for q: Array in [["Music", "music_on"], ["All sound", "sound_on"]]:
		var b := Button.new()
		b.custom_minimum_size.y = 44
		var name_it := func() -> void: b.text = q[0] + ":  " + ("on" if player.sound.get(q[1]) else "off")
		name_it.call()
		b.pressed.connect(func() -> void:
			player.sound.set(q[1], not player.sound.get(q[1]))
			name_it.call())
		box.add_child(b)
	add.call("Quit", func() -> void: get_tree().quit())


func toggle_pause() -> void:
	_pause.visible = not _pause.visible
	get_tree().paused = _pause.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _pause.visible else Input.MOUSE_MODE_CAPTURED


func toggle_help() -> void:
	_help_t = 0.0 if _help_t > 0.0 else 30.0


func pop() -> void:
	_pop = 1.0


func update(dt: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	_map.position = Vector2(vs.x - 214, vs.y - 214)
	var p := player.shown
	_mat.set_shader_parameter("centre", Vector2(p.x, p.z) / World.SIZE + Vector2(0.5, 0.5))
	_mat.set_shader_parameter("yaw", player.cam.yaw)
	_count.text = "%d / %d" % [got, total]
	_pop = move_toward(_pop, 0.0, dt * 2.5)
	_count.scale = Vector2.ONE * (1.0 + _pop * 0.35)
	var here := ""
	for r: Array in world.regions:
		if Vector2(p.x, p.z).distance_to(r[1]) < r[2]: here = r[0]
	if here != _area_now:
		_area_now = here
		if here != "":
			_area.text = here
			_area_t = 3.6
	_area_t -= dt
	_area.size = Vector2(vs.x, 60)
	_area.position = Vector2(0, vs.y * 0.16)
	_area.modulate.a = clampf(_area_t, 0, 1) * clampf((3.6 - _area_t) * 2.0, 0, 1)
	_help_t -= dt
	_help.size = Vector2(vs.x, 80)
	_help.position = Vector2(0, vs.y - 104)
	_help.modulate.a = clampf(_help_t, 0, 1)
	_draw_on.queue_redraw()


## A small marker on the next landing spot. It turns green when E will launch him off it.
func _paint_chain(c: Control) -> void:
	var cam := player.cam.cam
	var font := ThemeDB.fallback_font
	# where he is going: solid cyan in a ring. What Q or E would pick next: open white.
	var going := player.state in [Player.S.HOP, Player.S.KICK]
	var leaping := player.leaping_mode()
	if going: _mark(c, cam, player._next[0] if player._next else player._land_at, true, leaping)
	if player.target and not (going and player._next): _mark(c, cam, player.target[0], false, leaping)
	if player.charge > 0.0: # E held: a ring that closes around the place he will launch from
		var spot: Vector3 = player._land_at if going else player.global_position + Vector3.UP * (0.0 if player.state == Player.S.PERCH else 0.9)
		if not cam.is_position_behind(spot):
			var s := cam.unproject_position(spot + Vector3.UP * 0.12)
			var k := maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6)
			var full := player.charge >= 1.0
			c.draw_arc(s, 24.0 * k, -PI * 0.5, -PI * 0.5 + TAU * player.charge, 40, Color(0.04, 0.02, 0.07, 0.85), 8.0 * k, true)
			c.draw_arc(s, 24.0 * k, -PI * 0.5, -PI * 0.5 + TAU * player.charge, 40, Color("ffd36b") if full else VIOLET, 4.5 * k, true)
	if player.chain > 1:
		c.draw_string_outline(font, Vector2(64, 92), "chain x%d" % player.chain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color("1c1420"))
		c.draw_string(font, Vector2(64, 92), "chain x%d" % player.chain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffc25a"))


var _dots := {} # place -> how visible
const VIOLET := Color("ff86ff") # nothing in the world has this colour


## Another spot he could pick.
func _dot(c: Control, cam: Camera3D, spot: Vector3, seen := 1.0) -> void:
	if cam.is_position_behind(spot): return
	var s := cam.unproject_position(spot + Vector3.UP * 0.12)
	var k := maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6)
	c.draw_circle(s, 7.0 * k, Color(0.04, 0.02, 0.07, 0.62 * seen))
	c.draw_circle(s, 4.4 * k, Color(1, 1, 1, 0.92 * seen))


## Bright with a thick dark edge: nothing in the world is both, so it reads on leaves, roofs and sky.
func _mark(c: Control, cam: Camera3D, spot: Vector3, locked: bool, leaping: bool) -> void:
	if cam.is_position_behind(spot + Vector3.UP * 0.12): return
	var s := cam.unproject_position(spot + Vector3.UP * 0.12)
	var k := maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6)
	for pass_i in 2:
		var ink := Color(0.04, 0.02, 0.07, 0.92) if pass_i == 0 else (Color("2ff3ff") if locked else Color("ffffff"))
		var fat := 3.0 * k if pass_i == 0 else 0.0
		if leaping: # E: three wedges closing in on the spot, filled in once he is on his way
			ink = Color(0.04, 0.02, 0.07, 0.92) if pass_i == 0 else VIOLET
			for i in 3:
				var out := Vector2.from_angle(-PI * 0.5 + TAU * i / 3.0)
				var tip := s + out * (4.0 if locked else 11.0) * k - out * fat * 0.7
				var back := out * ((9.0 if locked else 6.5) * k + fat * 1.3)
				var wide := out.orthogonal() * ((5.5 if locked else 8.0) * k + fat * 0.7)
				if locked: c.draw_colored_polygon(PackedVector2Array([tip, tip + back + wide, tip + back - wide]), ink)
				else: c.draw_polyline(PackedVector2Array([tip + back + wide, tip + out * fat * 0.7, tip + back - wide]), ink, 3.6 * k + fat * 0.9, true)
			if not locked: c.draw_circle(s, 2.6 * k + fat * 0.5, ink)
			continue
		if locked:
			var r := 7.0 * k + fat * 0.75
			c.draw_arc(s, 13.0 * k, 0.0, TAU, 32, ink, 2.0 * k + fat, true)
			c.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -r), s + Vector2(r, 0), s + Vector2(0, r), s + Vector2(-r, 0)]), ink)
			continue
		c.draw_circle(s, 3.0 * k + fat * 0.5, ink)
		for q in 4:
			var d := Vector2.from_angle(PI * 0.5 * q)
			var side := d.orthogonal()
			var tip := s + d * 16.0 * k
			var arm := 6.0 * k + (1.0 * k if pass_i == 0 else 0.0)
			c.draw_polyline(PackedVector2Array([tip - d * arm + side * arm, tip, tip - d * arm - side * arm]), ink, 2.6 * k + fat, true)


func _paint() -> void:
	var c := _draw_on
	c.draw_circle(Vector2(40, 43), 11, Color("ffb950"))
	c.draw_rect(Rect2(33, 29, 14, 4), Color("2c2226")); c.draw_rect(Rect2(33, 53, 14, 4), Color("2c2226"))
	var m := _map.position + _map.size * 0.5
	var a := -player.facing + player.cam.yaw
	var pts := PackedVector2Array()
	for q: Vector2 in [Vector2(0, -11), Vector2(7, 8), Vector2(0, 4), Vector2(-7, 8)]: pts.append(m + q.rotated(a))
	c.draw_colored_polygon(pts, Color("c8402c"))
	_paint_chain(c)
	if player.stamina < Player.STAMINA - 0.05:
		var cam := player.cam.cam
		var w := player.shown + Vector3.UP * 1.5 + cam.global_basis.x * 0.55
		if not cam.is_position_behind(w):
			var s := cam.unproject_position(w)
			var u := clampf(player.stamina / Player.STAMINA, 0, 1)
			c.draw_arc(s, 17, 0, TAU, 32, Color(0.08, 0.05, 0.09, 0.55), 7, true)
			c.draw_arc(s, 17, -PI * 0.5, -PI * 0.5 + TAU * u, 32, Color("ffc25a") if u > 0.25 else Color("e0523a"), 5, true)
