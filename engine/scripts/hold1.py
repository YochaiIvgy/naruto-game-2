import sys
R=sys.argv[1]
def rd(f):
    b=open(R+'/'+f,'rb').read(); return b.decode('utf8').replace('\r\n','\n'), b'\r\n' in b
def wr(f,s,cr): open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
def ed(f,reps):
    s,cr=rd(f)
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    wr(f,s,cr)
def cut(f,a,b,new):
    s,cr=rd(f); assert s.count(a)==1,(f,a); i=s.index(a); j=s.index(b,i+1); wr(f,s[:i]+new+s[j:],cr)
# no dots, one mark
cut('hud.gd',"	for q: Array in player.others:","	if going:","")
cut('player.gd',"	if _others_t <= 0.0: # the other places","	var shut: Array[Vector3] = []","")
# whole edges
ed('edges.gd',[
("var room := 16.0 if a[3] else (4.4 if a[0] else 8.0)","var room := 4.0 if a[3] else 1.9 # close together: the mark glides from one to the next"),
("const CLIFF := 5.0 ","const CLIFF := 4.0 "),
("	for n in 12: # settle","	for n in 9: # settle"),
("p + Vector3.UP * 4.0) else 1, Vector3.ZERO])","p + Vector3.UP * 4.0) else 1, Vector3(out.x, 0, out.y) if a[0] else Vector3(-a[4].x, 0, -a[4].y), p])"),
])
ed('player.gd',[
("	if edges == null: edges = Edges.new()","	if target.size() > 5: _glide(target)\n	if edges == null: edges = Edges.new()"),
("## The raised surface or trunk right where he looks, or nothing.","""## An edge is one long place: the mark runs along it with the look.
func _glide(q: Array) -> void:
	var along: Vector3 = (q[4] as Vector3).cross(Vector3.UP)
	if along.length() < 0.5: return
	var home: Vector3 = q[5]
	var eye: Vector3 = cam.cam.global_position
	var look := _look()
	var w := home - eye
	var b := along.dot(look)
	var den := 1.0 - b * b
	if den < 0.02: return
	var s := clampf((b * look.dot(w) - along.dot(w)) / den, -1.1, 1.1)
	var at := home + along * s
	var hit := _ray(at + Vector3.UP * 0.7, at - Vector3.UP * 0.7, 1)
	if hit and hit.normal.y > 0.5: q[0] = hit.position


## The raised surface or trunk right where he looks, or nothing."""),
# aiming: up is forgiving, and it has to be on the screen
("	var ang := _look().angle_to(to_it)\n","""	var on: Vector3 = to_it * cam.cam.global_basis
	var up := atan2(on.y, Vector2(on.x, on.z).length()) - 0.10
	var ang := Vector2(atan2(on.x, -on.z), up * (0.45 if up > 0.0 else 0.6 if _leaping else 1.0)).length() # looking roughly below a thing is looking at it
"""),
("	if _leaping and _in_flow(): # above it all: anything on the screen\n		if not cam.cam.is_position_in_frustum(q[0]): return 9.0\n	elif ang > HOP_CONE","	if not held and not cam.cam.is_position_in_frustum(q[0]): return 9.0\n	if not (_leaping and _in_flow()) and ang > HOP_CONE"),
("(0.55 if _leaping else 0.62): continue","(0.45 if _leaping else 0.5): continue"),
# E: what is marked is reached
("	return not _throw(q[0], state in [S.AIR, S.HOP, S.DASH]).is_empty()\n","	return not _launch_to(q[0], state in [S.AIR, S.HOP, S.DASH]).is_empty()\n"),
("## What E can do from here:","""## How E gets him there: on with the arc he is in, or with a kick off the air into a new one. [time, speed, kicked]
func _launch_to(b: Vector3, air: bool) -> Array:
	if air:
		var on := _throw(b, true)
		if on: return on + [false]
	var fresh := _throw(b, false)
	return fresh + [air] if fresh else []


## What E can do from here:"""),
("	if through and free.is_empty(): _perch = []; return # E is one jump or nothing, the press waits a moment\n",""),
("		_arc = free[0]; _launch_buf = 0.0\n		if not air:","		_arc = free[0]; _launch_buf = 0.0\n		if not air or free[2]:"),
("	else: _fly(air)\n	var c := global_position","	else: _fly(air)\n	if free and free[2]: # a kick off the air\n		springs += 1\n		sound.play(\"flip\", 1.0, -4.0)\n		fx.ring(global_position + Vector3.UP * 0.1, 1.2, 0.30, Color(1, 0.8, 0.45, 0.8), -velocity.normalized())\n		for i in 8: fx.ember(global_position, -_hop_dir * randf_range(1, 5) + Vector3(randf_range(-2, 2), randf_range(-3, 0), randf_range(-2, 2)), 0.04, 0.45)\n	var c := global_position"),
("				if target and _throw(_pick()[0], true): _let_go(); _start_hop(true)\n				else: _launch_buf = maxf(_launch_buf, 0.05)\n","				_launch_buf = 0.0\n				if target: _let_go(); _start_hop(true)\n"),
("			elif lit: return # a spot may come into reach within this press, and there is no other way to get further\n","""			elif lit and _launch_buf > 0.20: return # a spot may come into reach within this press
			elif lit and _air_step and _leaping: _step_on_air()
			elif lit: _launch_buf = 0.0
"""),
("var others: Array = [] # further spots within reach around the look\nvar _others_t := 0.0\n","var springs := 0\nvar _air_step := true             # one push off nothing between two touches\n"),
("	_seek_t -= dt\n	_others_t -= dt\n","	_seek_t -= dt\n"),
("		target = []; others = []; return\n","		target = []; return\n"),
("	_double = true; _air_dash = true; _flip = 0.0\n","	_double = true; _air_dash = true; _flip = 0.0; _air_step = true\n"),
("## In the leaping flow: E means","""## E with nothing in sight: one more push the way he looks, so a press always does something.
func _step_on_air() -> void:
	_launch_buf = 0.0
	h = _launch_dir() * maxf(h.length(), LEAP)
	velocity = h + Vector3.UP * 17.0
	springs += 1
	_go(S.AIR); _leaping = true; _air_step = false
	rig.leap_style = 2
	sound.play("flip")
	fx.ring(global_position + Vector3.UP * 0.1, 1.2, 0.30, Color(1, 0.8, 0.45, 0.8), Vector3.UP)


## In the leaping flow: E means"""),
])
cut('player.gd',"	var free := _throw(_perch[0], air) if through else []","	target = []; _old_target = []\n	_land_at","""	var free := _launch_to(_perch[0], air) if through else []
	if through and free.is_empty(): free = _throw(_perch[0], false, global_position, 1.0, true) + [air] # it was marked, so he goes
	if through and free.size() < 3: _perch = []; return
""")
ed('player.gd',[
("a := global_position, slack := 1.0) -> Array:","a := global_position, slack := 1.0, sure := false) -> Array:"),
("else [27.0, 23.0, 30.0, 19.0]):","else [27.0, 23.0, 30.0, 19.0, 33.0, 15.0]):"),
("	if far < 4.0: return []\n	var now","	if far < (1.0 if sure else 4.0): return []\n	var now"),
("		if time > 1.9 or time < 0.25: continue\n","		if (time > 1.9 or time < 0.25) and not sure: continue\n"),
("pull.length() > STEER * slack: continue","pull.length() > STEER * slack:\n			if not sure: continue"),
("			if not _ray(was, at).is_empty(): open = false; break","			if not sure and not _ray(was, at).is_empty(): open = false; break"),
("	for i in mini(ways.size(), 2):\n		var time","	for i in mini(ways.size(), 2 if air else 4):\n		var time"),
])
ed('chaintest.gd',[
("	if p._others_t > 0.11: # just looked around\n		for q: Array in p.others + ([p.target] if p.target and p.target_t < 0.02 else []):","	if p.target and p._clear_t < 0.005: # just looked around\n		for q: Array in [p.target]:"),
("	if v.length() > 300.0: _calm = 0","	if p.springs != _springs: _springs = p.springs; _calm = 0\n	if v.length() > 300.0: _calm = 0"),
("var bumps := 0\n","var bumps := 0\nvar _springs := 0\n"),
("something in reach %d%% of the leap\" % [","something in reach %d%% of the leap, %d kicks off the air\" % ["),
("100 * air_ok / maxi(air_n, 1)])","100 * air_ok / maxi(air_n, 1), p.springs])"),
])
s,cr=rd('looktest.gd'); s=s.replace('print("others ", p.others.size(), " target ", p.target)','print("target ", p.target)'); wr('looktest.gd',s,cr)
