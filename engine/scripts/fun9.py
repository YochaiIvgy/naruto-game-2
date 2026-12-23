import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("c += fast * bend * bend * 0.60","c += fast * bend * bend * 1.30"),
("c += absf(aside) * 0.02 * fast","c += absf(aside) * 0.035 * fast"),
("					c -= 0.25 + (0.06","					c -= 0.33 + (0.06"),
])
ed('chaintest.gd',[
("					var eye: Vector3 = via[0] + Vector3.UP * 0.9 + via[1] * 0.2\n","					var end9: Array = p._route[-1] if p._route else via\n					var eye: Vector3 = end9[0] + Vector3.UP * 0.9 + end9[1] * 0.2\n"),
])
