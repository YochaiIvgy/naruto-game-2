import sys,re
R=sys.argv[1]
def rd(f):
    b=open(f,'rb').read(); return b.decode('utf8').replace('\r\n','\n'), b'\r\n' in b
def wr(f,s,crlf):
    if crlf: s=s.replace('\n','\r\n')
    open(f,'wb').write(s.encode('utf8'))
def sub(s,o,n,c=1):
    assert s.count(o)==c,(s.count(o),o[:80]); return s.replace(o,n)
f=R+'/player.gd'; s,cr=rd(f)
s=sub(s,"SWIM, HOP, PERCH }","SWIM, HOP, PERCH, KICK }")
s=sub(s,"const AIR_RANGE := 34.0\nconst AIR_RISE := 0.6            # in the air: furthest a spot can be above his feet\n",
"""# In the air he can only bend his flight inside a lane that opens out in front of him. For anything outside it
# he shoots down to the closest thing he can touch and kicks off that.
const LANE := 2.5                # half the width of the lane right where he is
const LANE_OPEN := 0.42          # how much wider it gets per metre ahead
const DIVE := 58.0
const KICK := 0.045              # time spent on the surface he kicks off
""")
s=sub(s,"var strict := true               # in the air, only spots at his height or below can be marked\n",
"""var _via := []                   # surface to kick off on the way: [position, normal, water]
var _land_at := Vector3.ZERO     # where the zip ends
var kicks := 0
""")
s=s.replace("S.HOP, S.PERCH]","S.HOP, S.KICK, S.PERCH]")
s=sub(s,"	if state == S.HOP and _hop_buf > 0.0 and not _through:","	if state in [S.HOP, S.KICK] and _hop_buf > 0.0 and not _through:")
s=sub(s,"state not in [S.HOP, S.VAULT, S.SWIM] and not (_leaping","state not in [S.HOP, S.KICK, S.VAULT, S.SWIM] and not (_leaping")
s=sub(s,"[S.VAULT, S.SWIM, S.DASH, S.HOP]","[S.VAULT, S.SWIM, S.DASH, S.HOP, S.KICK]")
s=sub(s,"		S.PERCH: _hold_perch()\n","		S.PERCH: _hold_perch()\n		S.KICK: _kick_off()\n")
s=sub(s,"	if state == S.HOP and _next: return","	if state in [S.HOP, S.KICK] and _next: return")
s=sub(s,"	return _path[3] if state == S.HOP else global_position","	return _land_at if state in [S.HOP, S.KICK] else global_position")
s=sub(s,"	var limits := strict and state in [S.AIR, S.GLIDE, S.DASH]\n","")
s=sub(s,"(AIR_RANGE if limits else HOP_RANGE)","HOP_RANGE")
s=sub(s,"	if limits and q[0].y > global_position.y + AIR_RISE + (1.6 if held else 0.0): return 9.0\n","")
s=sub(s,"-0.08 if limits else 0.10","0.10")
s=sub(s,"		S.HOP:\n			_launch_buf = 0.0\n			if _next","		S.HOP, S.KICK:\n			_launch_buf = 0.0\n			if _next")
i=s.index("func _start_hop(through: bool)"); j=s.index("func _hop() -> void:"); k=s.index("	if u < 1.0: return\n	_go(S.PERCH)\n")
s=s[:i]+'''func _start_hop(through: bool) -> void:
	var air := state in [S.AIR, S.GLIDE, S.DASH]
	_hop_buf = 0.0; _launch_buf = 0.0
	_through = through
	_next = []; _next_e = false; _via = []
	if state == S.PERCH and _t > FLOW: chain = 0
	_perch = _pick()
	target = []; _old_target = []
	_land_at = _perch[0]
	if air and not _in_lane(_perch[0]): _via = _find_touch(_perch[0])
	sound.play("snap", 0.95 + 0.05 * mini(chain, 5))
	cam.kick(0.55)
	if _via: _dive_to(_via[0])
	else: _fly(air)
	var c := global_position + Vector3.UP * 0.9
	fx.ring(c, 1.1, 0.28, Color(1, 0.8, 0.45, 0.9), (_path[3] - global_position).normalized())
	if not air: fx.dust(global_position, 5, 2.0, _ground_col())


## Can he get there from the air by only bending the way he is already flying?
func _in_lane(b: Vector3) -> bool:
	var to := b - global_position
	if to.y > maxf(velocity.y, 0.0) * maxf(velocity.y, 0.0) / 42.0 + 1.0: return false # higher than he is rising
	var flat := to * Vector3(1, 0, 1)
	if h.length() < 4.0: return flat.length() < LANE - to.y * LANE_OPEN # no speed: only roughly below him
	var ahead := flat.dot(h.normalized())
	return ahead > 0.0 and absf(flat.cross(h.normalized()).y) < LANE + ahead * LANE_OPEN


## The closest surface he can shoot down to that has a free way on to the goal: [position, normal, water].
func _find_touch(goal: Vector3) -> Array:
	var from := global_position + Vector3.UP * 0.8
	var toward := ((goal - from) * Vector3(1, 0, 1)).normalized()
	var fast := h.length() > 4.0
	var way := h.normalized() if fast else toward
	var rays: Array[Vector3] = [Vector3.DOWN]
	for i in 12:
		var side := way.rotated(Vector3.UP, TAU * i / 12.0)
		for slope: float in [0.65, 0.95, 1.25]: rays.append(side * cos(slope) - Vector3.UP * sin(slope))
	if fast: # a wall he is flying at counts too
		for a: float in [0.0, 0.2, -0.2, 0.38, -0.38]:
			for slope: float in [0.05, 0.30]: rays.append(way.rotated(Vector3.UP, a) * cos(slope) - Vector3.UP * sin(slope))
	var best := []
	var least := 1e9
	for d in rays:
		var hit := _ray(from, from + d * 90.0)
		var p := Vector3.ZERO; var n := Vector3.UP; var wet := false
		if not hit.is_empty(): p = hit.position; n = hit.normal
		if d.y < -0.05 and (hit.is_empty() or p.y < 0.0): # the river counts as ground for a moment
			var w := from - d * (from.y / d.y)
			if world.height(w.x, w.z) < -0.3: p = w; n = Vector3.UP; wet = true
		if hit.is_empty() and not wet: continue
		if n.dot(d) > 0.0: n = -n
		if n.y < -0.2: continue
		var at := p
		if n.y < 0.5: # a wall: stand sideways on it
			n = Vector3(n.x, 0, n.z).normalized()
			at = p + n * 0.42 - Vector3.UP * 0.5
			if n.dot(toward) < 0.05: continue # it would push him the wrong way
		elif not _ray(p + Vector3.UP * 0.1, p + Vector3.UP * 1.6).is_empty(): continue
		var cost := from.distance_to(p) + 0.15 * at.distance_to(goal)
		if n.y < 0.5: cost -= 3.0 # walls make the better zigzag
		if fast: cost += 0.12 * h.length() * way.angle_to((d * Vector3(1, 0, 1)).normalized() if absf(d.y) < 0.99 else way)
		var eye := at + Vector3.UP * 0.9 + n * 0.2
		var end := goal + Vector3.UP * 0.8
		var block := _ray(eye, end)
		if not block.is_empty() and end.distance_to(block.position) > 1.5: cost += 60.0
		if cost < least: least = cost; best = [at, n, wet]
	return best


## First half of a zigzag: head first down to the surface.
func _dive_to(b: Vector3) -> void:
	var a := global_position
	var d := a.distance_to(b)
	_path_len = clampf(d / DIVE, 0.06, 0.70)
	var v := (h + Vector3.UP * clampf(velocity.y, -20.0, 4.0)).limit_length(28.0)
	_path = [a, a + v * _path_len * 0.33, b.lerp(a, 0.25) + _via[1] * minf(d * 0.08, 1.2), b]
	_reset_air()
	_go(S.HOP)
	var flat := (b - a) * Vector3(1, 0, 1)
	if flat.length() > 1.0: _hop_dir = flat.normalized()
	elif h.length() > 1.0: _hop_dir = h.normalized()
	h = flat.limit_length(1.0) * minf(flat.length() / _path_len, 34.0)
	velocity = (b - a) / _path_len
	rig.hop_len = _path_len
	rig.hop_tilt = (b - a).normalized().y * 50.0


## The flight that ends on the marked spot.
func _fly(air: bool) -> void:
	var a := global_position
	var b: Vector3 = _perch[0]
	var flat := (b - a) * Vector3(1, 0, 1)
	_hop_dir = flat.normalized() if flat.length() > 0.5 else Vector3(-sin(facing), 0, -cos(facing))
	if _perch[1] == World.P.TRUNK: # land on the side of the trunk, alternating left and right
		var right := _hop_dir.cross(Vector3.UP)
		var out: Vector3 = _perch[4]
		_hop_side = -_hop_side if out == Vector3.ZERO else (-1.0 if out.dot(right) > 0.0 else 1.0)
		_n = right * -_hop_side if out == Vector3.ZERO else out
		b += _n * (float(_perch[2]) + 0.42) - Vector3.UP * 0.5
	_land_at = b
	var d := a.distance_to(b)
	_path_len = clampf(d / (HOP_SPEED + 3.0 * mini(chain, 5)), 0.14, 0.50) if _through or not _via.is_empty() else clampf(d / Q_SPEED, 0.16, 0.55)
	var v := Vector3(h.x, maxf(velocity.y, -12.0 if air else 0.0), h.z).limit_length(28.0)
	var lift := 0.0 if air else 0.5 + d * 0.05 # with nothing to push off, he can only bend his flight
	_path = [a, a + v * _path_len * 0.30 + Vector3.UP * lift, b - _hop_dir * minf(d * 0.22, 4.0) + Vector3.UP * (0.3 if _perch[1] == World.P.TRUNK else (0.7 if air else 1.8)), b]
	_via = []
	_reset_air()
	_go(S.HOP)
	h = _hop_dir * minf(d / _path_len, 34.0)
	velocity = h
	rig.hop_len = _path_len
	rig.hop_tilt = clampf((b - a).normalized().y * 50.0, -50.0, 30.0)


## Feet on the surface: one hard push and he is off to the marked spot.
func _kick_off() -> void:
	velocity = Vector3.ZERO
	if _t < KICK: return
	var n: Vector3 = _via[1]
	var at: Vector3 = global_position + (Vector3.UP * 0.05 if n.y > 0.5 else Vector3.UP * 0.6 - n * 0.38)
	h = _hop_dir * 22.0 + (n * 14.0 if n.y < 0.5 else Vector3.ZERO)
	velocity = h
	_fly(false)
	cam.kick(0.8)
	sound.play("leap", 1.18, -4.0)
	fx.ring(at, 1.3, 0.30, Color(1, 0.8, 0.45, 0.95), n)


func _touch_down() -> void:
	kicks += 1
	_go(S.KICK)
	var n: Vector3 = _via[1]
	var to := (_perch[0] - global_position) * Vector3(1, 0, 1)
	if to.length() > 0.5: _hop_dir = to.normalized()
	h = _hop_dir * 20.0 # keeps the camera and scarf moving through the touch
	velocity = Vector3.ZERO
	_peak = global_position.y
	var right := _hop_dir.cross(Vector3.UP)
	rig.side = -1.0 if n.dot(right) > 0.0 else 1.0
	rig.kick_lean = Vector2(0, 0) if n.y > 0.5 else Vector2(absf(n.dot(right)), n.dot(_hop_dir))
	cam.kick(-0.35)
	if _via[2]:
		fx.splash(Vector3(global_position.x, 0, global_position.z), 0.6)
		sound.play("splash", 1.2)
	else:
		fx.dust(global_position + (Vector3.ZERO if n.y > 0.5 else Vector3.UP * 0.6 - n * 0.38), 9, 3.0, _ground_col(), n)
		sound.play("thunk", 1.25, -2.0)


'''+s[j:]
s=sub(s,"	if u < 1.0: return\n	_go(S.PERCH)\n","	if u < 1.0: return\n	if _via: _touch_down(); return\n	_go(S.PERCH)\n")
s=sub(s,"		S.HOP: want = atan2","		S.HOP, S.KICK: want = atan2")
s=sub(s,"S.DASH, S.HOP] else 14.0","S.DASH, S.HOP, S.KICK] else 14.0")
s=sub(s,'		S.HOP: rig.set_state("hop", 0.05)\n','		S.HOP: rig.set_state("hop" if _via.is_empty() else "swoop", 0.05)\n		S.KICK: rig.set_state("kick", 0.03)\n')
s=sub(s,"S.WATER, S.HOP] else 0.0","S.WATER, S.HOP, S.KICK] else 0.0")
assert 'strict' not in s and 'AIR_RISE' not in s
wr(f,s,cr)

