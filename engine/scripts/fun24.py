import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for r in reps:
        if callable(r): s=r(s); continue
        o,n=r
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
AHEAD='''## The surface his own momentum brings him to: down along the way he is flying, never back.
func _ahead_down(goal: Vector3, way: Vector3) -> Array:
	var from := global_position + Vector3.UP * 0.8
	var spare := []
	for slope: float in [0.75, 0.60, 0.95, 0.45, 1.10, 0.30, 1.25, 1.40]:
		for turn: float in [0.0, 0.25, -0.25]:
			var d := way.rotated(Vector3.UP, turn) * cos(slope) - Vector3.UP * sin(slope)
			var got: Array = []
			_feel(got, from, d * 110.0)
			if got.is_empty(): continue
			var n: Vector3 = got[0][1]
			if n.y < 0.5: continue
			if _open(got[0][0] + n * 0.2, goal): return got[0]
			if spare.is_empty(): spare = got[0]
	return spare


## Can the leap he is already in carry him there by itself? Gives the flight time, 0 if it cannot.
func _carry(b: Vector3) -> float:
	var to := b - global_position
	var flat := to * Vector3(1, 0, 1)
	if h.length() < 12.0 or flat.length() < 4.0 or h.angle_to(flat) > 0.45: return 0.0
	var time := flat.length() / clampf(h.length() * 1.3, 24.0, 46.0)
	var g := 2.0 * (velocity.y * time - to.y) / (time * time)
	if g < 6.0 or g > 75.0: return 0.0
	var was := global_position + Vector3.UP * 0.9
	for i in 3:
		var t := time * (i + 1.0) / 4.0
		var at := global_position + Vector3.UP * (0.9 + velocity.y * t - 0.5 * g * t * t) + flat * (t / time)
		if not _ray(was, at).is_empty(): return 0.0
		was = at
	return time


'''
def touch(s):
    i=s.index("## The closest thing he can shoot down to that has a free way on to the goal."); j=s.index("## One leg of a zigzag: head first to the next surface.")
    return s[:i]+AHEAD+s[j:]
