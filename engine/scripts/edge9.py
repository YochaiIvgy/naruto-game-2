import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("	return block.is_empty() or goal.distance_to(block.position) < [1.5, 5.0, 2.5][q[1]] # a tree's own branches do not hide its top\n",
"""	if block.is_empty() or goal.distance_to(block.position) < [1.5, 5.0, 2.5][q[1]]: return true # a tree's own branches do not hide its top
	if state == S.AIR: return false
	return _over_it(eye, goal) # something to push off: up and over whatever is in the way


func _over_it(eye: Vector3, goal: Vector3) -> bool:
	var high := eye + Vector3.UP * 4.5
	return _ray(eye, high).is_empty() and _ray(high, goal).is_empty()
"""),
("	var lift := 0.0 if air else (1.6 + d * 0.14 if _through else 0.8 + d * 0.07) # with nothing to push off, he can only go down\n",
"""	var lift := 0.0 if air else (1.6 + d * 0.14 if _through else 0.8 + d * 0.07) # with nothing to push off, he can only go down
	if not air and _arc <= 0.0 and not _open(a, b): lift += 7.0 # over the ridge in front of him
"""),
("	_path_len = clampf(d / (DIVE + 3.0 * mini(_route.size(), 5)), 0.06, 0.70)","	_path_len = clampf(d / (DIVE + 3.0 * mini(_route.size(), 5)), 0.06, 0.85)"),
])
