import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("	var flat := line * Vector3(1, 0, 1)\n	flat = flat.normalized() if flat.length() > 1.0 else Vector3(-sin(facing), 0, -cos(facing))\n	var across",
 "	var flat := line * Vector3(1, 0, 1)\n	var level := flat.length()\n	flat = flat.normalized() if level > 1.0 else Vector3(-sin(facing), 0, -cos(facing))\n	var across"),
("				if b < 3.0: continue\n","				if b < 3.0: continue\n				if steep < 0.75 and level > 6.0 and (at - start).dot(flat) > level - 0.3: continue # never past it and back\n"),
])
ed('chaintest.gd',[
("		dry += 1\n","""		dry += 1
		if dry > 60 and dry % 40 == 0 and p.state == Player.S.AIR:
			var eye: Vector3 = p.global_position + Vector3.UP
			var all: Array = main.world.perches_near(eye, p._range()) + p.edges.near(eye, p._range())
			var fit: Array = all.filter(func(q: Array) -> bool: return p._score(q) < 9.0)
			print("   nothing marked: at %s going %s up %.0f look %s, range %.0f, %d spots around, %d fit, %d reachable, ahead %s" % [eye.snapped(Vector3.ONE), p.h.normalized().snapped(Vector3.ONE * 0.1), p.velocity.y, p._look().snapped(Vector3.ONE * 0.1), p._range(), all.size(), fit.size(), fit.filter(func(q: Array) -> bool: return p._can_hop(q, eye)).size(), all.filter(func(q: Array) -> bool: return (q[0] - eye).normalized().dot(p.h.normalized()) > 0.5).slice(0, 6).map(func(q: Array) -> Vector3: return q[0].snapped(Vector3.ONE))])
"""),
])
