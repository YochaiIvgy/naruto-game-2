import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for r in reps:
        if callable(r): s=r(s); continue
        o,n=r
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
def nolane(s):
    i=s.index("## Can he get there from the air by only bending"); j=s.index("## Every touch between here and the goal.")
    return s[:i]+'''## Nothing ever pulls him. The one thing he can do with no surface is throw himself down, so a spot
## well below him is simply where he comes down.
func _just_below(b: Vector3) -> bool:
	var to := b - global_position
	return -to.y > 1.5 and -to.y > (to * Vector3(1, 0, 1)).length() * 0.55


'''+s[j:]
def plan(s):
    i=s.index("func _plan_route(goal: Vector3)"); j=s.index("## Something to touch on the way from one point")
    return s[:i]+'''func _plan_route(goal: Vector3, air: bool) -> void:
	var start := global_position
	var from := start
	var side := 0.0
	var stops: Array = []
	if air:
		var first := _find_touch(goal)
		if first.is_empty(): return
		stops.append(first)
		from = first[0]
		var off := (from - start).dot(((goal - start) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP))
		if absf(off) > 2.0: side = signf(off)
	while stops.size() < TOUCHES:
		var stop := _side_touch(from, goal, side)
		if stop.is_empty(): break
		stops.append(stop)
		side = signf((stop[0] - from).dot((goal - from).cross(Vector3.UP)))
		from = stop[0]
	if stops.is_empty(): return
	_via = stops.pop_front()
	_route = stops


'''+s[j:]
ed('player.gd',[
nolane, plan,
("# In the air he can only bend his flight inside a lane that opens out in front of him. For anything outside it\n# he shoots down to the closest thing he can touch and kicks off that.\n","# He is never pulled through the air. He shoots down to the closest thing he can touch, kicks off it, and\n# bounces off whatever stands beside the way until he reaches the marked spot.\n"),
("const LANE := 2.5                # half the width of the lane right where he is\nconst LANE_OPEN := 0.42          # how much wider it gets per metre ahead\n",""),
("const LANE_SPEED := 13.0         # slower than this he has no momentum worth bending\n","const LONG := 19.0               # a jump longer than this gets a bounce off the ground or a roof on the way\n"),
("	if air and not _in_lane(_perch[0]): _plan_route(_perch[0])\n","	if not (air and _just_below(_perch[0])): _plan_route(_perch[0], air)\n"),
("				if not hit.is_empty(): found.append(_stand(hit.position, hit.normal, d))\n	for q: Array in world.perches_near(from.lerp(goal, 0.5), 8.0)",
"""				if not hit.is_empty(): found.append(_stand(hit.position, hit.normal, d))
		if whole > LONG: # nothing beside him may still leave a roof or the ground to bounce off
			for k: float in ([-last_side] if last_side != 0.0 else [1.0, -1.0]):
				var over := from.lerp(goal, f) + Vector3.UP * 1.0 + across * k * 3.5
				var hit := _ray(over, over - Vector3.UP * 13.0)
				if not hit.is_empty() and hit.position.y > 0.0: found.append(_stand(hit.position, hit.normal, Vector3.DOWN))
	for q: Array in world.perches_near(from.lerp(goal, 0.5), 8.0)"""),
("		if longer > 1.22 or","		if longer > (1.22 if whole < LONG else 1.38) or"),
# a press right as the mark disappears still counts
("	if target and _clear_t < 0.25: return\n	target = []\n","	if target and _clear_t < 0.25: return\n	if target: _old_target = target; target_t = 0.0\n	target = []\n"),
("	if state in [S.HOP, S.KICK] and _hop_buf > 0.0 and not _through:","	if (_hop_buf > 0.0 or _launch_buf > 0.0) and target.is_empty() and _old_target and target_t < 0.20 and state in [S.AIR, S.GROUND, S.PERCH] and _score(_old_target, true) < 9.0: target = _old_target\n	if state in [S.HOP, S.KICK] and _hop_buf > 0.0 and not _through:"),
# leaving solid ground is a jump: up first, then down onto the next surface
("	_path = [a, a + v * _path_len * 0.33, b.lerp(a, 0.25)","	var push := Vector3.UP * (0.8 + d * 0.07) if state not in [S.AIR, S.DASH] else Vector3.ZERO\n	_path = [a, a + v * _path_len * 0.33 + push, b.lerp(a, 0.25)"),
("	var lift := 0.0 if air else 0.5 + d * 0.05 # with nothing to push off, he can only bend his flight\n","	var lift := 0.0 if air else 0.8 + d * 0.07 # with nothing to push off, he can only go down\n"),
("			fx.glow_step(Vector3(foot.x, 0.02, foot.z), Vector3.UP)\n			fx.splash(Vector3(foot.x, 0, foot.z), 0.0)\n			sound.play(\"splash\", randf_range(1.5, 1.8), -12.0)\n",
"			fx.water_step(Vector3(foot.x, 0, foot.z), h)\n			sound.play(\"splash\", randf_range(1.25, 1.7), -7.0)\n"),
])
ed('fx.gd',[
("_pool(\"puff\", b.mesh(pm), 220)","_pool(\"puff\", b.mesh(pm), 460)"),
("_pool(\"ring\", b.mesh(em), 48)","_pool(\"ring\", b.mesh(em), 72)"),
("func glow_step(","""## A foot hitting the water at speed: a crown of drops, a sheet thrown up behind the heel, spreading ripples.
func water_step(p: Vector3, v: Vector3) -> void:
	var hard := clampf(v.length() / 16.0, 0.25, 1.0)
	var back := -v.normalized() if v.length() > 0.5 else Vector3.ZERO
	for i in int(8 + 8 * hard): # crown
		var a := TAU * (i + randf()) / (8 + 8 * hard)
		var out := Vector3(cos(a), 0, sin(a))
		drop(p + out * 0.10, out * randf_range(0.9, 2.2) * hard + back * randf_range(0.0, 1.5) + Vector3.UP * randf_range(2.2, 4.4) * hard, randf_range(0.022, 0.050), randf_range(0.35, 0.62))
	var side := back.cross(Vector3.UP)
	for i in int(14 * hard): # sheet off the heel
		var w := randf_range(-1.0, 1.0)
		drop(p + back * 0.12 + side * w * 0.10, back * randf_range(2.0, 5.5) * hard + side * w * 1.7 + Vector3.UP * randf_range(1.8, 5.2) * hard * (1.0 - 0.4 * absf(w)), randf_range(0.025, 0.062), randf_range(0.40, 0.75))
	for i in 3: puff(p + Vector3.UP * 0.10, back * randf_range(0.6, 2.0) + Vector3(randf_range(-0.7, 0.7), randf_range(0.5, 1.3), randf_range(-0.7, 0.7)), randf_range(0.14, 0.20), randf_range(0.28, 0.45), Color(0.88, 0.97, 1.0))
	ring(p + Vector3.UP * 0.025, 0.55 + 0.35 * hard, 0.38, Color(0.94, 0.99, 1.0, 0.85))
	ring(p + Vector3.UP * 0.020, 1.3 + 0.9 * hard, 1.05, Color(0.84, 0.95, 1.0, 0.42))
	ring(p + Vector3.UP * 0.015, 2.1 + 1.3 * hard, 1.6, Color(0.80, 0.93, 1.0, 0.22))


## A drop of water: falls like water instead of floating like dust.
func drop(p: Vector3, v: Vector3, size: float, life: float) -> void:
	_emit("puff", _puffs, {"p": p, "v": v, "s": size, "life": life, "t": 0.0, "c": Color("e6f7fb"), "g": -15.0})


func glow_step("""),
("			d.v.y += (-7.0 if","			d.v.y += (d.g if d.has(\"g\") else -7.0 if"),
("		puff(p, Vector3(cos(a) * randf_range(0.5, 3.0), randf_range(2.0, 6.5) * (0.5 + strength), sin(a) * randf_range(0.5, 3.0)), randf_range(0.05, 0.13), randf_range(0.4, 0.8), Color(\"d5f0f4\"))\n",
"		drop(p, Vector3(cos(a) * randf_range(0.5, 3.4), randf_range(2.5, 8.0) * (0.5 + strength), sin(a) * randf_range(0.5, 3.4)), randf_range(0.03, 0.09), randf_range(0.5, 1.0))\n"),
("for i in int(6 + 14 * strength):","for i in int(12 + 40 * strength):"),
])
def tests(s):
    o=s.index("					direct += 1\n"); e=s.index("				else:\n					kicked += 1",o)
    return s[:o]+'''					direct += 1
					var to: Vector3 = p._perch[0] - p._path[0]
					if -to.y < 1.4 or -to.y < (to * Vector3(1, 0, 1)).length() * 0.5: pulled += 1; print("   pulled: ", deg, " ", speed, " ", to)
'''+s[e:]
ed('chaintest.gd',[tests,
("				if p._via.is_empty(): bad += 1;","				if p._via.is_empty() and not p._just_below(p._perch[0]): bad += 1;"),
("		var k0 := p.kicks\n","		var k0 := p.kicks\n") if False else (lambda s:s),
("	if args.has(\"--side\"):","""	if args.has("--water"):
		await water_view(); get_tree().quit(); return
	if args.has("--side"):"""),
("## A fixed camera from the side, one picture","""## Running on the river, seen from close behind and from the side.
func water_view() -> void:
	main.hud.visible = false
	var out := Image.create(640 * 4, 360 * 3, false, Image.FORMAT_RGB8)
	var c := Camera3D.new(); c.fov = 45; add_child(c)
	p.place(Vector3(main.world.river_x(60.0), 0.3, 60.0), 0.0); main.cam.yaw = 0.0; main.cam.snap()
	keys(["fwd", "sprint"]); p.h = Vector3(0, 0, -15); p.velocity = p.h; await ticks(90)
	for i in 12:
		if i >= 4:
			c.current = true
			c.global_position = p.shown + (Vector3(3.0, 0.7, 0.8) if i < 8 else Vector3(1.4, 0.8, 2.6)); c.look_at(p.shown + Vector3.UP * 0.45)
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.resize(640, 360); im.convert(Image.FORMAT_RGB8)
		out.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i(i % 4 * 640, i / 4 * 360))
		await ticks(9)
	print("saved, state ", Player.S.keys()[p.state])
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/water.jpg"), 0.9)


## A fixed camera from the side, one picture"""),
('for who: String in ["original", "2nrt"]:','for who: String in ["original"]:'),
# the wall shots need a clean wall and a level camera
("var off := p._hop_dir.cross(Vector3.UP) * 4.6 if row < 4 else (p._n * 3.6 + p._run_dir * 1.6 if row == 4 else p._n.cross(Vector3.UP) * 3.8 + p._n * 0.8)","var off := p._hop_dir.cross(Vector3.UP) * 4.6 if row < 4 else Basis(Vector3.UP, main.cam.yaw) * Vector3(1.6, 0.4, 3.4)"),
])
