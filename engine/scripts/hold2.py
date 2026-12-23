import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("	for q: Array in world.perches_near(eye, _range() + 6.0) + edges.near(eye, _range()):\n		var line: Vector3 = q[0] - lens\n",
 "	var far := _range() + 6.0; far *= far\n	var frame := lens + ray * 3.0\n	for q: Array in world.perches_near(eye, _range() + 6.0) + edges.near(eye, _range()):\n		var line: Vector3 = q[0] - lens\n		if line.dot(ray) < 0.0 or line.length_squared() > far * 1.4: continue\n"),
("0.9978 if shut.size() < 10 else 0.992 if shut.size() < 20 else 0.975","0.9978 if shut.size() < 6 else 0.992 if shut.size() < 12 else 0.975"),
("		if shut.size() > 34: break\n","		if shut.size() > 22: break\n"),
])
s=open(R+'/player.gd','rb').read(); s=s.replace(b"	var frame := lens + ray * 3.0\r\n",b"").replace(b"	var frame := lens + ray * 3.0\n",b""); open(R+'/player.gd','wb').write(s)
ed('chaintest.gd',[
("		if p.state != Player.S.HOP: continue\n		tried += 1\n		var plan","		if p.state != Player.S.HOP:\n			if p.lit: dead += 1; print(\"   marked, but E did nothing: \", Player.S.keys()[p.state], \" at \", p.global_position, \" mark \", p.target)\n			continue\n		tried += 1\n		var plan"),
("		if not ahead: continue\n","		if p.lit and p.global_position.distance_to(p._land_at) > 2.0: missed += 1\n		if not ahead: continue\n"),
('	check("only ever forward",','	check("what is marked is reached", dead == 0 and missed == 0, "E did nothing %d times, missed the mark %d times, %d kicks off the air" % [dead, missed, p.springs])\n	check("only ever forward",'),
])
s=open(R+'/chaintest.gd','rb').read().decode('utf8'); k=s.index("	while tried < 60 and Time"); s=s[:k]+"	var dead := 0; var missed := 0\n"+s[k:]; open(R+'/chaintest.gd','wb').write(s.encode('utf8'))
