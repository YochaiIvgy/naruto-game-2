import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("		if line.dot(ray) < line.length() * 0.62: continue","		if line.dot(ray) < line.length() * (0.55 if _leaping else 0.62): continue"),
("	if ang > HOP_CONE + (0.80 if was_marked else 0.25 if held else 0.0): return 9.0\n","""	if _leaping and _in_flow(): # above it all: anything on the screen
		if not cam.cam.is_position_in_frustum(q[0]): return 9.0
	elif ang > HOP_CONE + (0.80 if was_marked else 0.25 if held else 0.0): return 9.0
"""),
])
b=open(R+'/chaintest.gd','rb').read().decode('utf8').replace('\r\n','\n')
i=b.index("		else:\n			var why := Vector4i.ZERO"); j=b.index("	if _calm > 4 and p.get_slide")
ed('chaintest.gd',[(b[i:j],"")])