f=R+'/rig.gd'; s,cr=rd(f)
s=sub(s,"var hop_len := 0.3\n","var hop_len := 0.3\nvar hop_tilt := 0.0             # nose up or down along the line of flight, degrees\nvar kick_lean := Vector2.ZERO  # how far the wall is to the side, and behind him\n")
s=sub(s,'		"hop": #','		"hop", "swoop": #')
s=sub(s,'			p["_pitch"] = lerpf(-52, 12, a)\n','''			p["_pitch"] = lerpf(-52 + hop_tilt, 12, a)
			if state == "swoop": # one leg reaches for the surface, the other stays loaded
				p["legL"] = p["legL"].lerp(Vector3(18, 0, -8), a); p["shinL"] = p["shinL"].lerp(Vector3(-30, 0, 0), a)
		"kick": # one deep crouch against the surface, body already leaning at the goal
			var c := 1.0 - 0.35 * smoothstep(0.02, 0.05, t)
			p = {"hips": Vector3(-14, 0, 0), "spine": Vector3(-22 * c, 0, 0), "chest": Vector3(-16 * c, 0, 0), "neck": Vector3(22, 0, 0), "head": Vector3(24, 0, 0),
				"legR": Vector3(104 * c, 0, 10), "shinR": Vector3(-122 * c, 0, 0), "footR": Vector3(30, 0, 0), "legL": Vector3(58 * c, 0, -14), "shinL": Vector3(-112 * c, 0, 0), "footL": Vector3(26, 0, 0)}
			_both(p, "arm", Vector3(-52, 0, 26)); _both(p, "fore", Vector3(8, 0, 0)); _both(p, "hand", Vector3(-14, 0, 0))
			p["_roll"] = 60.0 * side * kick_lean.x
			p["_pitch"] = -16.0 - 48.0 * maxf(kick_lean.y, 0.0)
			if kick_lean == Vector2.ZERO: p["_ground"] = true
''')
s=sub(s,'"hop", "perch"','"hop", "swoop", "kick", "perch"')
wr(f,s,cr)

