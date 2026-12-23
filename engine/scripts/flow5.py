import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("		if same and _clear_t < 0.25: return # a branch","		if same and _clear_t < (0.06 if _in_flow() else 0.25): return # a branch"),
("	if target and _clear_t < 0.25: return\n","	if target and _clear_t < (0.06 if _in_flow() else 0.25): return\n"),
])
ed('chaintest.gd',[
("	if _calm > 4:\n","""	if p.state == Player.S.AIR and p._leaping and p._t > 0.3:
		air_n += 1
		if p.target: air_ok += 1
		else:
			var why := Vector4i.ZERO
			if p._others_t > 0.11:
				for q: Array in main.world.perches_near(p.global_position, 56.0) + p.edges.near(p.global_position, 56.0):
					if q[3] < 0 or (q[0] - p.global_position).normalized().dot(p.h.normalized()) < 0.3: continue
					why.x += 1
					if p._score(q) < 9.0:
						why.y += 1
						if p._seen(q):
							why.z += 1
							if p._throw(q[0], true): why.w += 1
				print("   empty t %.2f vy %.0f at %s: ahead %d, in view %d, seen %d, arc %d" % [p._t, p.velocity.y, p.global_position.snapped(Vector3.ONE), why.x, why.y, why.z, why.w])
	if _calm > 4 and p.get_slide_collision_count() and p.state == Player.S.AIR: bumps += 1; _calm = 0
	if _calm > 4:
"""),
("var _calm := 0\n","var _calm := 0\nvar air_n := 0\nvar air_ok := 0\nvar bumps := 0\n"),
("most sudden change %.1f m/s (%s)\" % [fastest, sharpest, sharp_at])","most sudden change %.1f m/s (%s), brushed something %d times, something in reach %d%% of the leap\" % [fastest, sharpest, sharp_at, bumps, 100 * air_ok / maxi(air_n, 1)])"),
])
