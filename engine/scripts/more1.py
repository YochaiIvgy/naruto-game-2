import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('edges.gd',[
("const GRID := 2.0\nconst SIDE := 17                 # 13 samples across a patch and two more on every side",
 "const GRID := 1.5\nconst SIDE := 21                 # 16 samples across a patch and a few more on every side"),
("(3.4 if ground else 1.8)","(2.6 if ground else 1.5)"),
("			if drops: able.append([drops, x, z, y, out, ground])\n",
"""			if drops: able.append([drops, x, z, y, out, ground, Vector2.ZERO]); continue
			for d: Vector2i in LINES: # the ridge of a roof, the crest of a hill: lower on both sides
				var at := j * SIDE + i; var by := (d.y * SIDE + d.x) * 2
				if y - _y[at + by] > 0.6 and y - _y[at - by] > 0.6 and y - _y[at + by] < 9.0 and y - _y[at - by] < 9.0:
					able.append([0, x, z, y, out, ground, Vector2(d).normalized()]); break
"""),
("		var room := 25.0 if a[5] else 11.5\n",
"""		elif a[6] != Vector2.ZERO: # feel for the very top of the ridge
			var top := -99.0; var mid := at
			for k in 5:
				var c: Vector2 = mid + a[6] * (k - 2) * 0.4
				var t := _top(c.x, c.y)
				if t and t.position.y > top: top = t.position.y; at = c
		var room := (11.0 if a[0] else 30.0) if a[5] else (4.6 if a[0] else 8.0)
"""),
("const DIRS :=","const LINES := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]\nconst DIRS :="),
])
ed('world.gd',[
("func _extra(p: Vector3, kind := P.TOP, r := 0.0) -> void:","func _extra(p: Vector3, kind := P.TOP, r := 0.0, out := Vector3.ZERO) -> void:"),
("	extras[k].append([p, kind, r, 0, Vector3.ZERO])","	extras[k].append([p, kind, r, 0, out])"),
("for a in 4: _extra(t * Vector3(cos(a * 1.571 + 0.5) * 2.5, 5.3, sin(a * 1.571 + 0.5) * 2.5), P.CROWN, 1.2)",
 "for a in 6: _extra(t * Vector3(cos(a * 1.047 + 0.5) * 2.5, 5.3, sin(a * 1.047 + 0.5) * 2.5), P.CROWN, 0.9)"),
("				_extra(t * Vector3(0, 4.4, 0), P.TRUNK, 0.24 * s)\n","				_extra(t * Vector3(0, 4.4, 0), P.TRUNK, 0.24 * s)\n				_extra(t * Vector3(0, 5.9, 0), P.TRUNK, 0.19 * s)\n"),
("				_perch(t * (o * 1.75 + Vector3(0, 7.0, 0)), P.TRUNK, 0.08 * s, (t.basis * o).normalized())\n",
 "				_perch(t * (o * 1.75 + Vector3(0, 7.0, 0)), P.TRUNK, 0.08 * s, (t.basis * o).normalized())\n				for up: float in [4.6, 9.0]: _extra(t * (o * 1.75 + Vector3(0, up, 0)), P.TRUNK, 0.08 * s, (t.basis * o).normalized())\n"),
("for a in 4: _extra(t * (q + Vector3(cos(a * 1.571 + q.y) * 2.5, -0.25, sin(a * 1.571 + q.y) * 2.5)))",
 "for a in 6: _extra(t * (q + Vector3(cos(a * 1.047 + q.y) * 2.5, -0.25, sin(a * 1.047 + q.y) * 2.5)))"),
])
p=open(R+'/player.gd','rb').read().decode('utf8').replace('\r\n','\n')
i=p.index("	others = []\n	if leaping_mode() and state == S.AIR:"); j=p.index("	var shut: Array[Vector3] = []")
old=p[i:j]
ed('player.gd',[(old,"""	if _others_t <= 0.0: # the other places around the look, a little apart from each other
		_others_t = 0.12
		others = []
		var tries := 0
		for b: Array in best:
			var o: Array = b[1]
			if others.size() >= 8 or tries >= 20: break
			if is_same(o, target) or is_same(o, _aimed) or o[0].distance_squared_to(eye) < 36.0: continue
			if target and target[0].distance_squared_to(o[0]) < 9.0: continue
			if others.any(func(z: Array) -> bool: return z[0].distance_squared_to(o[0]) < 14.0): continue
			tries += 1
			if _can_hop(o, eye): others.append(o)
"""),
("	_seek_t -= dt\n","	_seek_t -= dt\n	_others_t -= dt\n"),
("var others: Array = [] # further spots within reach during a leap\n","var others: Array = [] # further spots within reach around the look\nvar _others_t := 0.0\n")])
ed('hud.gd',[
("	if leaping:\n		for q: Array in player.others:\n			if player.target and not is_same(q, player.target): _dot(c, cam, q[0])\n",
"""	for q: Array in player.others: # they come and go softly
		if not is_same(q, player.target): _dots[q[0]] = minf(_dots.get(q[0], 0.0) + 0.16, 1.16)
	for at: Vector3 in _dots.keys():
		_dots[at] -= 0.08
		if _dots[at] <= 0.0: _dots.erase(at)
		elif player.target.is_empty() or player.target[0].distance_squared_to(at) > 1.0: _dot(c, cam, at, minf(_dots[at], 1.0))
"""),
("func _dot(c: Control, cam: Camera3D, spot: Vector3) -> void:","func _dot(c: Control, cam: Camera3D, spot: Vector3, seen := 1.0) -> void:"),
("Color(0.04, 0.02, 0.07, 0.45))\n	c.draw_circle(s, 3.0 * k, Color(VIOLET, 0.65))","Color(0.04, 0.02, 0.07, 0.42 * seen))\n	c.draw_circle(s, 3.0 * k, Color(VIOLET, 0.62 * seen))"),
('const VIOLET := Color("ff86ff")','var _dots := {} # place -> how visible\nconst VIOLET := Color("ff86ff")'),
("## Another spot he could pick during a leap.","## Another spot he could pick."),
])
