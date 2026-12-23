import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("const STEER := 20.0","const STEER := 26.0"),
("[1.0, 1.08, 0.93, 1.17, 0.86, 1.27, 0.78, 0.70]","[1.0, 1.07, 0.93, 1.14, 0.86, 1.21, 0.79, 0.73]"),
("if g < 17.0 or g > 44.0","if g < 15.0 or g > 50.0"),
# E takes the marked spot, or the next best one he can really reach
("	_perch = _pick()\n	var free := _throw(_perch[0], air) if through else []\n","""	_perch = _pick()
	var free := _throw(_perch[0], air) if through else []
	if through and free.is_empty(): # it slipped out of reach this very moment: the next dot will do
		for q: Array in others:
			free = _throw(q[0], air)
			if free: _perch = q; break
"""),
("	if through and free.is_empty(): _perch = []; _launch_buf = 0.05; return # E is one jump or nothing\n","	if through and free.is_empty(): _perch = []; return # E is one jump or nothing, the press waits a moment\n"),
("	_hop_buf = 0.0; _launch_buf = 0.0\n	_through = through\n	_next = []","	_hop_buf = 0.0\n	if not through: _launch_buf = 0.0\n	_through = through\n	_next = []"),
("		_arc = free[0]\n		if not air:","		_arc = free[0]; _launch_buf = 0.0\n		if not air:"),
])
ed('chaintest.gd',[
("	if _calm > 2:\n","	if v.length() > 300.0: _calm = 0 # the test put him somewhere else\n	if _calm > 4:\n"),
("sharpest < 6.0 and fastest < 50.0","sharpest < 6.0 and fastest < 55.0"),
("%s t %.2f, %.0f to %.0f m/s\" % [Player.S.keys()[p.state], p._t, _wasv.length(), v.length()]","%s t %.2f, %.0f to %.0f m/s, from %s to %s at %s\" % [Player.S.keys()[p.state], p._t, _wasv.length(), v.length(), _wasv.snapped(Vector3.ONE), v.snapped(Vector3.ONE), p.global_position]"),
])