ed('player.gd',[touch,
# steps only go forward
("	var falls := air and _just_below(goal) # he can come down on it by himself, touches only make it better\n",
"""	var falls := air and (_arc > 0.0 or _just_below(goal)) # he can come down on it by himself, touches only make it better
	var run := vel * Vector3(1, 0, 1)
	var quick := run.length() if air else 0.0
	var way := run.normalized() if quick > 5.0 else flat
	var turning := way.dot(flat) < 0.2 # the goal is behind him: first down along his way, then back from there
"""),
("on_ground, 0.0, heading, false]]","on_ground, 0.0, heading, false]]".replace("heading","heading")),
("[0.0, [], start, -1.0, 0.0,","[0.0, [], start, 0.0, 0.0,"),
("				if l > (30.0 if depth == 0 and air else 17.0) or","				if l > (45.0 if depth == 0 and air else 17.0) or"),
("				if on > 0.96 or on < (-0.25 if depth == 0 and air else w[3] + 3.0 / whole): continue\n",
"""				var reach := d * Vector3(1, 0, 1)
				var gone := reach.length()
				if on > 0.96: continue
				if depth == 0 and air:
					if not turning and on * whole < -0.3: continue
					var f := reach.dot(way)
					if quick > 5.0 and (f < gone * 0.5 or f < maxf(-d.y, 0.0) * 0.45 * minf(quick / 24.0, 1.0)): continue # momentum does not stop or turn round in the air
				elif on < w[3] + 3.0 / whole or reach.dot(flat) < (gone * 0.3 if steep < 0.75 else -0.4): continue
"""),
("		var last := _find_touch(goal)\n","		var last := _ahead_down(goal, way)\n"),
# the parabola
("	_land_at = _perch[0]\n	_route = _weave(global_position","	_land_at = _perch[0]\n	_arc = _carry(_perch[0]) if air else 0.0\n	_route = _weave(global_position"),
("	if _route: _via = _route.pop_front()\n	sound","	if _route: _via = _route.pop_front(); _arc = 0.0\n	sound"),
("	_measure()\n	_via = []\n","""	if _arc > 0.0: # the leap goes on: his own speed, a real falling curve
		_path_len = _arc
		var g := 2.0 * (velocity.y * _arc - (b.y - a.y)) / (_arc * _arc)
		var over := (b - a) * Vector3(1, 0, 1) / _arc
		_path = [a, a + (over + Vector3.UP * velocity.y) * _arc / 3.0, b - (over + Vector3.UP * (velocity.y - g * _arc)) * _arc / 3.0, b]
	_measure()
	_via = []
"""),
("	global_position = _along(lerpf(u, u * u, 0.4 if _via.is_empty() else 0.15))\n","	global_position = _path[0].bezier_interpolate(_path[1], _path[2], _path[3], u) if _arc > 0.0 else _along(lerpf(u, u * u, 0.4 if _via.is_empty() else 0.15))\n"),
("var _leaps := 0\n","var _leaps := 0\nvar _arc := 0.0 # seconds left of a leap that reaches the spot by itself\nvar others: Array = [] # further spots within reach during a leap\n"),
# E is a leap: up, a hang at the top, down
("const LEAP := 36.0               # E throws him forward, low and hard\nconst LEAP_UP := 5.5\n","const LEAP := 29.0               # E is a leap: forward and up, a hang at the top, then down\nconst LEAP_UP := 12.0\n"),
("	if _leaping: g = 19.0 if _t < 0.45 else 36.0 # flat while the push lasts, then he really drops\n","	if _leaping: g = 22.0 if velocity.y > 4.0 else 10.5 if velocity.y > -4.0 else 27.0 # the hang at the top is where he picks the next spot\n"),
("	if _leaping and h.length() > 24.0: h = h.move_toward(h.normalized() * 24.0, 14.0 * dt)\n","	if _leaping and h.length() > 23.0: h = h.move_toward(h.normalized() * 23.0, 6.0 * dt)\n"),
("clampf(LEAP_UP + (cam.pitch + 0.16) * 20.0, 3.5, 19.0)","clampf(LEAP_UP + (cam.pitch + 0.16) * 14.0, 9.0, 19.0)"),
("	h = d * (LEAP + 1.3 * k)\n","	h = d * (LEAP + 0.8 * k)\n"),
("elif _leaping and velocity.y > -9.0:","elif _leaping and velocity.y > -14.0:"),
# other spots to pick from
("		target = []; return\n	if state in","		target = []; others = []; return\n	if state in"),
("	for i in mini(best.size(), 7):\n","	others = []\n	if leaping_mode() and state == S.AIR: # a few more he could choose, well apart from each other\n		for i in range(1, mini(best.size(), 14)):\n			var o: Array = best[i][1]\n			if others.size() >= 3: break\n			if others.any(func(z: Array) -> bool: return z[0].distance_to(o[0]) < 8.0) or best[0][1][0].distance_to(o[0]) < 8.0: continue\n			if _can_hop(o, eye): others.append(o)\n	for i in mini(best.size(), 7):\n"),
("func _go_on() -> void:\n","""## In the leaping flow: E means "on to the next one".
func leaping_mode() -> bool:
	return lit and (_through or state not in [S.HOP, S.KICK, S.PERCH])


func _go_on() -> void:
"""),
])
ed('rig.gd',[
('			p["_pitch"] = lerpf(-64, -58, a) if leap_style == 0 else lerpf(-50.0, -34.0, a)\n','			p["_pitch"] = lerpf(-30.0, clampf(-48.0 + vy * 1.6, -72.0, -28.0), a) # follows the curve: up, over, down\n'),
])
ed('hud.gd',[
("	if going: _mark(c, cam, player._next[0] if player._next else player._land_at, true)\n	if player.target and not (going and player._next): _mark(c, cam, player.target[0], false)\n",
"""	var leaping := player.leaping_mode()
	if leaping:
		for q: Array in player.others:
			if player.target and not is_same(q, player.target): _dot(c, cam, q[0])
	if going: _mark(c, cam, player._next[0] if player._next else player._land_at, true, leaping)
	if player.target and not (going and player._next): _mark(c, cam, player.target[0], false, leaping)
"""),
("func _mark(c: Control, cam: Camera3D, spot: Vector3, locked: bool) -> void:\n","func _mark(c: Control, cam: Camera3D, spot: Vector3, locked: bool, leaping: bool) -> void:\n"),
("		var fat := 5.0 * k if pass_i == 0 else 0.0\n","""		var fat := 5.0 * k if pass_i == 0 else 0.0
		if leaping: # E: three wedges closing in on the spot, filled in once he is on his way
			ink = Color(0.04, 0.02, 0.07, 0.92) if pass_i == 0 else VIOLET
			var snap := 1.0 if locked else 1.0 + 0.7 * maxf(1.0 - player.target_t / 0.12, 0.0) # closes on a new spot
			for i in 3:
				var out := Vector2.from_angle(-PI * 0.5 + TAU * i / 3.0)
				var tip := s + out * (6.0 if locked else 13.0) * k * snap - out * fat * 0.9
				var back := out * (25.0 * k + fat * 1.6)
				var wide := out.orthogonal() * (13.0 * k + fat * 0.9)
				if locked: c.draw_colored_polygon(PackedVector2Array([tip, tip + back + wide, tip + back - wide]), ink)
				else: c.draw_polyline(PackedVector2Array([tip + back + wide, tip + out * fat * 0.9, tip + back - wide]), ink, 5.0 * k + fat, true)
			if not locked: c.draw_circle(s, 4.0 * k + fat * 0.5, ink)
			continue
"""),
("## Bright with a thick dark edge:","""const VIOLET := Color("ff5cf4") # nothing in the world has this colour


## Another spot he could pick during a leap.
func _dot(c: Control, cam: Camera3D, spot: Vector3) -> void:
	if cam.is_position_behind(spot + Vector3.UP * 0.7): return
	var s := cam.unproject_position(spot + Vector3.UP * 0.7)
	var k := maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6)
	c.draw_circle(s, 7.0 * k, Color(0.04, 0.02, 0.07, 0.8))
	c.draw_circle(s, 4.0 * k, VIOLET)


## Bright with a thick dark edge:"""),
])
ed('chaintest.gd',[
("p.h.length() > 32.0 and p.velocity.y < 9.0,","p.h.length() > 24.0 and p.h.length() < 34.0 and p.velocity.y > 7.0,"),
("					if -to.y < 1.4 or -to.y < (to * Vector3(1, 0, 1)).length() * 0.95: pulled","					if p._arc <= 0.0 and (-to.y < 1.4 or -to.y < (to * Vector3(1, 0, 1)).length() * 0.95): pulled"),
("					var on := -9.0\n","					var on := -0.5 if to9.dot(Vector3(0, 0, -1)) > 0.2 * to9.length() or speed == 0.0 else -99.0\n"),
])
