import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("	var want := absf(d - 21.0) / 45.0\n","	var want := absf(d - 21.0) / 45.0 + maxf(13.0 - d, 0.0) * 0.10 # a tiny hop only when he looks straight at it\n"),
("want * (0.55 if _leaping else 0.35)","want * (0.55 if _leaping else 0.80)"),
("	for i in mini(best.size(), 14):\n","	for i in mini(best.size(), 40):\n"),
("	var flat := (goal - start) * Vector3(1, 0, 1)\n	if flat.length() < 4.0: return []\n	flat = flat.normalized()\n	var fast","	var flat := (goal - start) * Vector3(1, 0, 1)\n	var whole := flat.length()\n	if whole < 4.0: return []\n	flat = flat.normalized()\n	var fast"),
("		if air and d.y > 0.5: continue\n","		if air and d.y > 0.5: continue\n		if reach.dot(flat) > whole * 0.8: continue # never past it and back\n"),
])
ed('chaintest.gd',[("Player.S.PERCH] and n < 100: n += 1; await ticks(1)\n		check(q[0]","Player.S.PERCH] and n < 240: n += 1; await ticks(1)\n		check(q[0]")])
