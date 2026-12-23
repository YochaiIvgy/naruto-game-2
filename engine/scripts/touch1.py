import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("	if through and free.is_empty(): _perch = []; return\n","	if through and free.is_empty(): # gone by now: look again at once, the press is still there\n		_perch = []; _through = false; target = []; _old_target = []; _seek_t = 0.0; return\n"),
("		if (time > 1.9 or time < 0.25) and not sure: continue\n","		if time > (2.2 if sure else 1.9) or (time < 0.25 and not sure): continue\n"),
("	if is_on_ceiling(): velocity.y = minf(velocity.y, 0.0)\n	if _over_water(): return\n","	if _off_the_side(): return\n	if is_on_ceiling(): velocity.y = minf(velocity.y, 0.0)\n	if _over_water(): return\n"),
("func _find_wall() -> void:\n","""## E while he scrapes along a trunk or a wall: that is a touch, so he launches off it.
func _off_the_side() -> bool:
	if not lit or not _leaping or _t < 0.25 or not (_launch_buf > 0.0 or _holding) or not is_on_wall(): return false
	var n := get_wall_normal() * Vector3(1, 0, 1)
	if n.length() < 0.5: return false
	_n = n.normalized()
	_perch = [global_position, World.P.TRUNK, 0.0, -1, _n]
	_peak = global_position.y
	_leap()
	return true


func _find_wall() -> void:
"""),
])
ed('chaintest.gd',[("			for i in 720:\n","			for i in 540:\n")])
