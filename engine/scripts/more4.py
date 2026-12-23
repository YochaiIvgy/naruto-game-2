import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("			q[0] = hit.position\n","			q[0] = hit.position\n			if _tucked(q[0]): q[3] = 2\n"),
(" + (1.0 if d < 9.0 and state != S.AIR else 0.0) # where"," + (1.0 if d < 9.0 and state != S.AIR else 0.0) + (1.2 if q[3] == 2 else 0.0) # where"),
("		_aim_cost = 0.2\n		return [top.position, World.P.TOP, 0.0, 1, Vector3.ZERO]\n","		_aim_cost = 0.2\n		return [top.position, World.P.TOP, 0.0, 2 if _tucked(top.position) else 1, Vector3.ZERO]\n"),
("		return [at, World.P.TOP, 0.0, 1, Vector3.ZERO]\n	if n.y < -0.5","		return [at, World.P.TOP, 0.0, 2 if _tucked(at) else 1, Vector3.ZERO]\n	if n.y < -0.5"),
("_aimed[0] = now[0]; _aimed[4] = now[4]","_aimed[0] = now[0]; _aimed[3] = now[3]; _aimed[4] = now[4]"),
("_aimed[0] = here[0]; _aimed[4] = here[4]","_aimed[0] = here[0]; _aimed[3] = here[3]; _aimed[4] = here[4]"),
("## From under a roof he first swings out, then goes over.\n","""## Right under a roof or a branch: a bad place to go on from.
func _tucked(at: Vector3) -> bool:
	return not _ray(at + Vector3.UP * 0.3, at + Vector3.UP * 4.0).is_empty()


## From under a roof he first swings out, then goes over.
"""),
("		if _ray(eye, high).is_empty(): _highs.append(high)\n","""		if _ray(eye, high).is_empty(): _highs.append(high)
		else:
			for a in 6:
				var side := eye + Vector3(3.6, 0.3, 0).rotated(Vector3.UP, a * 1.047)
				if _ray(eye, side).is_empty() and _ray(side, side + Vector3.UP * 5.5).is_empty(): _highs.append(side + Vector3.UP * 5.5)
"""),
])
