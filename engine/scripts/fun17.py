import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("	if _since_land > 0.8 and state in [S.GROUND, S.WATER, S.SWIM]: chain = 0\n",""),
("	if _touch_t > GRACE: lit = false\n","	if _touch_t > GRACE: lit = false; chain = 0\n"),
])