f=R+'/camera_rig.gd'; s,cr=rd(f)
s=sub(s,"Player.S.HOP, Player.S.PERCH]","Player.S.HOP, Player.S.KICK, Player.S.PERCH]",2)
s=sub(s,"player.state == Player.S.HOP else","player.state in [Player.S.HOP, Player.S.KICK] else")
wr(f,s,cr)

f=R+'/hud.gd'; s,cr=rd(f)
i=s.index("	var aim := Button.new()"); j=s.index('	add.call("Quit"'); s=s[:i]+s[j:]
s=sub(s,"[Player.S.HOP, Player.S.PERCH]","[Player.S.HOP, Player.S.KICK, Player.S.PERCH]")
s=sub(s,"		spot = player._path[3]","		spot = player._land_at")
wr(f,s,cr)

f=R+'/chaintest.gd'; s,cr=rd(f)
s=sub(s,'	p.strict = not OS.get_cmdline_user_args().has("--free")\n','')
s=sub(s,"	if not p.strict: return\n","")
s=s.replace("[Player.S.HOP, Player.S.PERCH]","[Player.S.HOP, Player.S.KICK, Player.S.PERCH]")
s=s.replace("while p.state == Player.S.HOP","while p.state in [Player.S.HOP, Player.S.KICK]")
s=sub(s,"	keys([])\n	var secs :=","	keys([])\n	print(\"   kicked off something %d times\" % (p.kicks - kicks0))\n	var secs :=")
s=sub(s,"	var t0 := Time.get_ticks_msec(); var from","	var kicks0 := p.kicks\n	var t0 := Time.get_ticks_msec(); var from")
s=sub(s,'	if args.has("--b"):','''	if args.has("--c"):
		await zigzags("zigzag, forest", [g.call(-190, 40), g.call(-300, 60), g.call(-160, 150)])
		await zigzags("zigzag, town", [Vector3(14, 3.4, 84), Vector3(-53, 3.4, 80), Vector3(14, 3.4, -20)])
		done(); return
	if args.has("--side"):
		await side_view(); get_tree().quit(); return
	if args.has("--b"):''')
