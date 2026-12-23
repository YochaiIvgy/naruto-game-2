import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
('	if _slide.length() < 0.25: _slide = Vector3.ZERO\n','	if _slide.length() < 0.25: _slide = Vector3.ZERO\n	if _slide.y < 1.0 and not _ray(global_position + Vector3.UP * 0.2, global_position - Vector3.UP * 0.45).is_empty(): # the street is right under him: he steps down\n		velocity = _n * 1.5; h = velocity; _wall_cd = 0.25; _peak = global_position.y; _go(S.AIR); return\n'),
])
ed('hero.gd',[('out = clampf((HIP_Y * 0.848 - hit_gap) / 0.848, -0.1, 0.55)','out = clampf((HIP_Y * 0.848 - hit_gap + 0.10) / 0.848, -0.1, 0.65) # one foot is in front of the other, so it would go into the wall')])
