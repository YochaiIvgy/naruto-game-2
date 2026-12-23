import sys
R=sys.argv[1]; f=R+'/hero.gd'
b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
o='		pair = smoothstep(59.5, 61.0, steep) if pair <= 0.0 else 0.0 # nearly straight up, and never twice in a row\n'
assert s.count(o)==1
s=s.replace(o,'		pair = maxf(smoothstep(61.0, 63.0, steep), smoothstep(52.5, 55.0, vy)) if pair <= 0.0 else 0.0 # nearly straight up or as high as he can, and never twice in a row\n')
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
