import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[("(to * Vector3(1, 0, 1)).length() * 0.55","(to * Vector3(1, 0, 1)).length()")])
ed('chaintest.gd',[("(to * Vector3(1, 0, 1)).length() * 0.5:","(to * Vector3(1, 0, 1)).length() * 0.95:"),
("	var done_n := 0;","	var k0 := p.kicks; var done_n := 0;"),
('ignored %d, %.0f m" % [done_n, unseen, ignored,','ignored %d, kicked off things %d times, %.0f m" % [done_n, unseen, ignored, p.kicks - k0,')])
