import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for r in reps:
        if callable(r): s=r(s); continue
        o,n=r
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
PLAN='''## Every touch between here and the goal: [touch, touch, ...]. Looks at everything he could reach along the way
## and takes the run of touches that carries his momentum best: ahead when he flies ahead, up walls and trunks
## when the goal is up, never back on himself, and never twice off the ground.
func _weave(start: Vector3, goal: Vector3, air: bool, vel: Vector3, on_ground: bool) -> Array:
	var line := goal - start
	var whole := line.length()
	if whole < 1.0: return []
	var axis := line / whole
	var flat := line * Vector3(1, 0, 1)
	flat = flat.normalized() if flat.length() > 1.0 else Vector3(-sin(facing), 0, -cos(facing))
	var across := flat.cross(Vector3.UP)
	var steep := clampf(axis.y, 0.0, 1.0)
	var fast := clampf(vel.length() / LEAP, 0.0, 1.3) if air else 0.0
	var heading := (vel * Vector3(1, 0.5, 1)).normalized() if fast > 0.1 else axis
	var falls := air and _just_below(goal) # he can come down on it by himself, touches only make it better
	var nodes := _touchables(start, goal, air, vel)
	var best: Array = []
	var least := 0.05 if not air or falls else 1e9 # what going without any touch is worth
	# [cost, touches, position, progress, side, last was ground, length, direction]
	var paths: Array = [[0.0, [], start, -1.0, 0.0, on_ground, 0.0, heading]]
	for depth in TOUCHES:
		var next: Array = []
		for w: Array in paths:
			for q: Array in nodes:
				var at: Vector3 = q[0]
				var d := at - (w[2] as Vector3)
				var l := d.length()
				if l > (30.0 if depth == 0 and air else 17.0) or (l < 4.5 and not (depth == 0 and air)): continue
				var on := (at - start).dot(axis) / whole
				if on > 0.96 or on < (-0.25 if depth == 0 and air else w[3] + 3.0 / whole): continue
				var b := at.distance_to(goal)
				if b < 3.0: continue
				if falls and depth == 0 and at.y > start.y - 1.0: continue
				var n: Vector3 = q[1]
				var wall := n.y < 0.5
				var out := (goal - at) * Vector3(1, 0, 1)
				if wall and out.length() > 1.5 and n.dot(out.normalized()) < 0.0: continue # it would push him the wrong way
				var dir := d / maxf(l, 0.01)
				var c: float = w[0]
				var bend: float = (w[7] as Vector3).angle_to((dir * Vector3(1, 0.5, 1)).normalized() if depth == 0 else dir)
				if depth == 0 and air: c += fast * bend * bend * 0.60
				elif depth > 0: c += maxf(bend - 1.25, 0.0) * 0.55
				var aside := (at - start).dot(across)
				c += maxf(absf(aside) - 5.0, 0.0) * 0.05
				if depth == 0: c += absf(aside) * 0.02 * fast
				c += maxf(lerpf(start.y, goal.y, clampf(on, 0.0, 1.0)) - at.y - 3.0, 0.0) * (0.015 + 0.05 * steep) # dropping far off the line
				if depth > 0 and steep > 0.25: c += maxf(w[2].y - at.y, 0.0) * 0.10 * steep # going up means up
				if q[3]: c += 0.75 if w[5] else 0.10
				else:
					c -= 0.25 + (0.06 if wall else 0.0) + (0.10 if wall and steep > 0.35 else 0.0)
					var side := signf((at - (w[2] as Vector3)).dot(across))
					if w[4] != 0.0: c += -0.06 if side != w[4] else 0.06
				if q.size() > 4: c -= 0.35 # still right above the spot he jumped off
				var far: float = w[6] + l
				next.append([c, w, q, on, signf((at - (w[2] as Vector3)).dot(across)), far, dir, c + 1.3 * ((far + b) / whole - 1.0), b])
		next.sort_custom(func(x: Array, y: Array) -> bool: return x[7] < y[7])
		paths = []
		var tries := 0
		for x: Array in next:
			if tries >= 22 or paths.size() >= 5: break
			tries += 1
			var w: Array = x[1]
			var q: Array = x[2]
			if not _open(w[2], q[0]): continue
			paths.append([x[0], w[1] + [q], q[0], x[3], x[4], q[3], x[5], x[6]])
			var turn: float = (x[6] as Vector3).angle_to(goal - q[0])
			var sum: float = x[7] + maxf(turn - 1.25, 0.0) * 0.55
			if sum < least and _open(q[0] + (q[1] as Vector3) * 0.2, goal): least = sum; best = paths[-1][1]
		if paths.is_empty(): break
	if best.is_empty() and air and not falls: # nothing sits well: the closest thing below him still beats a pull
		var last := _find_touch(goal)
		if last: best = [last]
	return best


## Everything he could put a foot on between two points: [position, normal, water, ground, (just left)].
func _touchables(start: Vector3, goal: Vector3, air: bool, vel: Vector3) -> Array:
	var line := goal - start
	var whole := line.length()
	var axis := line / whole
	var flat := (line * Vector3(1, 0, 1)).normalized() if (line * Vector3(1, 0, 1)).length() > 1.0 else Vector3(-sin(facing), 0, -cos(facing))
	var across := flat.cross(Vector3.UP)
	var raw: Array = []
	var stops := clampi(int(whole / 5.0), 1, 7)
	for i in stops:
		var p := start + line * ((i + 1.0) / (stops + 1.0)) + Vector3.UP
		var aims: Array[Vector3] = [Vector3.DOWN * 16.0]
		for k: float in [1.0, -1.0]:
			for dip: float in [0.0, -0.6, -1.5]: aims.append((across * k + Vector3.UP * dip).normalized() * 11.0)
		if axis.y > 0.3: aims.append(flat * 10.0); aims.append((flat + across).normalized() * 10.0); aims.append((flat - across).normalized() * 10.0)
		for a in aims: _feel(raw, p, a)
	if air: # ahead along the way he is flying, a little to either side, then steeper
		var from := start + Vector3.UP * 0.8
		var way := (vel * Vector3(1, 0, 1)).normalized() if (vel * Vector3(1, 0, 1)).length() > 4.0 else flat
		for turn: float in [0.0, 0.3, -0.3, 0.75, -0.75]:
			for slope: float in [0.10, 0.30, 0.55, 0.90]: _feel(raw, from, (way.rotated(Vector3.UP, turn) * cos(slope) - Vector3.UP * sin(slope)) * 45.0)
		for slope: float in [0.45, 0.80]: _feel(raw, from, (flat * cos(slope) - Vector3.UP * sin(slope)) * 45.0)
		_feel(raw, from, Vector3.DOWN * 60.0)
		if _stood and _t < 0.8 and start.distance_to(_stood[0]) < 5.0 and start.y > _stood[0].y - 0.3: raw.append([_stood[0], _stood[1], false, false, true])
	var soft := 0
	for q: Array in world.perches_near(start.lerp(goal, 0.5), whole * 0.5 + 4.0): # treetops are soft, no ray finds them
		if q[1] == World.P.TRUNK or q[3] < 0 or is_same(q, _perch) or soft > 13: continue
		var d: Vector3 = q[0] - start
		var on := clampf(d.dot(axis), 0.0, whole)
		if d.distance_to(axis * on) > 9.0 or not _can_hop(q, q[0] + Vector3.UP * 2.0): continue
		soft += 1
		raw.append([q[0], Vector3.UP, false, false])
	var out: Array = []
	for q: Array in raw:
		var twin := false
		for o: Array in out:
			if o[0].distance_squared_to(q[0]) < 5.0 and (o[1] as Vector3).dot(q[1]) > 0.7: twin = true; break
		if not twin: out.append(q)
	return out


func _feel(into: Array, from: Vector3, reach: Vector3) -> void:
	var hit := _ray(from, from + reach)
	var d := reach.normalized()
	if d.y < -0.05 and from.y > 0.0 and (hit.is_empty() or hit.position.y < 0.0): # the river counts as ground for a moment
		var w := from - d * (from.y / d.y)
		if from.distance_to(w) <= reach.length() and world.height(w.x, w.z) < -0.3:
			into.append([w, Vector3.UP, true, true]); return
	if hit.is_empty(): return
	var q := _stand(hit.position, hit.normal, d)
	if q: into.append([q[0], q[1], q[2], q[1].y > 0.5 and q[0].y < world.height(q[0].x, q[0].z) + 0.7])


## A new target in the middle of a zigzag: the next thing he touches sends him there instead.
func _redirect(q: Array) -> void:
	_perch = q
	_land_at = q[0]
	_next = []; _next_e = false
	target = []; _old_target = []
	_route = _weave(_via[0], q[0], false, Vector3.ZERO, _via[1].y > 0.5 and _via[0].y < world.height(_via[0].x, _via[0].z) + 0.7)
	sound.play("snap", 1.15, -4.0)


'''
def plan(s):
    i=s.index("## Every touch between here and the goal. The first gives him"); j=s.index("## Where his feet go on a surface")
    s=s[:i]+PLAN+s[j:]
    return s
