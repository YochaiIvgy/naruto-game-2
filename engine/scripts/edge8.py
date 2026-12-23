import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[("- (0.28 if held else 0.0)","- (0.16 if held else 0.0)"),("0.0) + 0.15 * ang if not","0.0) + 0.5 * ang if not"),("const SIZES := [1.3, 1.9, 1.6]","const SIZES := [0.9, 1.9, 1.4]")])
