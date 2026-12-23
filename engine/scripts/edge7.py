import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[("s.dot(line) > 0.9996)","s.dot(line) > 0.9978)"),("if shut.size() > 45: break","if shut.size() > 30: break")])
ed('chaintest.gd',[
('Vector3(14, 3.4, 84), Vector3(40, 3, -125), 5)','Vector3(14, 3.4, 84), Vector3(40, 3, -125), 4) # longer leaps, fewer of them'),
("p.target[0].snapped(Vector3.ONE * 0.1) if p.target else null])","p.target[0].snapped(Vector3.ONE * 0.1) if p.target else null, \"score %.2f against %.2f, look off by %.3f and %.3f, pitch %.2f\" % [p._score(q), p._score(p.target), p._look().angle_to(q[0] + Vector3.UP * 0.6 - main.cam.cam.global_position), p._look().angle_to(p.target[0] + Vector3.UP * 0.6 - main.cam.cam.global_position), main.cam.pitch] if p.target else \"\"])"),
])