ed('player.gd',[plan,
("const STEPS: Array[float] = [7.0, 9.5, 12.5] # how far ahead he looks for the next thing to touch, metres\n",""),
("	_plan_route(_perch[0], air)\n","	_route = _weave(global_position, _perch[0], air, Vector3(h.x, velocity.y, h.z), state in [S.GROUND, S.ROLL, S.WATER])\n	if _route: _via = _route.pop_front()\n"),
("			if _next: _next_e = true\n			else: _go_on()\n","			if _next: _next_e = true\n			elif _through and target and _via: _redirect(_pick())\n			else: _go_on()\n"),
("(_through and state in [S.HOP, S.KICK, S.PERCH]):","(_through and state == S.PERCH):"),
("	return _land_at if state in [S.HOP, S.KICK] else global_position","	if state in [S.HOP, S.KICK]: return _via[0] if _via else _land_at # a new target is reached from the next touch\n	return global_position"),
("	if state in [S.HOP, S.KICK] and _hop_buf > 0.0 and not _through:\n		if _next: _hop_buf = 0.0\n		elif target:\n			_next = _pick(); _hop_buf = 0.0\n			target = _next\n		else: _hop_buf",
 "	if state in [S.HOP, S.KICK] and _hop_buf > 0.0:\n		if target and _via: _redirect(_pick()); _hop_buf = 0.0\n		elif _next: _hop_buf = 0.0\n		elif target: # past the last touch: land first, then go on\n			_next = _pick(); _hop_buf = 0.0\n			_through = false\n		elif not _through: _hop_buf"),
])
def marker(s):
    i=s.index("	var spot := Vector3.INF\n"); j=s.index("	if player.chain > 1:",i)
    return s[:i]+'''	# where he is going: solid green. What Q or E would pick next: open white.
	var going := player.state in [Player.S.HOP, Player.S.KICK]
	if going: _mark(c, cam, player._next[0] if player._next else player._land_at, true)
	if player.target and not (going and player._next): _mark(c, cam, player.target[0], false)
'''+s[j:]
ed('hud.gd',[marker,
("	var cam := player.cam.cam\n	var font := ThemeDB.fallback_font\n","	var cam := player.cam.cam\n	var font := ThemeDB.fallback_font\n"),
("func _paint() -> void:\n",'''## Bright with a thick dark edge: nothing in the world is both, so it reads on leaves, roofs and sky.
func _mark(c: Control, cam: Camera3D, spot: Vector3, locked: bool) -> void:
	if cam.is_position_behind(spot + Vector3.UP * 0.7): return
	var s := cam.unproject_position(spot + Vector3.UP * 0.7)
	var k := maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6)
	for pass_i in 2:
		var ink := Color(0.04, 0.02, 0.07, 0.92) if pass_i == 0 else (Color("7dff9a") if locked else Color("ffffff"))
		var fat := 5.0 * k if pass_i == 0 else 0.0
		if locked:
			var r := 13.0 * k + fat * 0.75
			c.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -r), s + Vector2(r, 0), s + Vector2(0, r), s + Vector2(-r, 0)]), ink)
			continue
		c.draw_circle(s, 4.5 * k + fat * 0.5, ink)
		for q in 4:
			var d := Vector2.from_angle(PI * 0.5 * q)
			var side := d.orthogonal()
			var tip := s + d * 25.0 * k
			var arm := 10.0 * k + (1.8 * k if pass_i == 0 else 0.0)
			c.draw_polyline(PackedVector2Array([tip - d * arm + side * arm, tip, tip - d * arm - side * arm]), ink, 4.0 * k + fat, true)


func _paint() -> void:
'''),
])
ed('chaintest.gd',[
("	await press(); await press(); await press(\"launch\")\n	var first := p._perch; var k := 0\n","	await press(); var first := p._perch; await press(); await press(\"launch\")\n	var k := 0\n"),
("while p.target.is_empty() and p.state == Player.S.AIR and n < 40:","while (p.target.is_empty() or p._clear_t > 0.06) and p.state == Player.S.AIR and n < 40:"),
("	var slow := 0.0; var total := 0.0; var missed","	var twice := 0; var back := 0; var sharp := 0.0; var ahead := 0; var down := 0; var ups := 0; var think := 0\n	var slow := 0.0; var total := 0.0; var missed"),
("				var need := int(","""				# does the plan carry his momentum?
				if via:
					var all: Array = [via] + p._route
					var t9 := Time.get_ticks_usec()
					p._weave(p._path[0], p._perch[0], true, Vector3(0, 0, -speed), false)
					think = maxi(think, Time.get_ticks_usec() - t9)
					var start9: Vector3 = p._path[0]; var to9: Vector3 = p._perch[0] - start9
					var on := -9.0
					for i9 in all.size():
						var pos: Vector3 = all[i9][0]
						if i9 > 0 and all[i9].size() > 3 and all[i9 - 1].size() > 3 and all[i9][3] and all[i9 - 1][3]: twice += 1
						var o9 := (pos - start9).dot(to9.normalized())
						if o9 < on: back += 1
						on = o9
						if i9 > 0 and to9.y > to9.length() * 0.35: ups += 1; down += int(pos.y < all[i9 - 1][0].y - 1.5)
					if speed > 0.0 and absf(deg) < 40.0:
						var leg: Vector3 = (via[0] - start9) * Vector3(1, 0, 1)
						if leg.length() > 1.0: ahead += 1; sharp += absf(rad_to_deg(Vector3(0, 0, -1).signed_angle_to(leg, Vector3.UP)))
				var need := int("""),
("				if p.state != Player.S.PERCH or p.global","				if p.state != Player.S.PERCH or p.global"),
("ignored == 0 and pulled == 0","ignored == 0 and twice == 0 and back == 0 and pulled == 0"),
("	keys([])\n	check(label, ignored","	keys([])\n	print(\"   momentum: off the ground twice %d, backwards %d, flying ahead his first touch is %.0f degrees off his line (%d), going up he dropped %d of %d, planning at most %.1f ms\" % [twice, back, sharp / maxf(ahead, 1), ahead, down, ups, think / 1000.0])\n	check(label, ignored"),
])
s=open(R+'/chaintest.gd','rb').read().decode()
o="	# E launches whenever it is pressed"
assert s.count(o)==1
s=s.replace(o,'''	# a new target in the middle of a zigzag
	var moved := 0; var tried := 0
	for deg: float in [50.0, -50.0, 80.0, -80.0, 30.0, -30.0]:
		keys([]); p.place(Vector3(14, 12.0, 84), 0); p.lit = false; p._perch = []; turn_to(Vector3(40, 12, -125), 1.0); main.cam.pitch = -0.05; main.cam.snap()
		p.h = Vector3(0, 0, -26); p.velocity = p.h + Vector3.UP * 6.0
		await ticks(20)
		if p.target.is_empty(): continue
		await press()
		var was := p._perch
		main.cam.yaw += deg_to_rad(deg)
		for i in 12:
			await ticks(1)
			if p.target and p._via: break
		if p.target.is_empty() or p._via.is_empty(): continue
		tried += 1
		await press()
		var k2 := 0
		while p.state in [Player.S.HOP, Player.S.KICK] and k2 < 300: k2 += 1; await ticks(1)
		moved += int(p.state == Player.S.PERCH and not is_same(was, p._perch))
	check("changing target mid-zigzag", tried >= 3 and moved == tried, "%d of %d went to the new one" % [moved, tried])
'''+o)
open(R+'/chaintest.gd','wb').write(s.encode())
