import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('chaintest.gd',[
("		if was_lit and not p.lit: lost += 1\n","""		if was_lit and not p.lit:
			lost += 1
			var near9 := []
			for q: Array in main.world.perches_near(p.global_position, 44.0): near9.append([snappedf(p._score(q), 0.01), snappedf(p.global_position.distance_to(q[0]), 0.1), q[1], q[3]])
			near9.sort(); print("   chain lost at %s going %.0f m/s, last landed %.2f s ago, marked %s, spots [score, metres, kind]: %s" % [p.global_position, p.h.length(), p._since_land, not p.target.is_empty(), near9.slice(0, 8)])
"""),
])
s=open(R+'/autotest.gd','rb').read()
import re
i=s.index(b"	await start(Vector3(14, 3.3, 80), 0)"); s=s[:i]+b'	p.choose_character("original")'+(b"\r\n" if b"\r\n" in s else b"\n")+s[i:]
open(R+'/autotest.gd','wb').write(s)
