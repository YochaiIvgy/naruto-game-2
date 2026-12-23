import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("- (0.16 if held else 0.0) # where","- (0.16 if held else 0.0) + (1.0 if d < 9.0 and state != S.AIR else 0.0) # where"),
("	return _over_it(eye, goal) # something to push off: up and over whatever is in the way\n\n\nfunc _over_it(eye: Vector3, goal: Vector3) -> bool:\n	var high := eye + Vector3.UP * 4.5\n	return _ray(eye, high).is_empty() and _ray(high, goal).is_empty()\n",
"""	return _over_it(eye, goal) # something to push off: up and over whatever is in the way


## From under a roof he first swings out, then goes over.
func _over_it(eye: Vector3, goal: Vector3) -> bool:
	if _over_t != Engine.get_physics_frames() or _over_eye != eye:
		_over_t = Engine.get_physics_frames(); _over_eye = eye; _highs = []
		var high := eye + Vector3.UP * 4.5
		if _ray(eye, high).is_empty(): _highs.append(high)
	for high in _highs:
		if _ray(high, goal).is_empty(): return true
	return false
"""),
("var _others_t := 0.0\n","var _others_t := 0.0\nvar _over_t := -1\nvar _over_eye := Vector3.ZERO\nvar _highs: Array[Vector3] = []\n"),
])
ed('chaintest.gd',[
("		if is_same(p._perch, here): ignored += 1;","""		if not is_same(p._perch, here): hops.append("%s kind %d %.0f m" % [p._perch[0].snapped(Vector3.ONE), p._perch[1], here[0].distance_to(p._perch[0]) if here else 0.0])
		if is_same(p._perch, here): print("   hops ", hops, " roof over him ", p._ray(p.global_position + Vector3.UP, p.global_position + Vector3.UP * 6.0).get("position")); ignored += 1;"""),
("	var k0 := p.kicks; var done_n := 0;","	var hops := []; var k0 := p.kicks; var done_n := 0;"),
])
