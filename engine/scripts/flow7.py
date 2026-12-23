import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
('is_action_just_pressed("launch"): _launch_buf = 0.18','is_action_just_pressed("launch"): _launch_buf = 0.35 if lit and state == S.AIR else 0.18'),
("func _throw(b: Vector3, air: bool, a := global_position) -> Array:","func _throw(b: Vector3, air: bool, a := global_position, slack := 1.0) -> Array:"),
("if g < 15.0 or g > 50.0 or pull.length() > STEER: continue","if g < 15.0 / slack or g > 50.0 * minf(slack, 1.2) or pull.length() > STEER * slack: continue"),
("		for q: Array in others:\n			free = _throw(q[0], air)\n","		free = _throw(_perch[0], air, global_position, 1.45)\n		for q: Array in others if free.is_empty() else []:\n			free = _throw(q[0], air)\n"),
])
