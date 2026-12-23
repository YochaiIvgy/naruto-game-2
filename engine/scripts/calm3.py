import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
('	velocity = Vector3(h.x, 0, h.z)\n	if _buffer > 0.0:\n		_water_cd','	velocity = Vector3(h.x, clampf(-global_position.y * 20.0, 0.0, 2.5), h.z) # comes up out of the shallows instead of sticking to the bottom\n	if _buffer > 0.0:\n		_water_cd'),
('	if is_on_floor() and deep < -0.25: _peak','	if is_on_floor() and deep < -0.25 and global_position.y > -0.02: _peak'),
])
ed('poses.gd',[('w = smoothstep(0.14, 0.88, go)','w = smoothstep(0.20, 0.86, go)'),('pow(sin(PI * go), 0.8) * 0.075','pow(sin(PI * go), 0.6) * 0.075')])
