import sys
root=sys.argv[1]
def edit(name, reps):
    p=f"{root}/scripts/{name}"
    raw=open(p,'rb').read().decode('utf-8'); crlf='\r\n' in raw
    s=raw.replace('\r\n','\n')
    for a,b in reps:
        n=s.count(a)
        if n!=1: raise SystemExit(f"{name}: {n} matches for {a[:70]!r}")
        s=s.replace(a,b)
    open(p,'wb').write((s.replace('\n','\r\n') if crlf else s).encode('utf-8'))
    print('ok',name)
edit('world.gd',[
("func _perch(p: Vector3, kind := P.TOP, r := 0.0) -> void:","func _perch(p: Vector3, kind := P.TOP, r := 0.0, out := Vector3.ZERO) -> void:"),
("	perches[k].append([p, kind, r, 0])","	perches[k].append([p, kind, r, 0, out])"),
('"bamboo": _perch(t * Vector3(0, 7.0, 0), P.TRUNK, 0.45 * s)','''"bamboo": # the outermost cane of the clump
				var o := Vector3(cos(9.6), 0, sin(9.6))
				_perch(t * (o * 1.75 + Vector3(0, 7.0, 0)), P.TRUNK, 0.08 * s, (t.basis * o).normalized())'''),
("		body.position = origin\n","		body.position = origin\n		body.collision_layer = 2 # the camera looks through trees during a chain\n"),
])
edit('player.gd',[
("	safe_margin = 0.02\n","	safe_margin = 0.02\n	collision_mask = 3\n"),
("		_hop_side = -_hop_side\n		_n = _hop_dir.cross(Vector3.UP) * -_hop_side\n","""		var right := _hop_dir.cross(Vector3.UP)
		var out: Vector3 = _perch[4]
		_hop_side = -_hop_side if out == Vector3.ZERO else (-1.0 if out.dot(right) > 0.0 else 1.0)
		_n = right * -_hop_side if out == Vector3.ZERO else out
"""),
("""	return _wish.normalized() if _wish.length() > 0.2 else Vector3(-sin(cam.yaw), 0, -cos(cam.yaw))
""","""	return _wish.normalized() if _wish.length() > 0.2 else Vector3(-sin(cam.yaw), 0, -cos(cam.yaw))


## Bends a launch around whatever stands right in front, so a big jump never dies on a trunk.
func _clear_dir(d: Vector3, up: float) -> Vector3:
	var best := d
	var room := 0.0
	for a: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.15, -1.15, 1.6, -1.6]:
		var c := d.rotated(Vector3.UP, a)
		var side := c.cross(Vector3.UP) * 0.38
		var free := 11.0
		for o: Vector3 in [Vector3.UP * 0.3, Vector3.UP * 1.0 + side, Vector3.UP * 1.0 - side, Vector3.UP * 1.7]:
			var from := global_position + o
			var hit := _ray(from, from + (c * LEAP + Vector3.UP * up * 0.75).normalized() * 11.0)
			if not hit.is_empty(): free = minf(free, from.distance_to(hit.position))
		if free > 10.9: return c
		if free > room + 1.0: room = free; best = c
	return best
"""),
("""	chain = chain + 1 if _t < LINK else 1
	var k := mini(chain - 1, 5)
	_hop_buf = 0.0
""","""	chain = chain + 1 if _t < LINK else 1
	var k := mini(chain - 1, 5)
	var up := clampf(LEAP_UP + (cam.pitch + 0.16) * 11.0, 8.5, 20.0) + 0.3 * k
	d = _clear_dir(d, up)
	_hop_buf = 0.0
"""),
("	velocity = h + Vector3.UP * (clampf(LEAP_UP + (cam.pitch + 0.16) * 11.0, 8.5, 20.0) + 0.3 * k)\n","	velocity = h + Vector3.UP * up\n"),
("	_leaping = true\n","	_leaping = true\n	_wall_cd = 0.25\n"),
])
edit('camera_rig.gd',[
("	q.exclude = [player.get_rid()]\n","	q.exclude = [player.get_rid()]\n	if player._leaping or player.state in [Player.S.HOP, Player.S.PERCH]: q.collision_mask = 1\n"),
])
edit('fx.gd',[
("			side = side.normalized() * 0.028 if","			side = side.normalized() * 0.028 * smoothstep(1.2, 4.5, cam.distance_to(p)) if"),
])
edit('hud.gd',[
("var r := 17.0 + 16.0 * pop","var r := 25.0 + 20.0 * pop"),
("c.draw_polyline(hex, gold, 3.0, true)\n			c.draw_string(font, s + Vector2(-20, 7), \"Q\", HORIZONTAL_ALIGNMENT_CENTER, 40, 20, CREAM)","c.draw_polyline(hex, gold, 3.5, true)\n			c.draw_string(font, s + Vector2(-20, 9), \"Q\", HORIZONTAL_ALIGNMENT_CENTER, 40, 26, CREAM)"),
])
edit('chaintest.gd',[
("	film = not OS.get_cmdline_user_args().has(\"--fast\")\n","	var args := OS.get_cmdline_user_args()\n	if args.has(\"--poses\"):\n		await poses(); get_tree().quit(); return\n	film = args.has(\"--a\")\n	if args.has(\"--b\"): await part_b(w, g); done(); return\n"),
('''	film = false
	await run("forest west"''','''	done()


func part_b(w: World, g: Callable) -> void:
	await run("forest west"'''),
('g.call(100, -170), g.call(260, -420), 0.25, 4)','g.call(-150, -170), g.call(-430, -190), 0.25, 4)'),
("	print(\"RESULT  %d failed","\n\nfunc done() -> void:\n	print(\"RESULT  %d failed"),
("func _ready() -> void:\n",'''## Side view of every leap style and both kinds of landing, frame by frame.
func poses() -> void:
	var w: World = main.world
	main.hud.visible = false
	var c := Camera3D.new(); c.fov = 34; add_child(c)
	var out := Image.create(260 * 10, 286 * 6, false, Image.FORMAT_RGB8)
	for r in 6:
		var spot := []
		var want: int = [0, 0, 0, 2, 2, 2][r]
		var home := Vector3(14, 3, 20) if want == 0 else Vector3(-160, 0, 150)
		var near := 1e9
		for q: Array in w.perches_near(home + Vector3(r * 6, 0, r * 9), 110.0):
			var d: float = q[0].distance_to(home)
			if q[1] == want and d < near and q[3] >= 0 and (want == 2 or q[0].y > 8.0) and p._can_hop(q, q[0] + Vector3(0, 2, 12)): near = d; spot = q
		keys([])
		p.place(spot[0] + Vector3(0, 1.0, 15), 0.0); main.cam.yaw = 0.0; main.cam.cam.current = true
		await ticks(2)
		p.target = spot; spot[3] = -1
		p.rig.leap_style = (r + 2) % 3
		p._start_hop()
		c.current = true
		var t0 := p._path_len
		for f in 10:
			var when: float = [0.12, t0 * 0.8, t0 + 0.02, t0 + 0.07, t0 + 0.13, t0 + 0.20, t0 + 0.28, t0 + 0.37, t0 + 0.47, t0 + 0.60][f]
			while clock < when:
				await get_tree().process_frame
				clock += get_process_delta_time()
				if p.state == Player.S.PERCH and p._t > 0.12: p._leap()
			var look := p.shown + Vector3.UP * 0.9
			c.global_position = look + Vector3(4.6, 0.5, -1.0); c.look_at(look)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			var s := im.get_height()
			var part := im.get_region(Rect2i(im.get_width() / 2 - int(s * 0.455), 0, int(s * 0.91), s)); part.resize(260, 286)
			out.blit_rect(part, Rect2i(0, 0, 260, 286), Vector2i(f * 260, r * 286))
		clock = 0.0
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/poses.jpg"), 0.9)
	print("poses saved")


var clock := 0.0


func _ready() -> void:
'''),
])
