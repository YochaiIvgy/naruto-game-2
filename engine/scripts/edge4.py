import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("want * (0.55 if _leaping else 0.80)","want * (0.55 if _leaping else 0.50)"),
("	for i in mini(best.size(), 40):\n		var q: Array = best[i][1]\n		var same := is_same(q, target)\n		if _can_hop(q, eye):\n",
"""	var shut: Array[Vector3] = [] # directions something stands in: whatever else lies there is hidden too
	for i in mini(best.size(), 160):
		var q: Array = best[i][1]
		var same := is_same(q, target)
		var line: Vector3 = (q[0] + Vector3.UP * 0.8 - eye).normalized()
		if not same and shut.any(func(s: Vector3) -> bool: return s.dot(line) > 0.9978): continue
		if shut.size() > 30: break
		if _can_hop(q, eye):
"""),
("		if same and _clear_t < 0.25: return # a branch","		shut.append(line)\n		if same and _clear_t < 0.25: return # a branch"),
("		if fast > 8.0 and reach.dot(h) < gone * fast * 0.5: continue\n","		if fast > 8.0 and (reach.dot(h) < gone * fast * 0.5 or reach.dot(h) / fast < minf(maxf(-d.y, 0.0) * 0.45 * minf(fast / 24.0, 1.0), whole * 0.4)): continue # momentum does not stop in the air\n"),
])
ed('chaintest.gd',[
("		if is_same(p._perch, here): ignored += 1; break\n","		if is_same(p._perch, here): ignored += 1; print(\"   ignored in \", Player.S.keys()[p.state], \" at \", p.global_position, \" via \", p._via, \" target \", p.target, \" from \", p._seek_from()); break\n"),
("		if not first and most < 1.0: stalls += 1\n","		if not first and most < 1.0: stalls += 1; print(\"   stopped dead %.1f m (%s): from %s going %s to %s by way of %s\" % [most, \"E\" if p.lit else \"Q\", a, h0, p._perch[0], plan.map(func(z: Array) -> Vector3: return z[0])])\n"),
])
