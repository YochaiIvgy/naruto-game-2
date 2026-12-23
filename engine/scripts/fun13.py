import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("	if d < (3.0 if held else 5.0) or","	var near := 5.0 + maxf(h.length() - 12.0, 0.0) * 0.32 if state == S.AIR else 5.0 # flying fast, a close one would be gone before he can press\n	if d < (3.0 if held else near) or"),
])
ed('chaintest.gd',[
("	p.place(start, 0.0)\n	p.chain = 0\n","	p.place(start, 0.0)\n	p.chain = 0; p.lit = false; p.target = []; p._perch = []\n"),
("		var here := p._perch\n		await press()\n","		var here := p._perch\n		await press()\n		if film: await ticks(9); await snap()\n"),
])