s=sub(s,"func done() -> void:",'''## Jumps, looks somewhere at an angle to the flight and presses Q in the air.
## Checks that he is only ever pulled inside the lane, and otherwise touches something solid first.
func zigzags(label: String, starts: Array) -> void:
	var tried := 0; var kicked := 0; var direct := 0; var ignored := 0; var pulled := 0; var ghost := 0; var blocked := 0; var walls := 0
	var slow := 0.0; var total := 0.0; var missed := 0; var jerk := 0.0
	for s: Vector3 in starts:
		for deg: float in [0.0, 35.0, -60.0, 90.0, -90.0, 130.0, -150.0, 180.0]:
			for speed: float in [0.0, 26.0]:
				keys([]); p.place(s + Vector3.UP * (0.0 if speed == 0.0 else 9.0), 0.0); p.chain = 0; p.lit = false; p.target = []; p._perch = []
				main.cam.yaw = deg_to_rad(deg); main.cam.pitch = -0.05; main.cam.snap()
				if speed == 0.0:
					await ticks(20); await press("jump"); await ticks(12)
				else:
					p.h = Vector3(0, 0, -speed); p.velocity = p.h + Vector3.UP * 6.0
					await ticks(14)
				var n := 0
				while p.target.is_empty() and p.state == Player.S.AIR and n < 40: n += 1; await ticks(1)
				if p.target.is_empty() or p.state != Player.S.AIR: missed += 1; continue
				tried += 1
				var k0 := p.kicks
				Input.action_press("hop"); await ticks(1); await ticks(1); Input.action_release("hop")
				if p.state != Player.S.HOP: ignored += 1; continue
				var via: Array = p._via.duplicate()
				if via.is_empty():
					direct += 1
					var a: Vector3 = p._path[0]
					var to: Vector3 = p._land_at - a
					var off := absf(rad_to_deg(Vector3(0, 0, -1).signed_angle_to(to * Vector3(1, 0, 1), Vector3.UP)))
					if (speed == 0.0 and (to * Vector3(1, 0, 1)).length() > 6.0) or (speed > 0.0 and off > 50.0) or to.y > 3.5: pulled += 1; print("   pulled: ", deg, " ", speed, " ", to)
				else:
					kicked += 1; walls += int(via[1].y < 0.5)
					var c: Vector3 = via[0] + Vector3.UP * 0.5
					var solid: bool = via[2] or not p._ray(c, c - via[1] * 1.6 if via[1].y > 0.5 else via[0] + Vector3.UP * 0.5 - via[1] * 1.0).is_empty()
					if not solid: ghost += 1; print("   nothing there: ", via)
					var eye: Vector3 = via[0] + Vector3.UP * 0.9 + via[1] * 0.2
					var goal: Vector3 = p._perch[0] + Vector3.UP * 0.8
					var b := p._ray(eye, goal)
					if not b.is_empty() and goal.distance_to(b.position) > 1.6: blocked += 1
				var t := 0; var was := p.global_position
				while p.state in [Player.S.HOP, Player.S.KICK] and t < 300:
					t += 1; await ticks(1)
					jerk = maxf(jerk, p.global_position.distance_to(was)); was = p.global_position
				if p.state != Player.S.PERCH or p.global_position.distance_to(p._land_at) > 0.1 or p.kicks - k0 != int(not via.is_empty()): ignored += 1; print("   did not arrive: ", Player.S.keys()[p.state])
				slow = maxf(slow, t / 120.0); total += t / 120.0
	keys([])
	check(label, ignored == 0 and pulled == 0 and ghost == 0 and kicked > 10 and jerk < 1.6, "%d presses: %d straight, %d kicked (%d off walls), pulled %d, nothing under him %d, way blocked %d, ignored %d, avg %.2f s, longest %.2f s, biggest step %.2f m, no target %d" % [tried, direct, kicked, walls, pulled, ghost, blocked, ignored, total / maxf(tried, 1), slow, jerk, missed])


## A fixed camera from the side: jump, dive, kick, fly, land.
func side_view() -> void:
	main.hud.visible = false
	var c := Camera3D.new(); c.fov = 50; add_child(c)
	var out := Image.create(320 * 8, 270 * 4, false, Image.FORMAT_RGB8)
	var row := 0
	for q: Array in [[Vector3(14, 3.4, 84), 90.0, 26.0], [Vector3(14, 3.4, 84), -90.0, 26.0], [Vector3(-190, 0, 40), 130.0, 26.0], [Vector3(14, 3.4, -20), 180.0, 26.0]]:
		var at: Vector3 = q[0]
		if at.y == 0.0: at.y = main.world.height(at.x, at.z)
		keys([]); p.place(at + Vector3.UP * 9.0, 0.0); main.cam.yaw = deg_to_rad(q[1]); main.cam.pitch = -0.05; main.cam.snap(); main.cam.cam.current = true
		p.h = Vector3(0, 0, -q[2]); p.velocity = p.h + Vector3.UP * 6.0
		await ticks(14)
		for i in 40:
			if p.target: break
			await ticks(1)
		p._start_hop(false)
		if p._via.is_empty(): print("row %d went straight" % row)
		c.current = true
		var f := 0; var last := -1; var n := 0
		while f < 8 and n < 400:
			n += 1
			await get_tree().process_frame
			var u := p._t / p._path_len
			var step := 7
			if p.state == Player.S.HOP and p._via: step = 0 if u < 0.45 else 1 if u < 0.85 else 2
			elif p.state == Player.S.KICK: step = 3
			elif p.state == Player.S.HOP: step = 4 if u < 0.35 else 5 if u < 0.75 else 6
			if step <= last: continue
			last = step; f = step + 1
			var look := p.shown + Vector3.UP * 0.9
			c.global_position = look + p._hop_dir.cross(Vector3.UP) * 4.4 + Vector3.UP * 0.6; c.look_at(look)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			var s := im.get_height(); var w := int(s * 320.0 / 270.0)
			var part := im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, s)); part.resize(320, 270)
			out.blit_rect(part, Rect2i(0, 0, 320, 270), Vector2i(step * 320, row * 270))
		row += 1
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/zigzag.jpg"), 0.9)
	print("side view saved")


func done() -> void:''')
wr(f,s,cr)
