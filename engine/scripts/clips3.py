import sys
R=sys.argv[1]
p=R+'/hero.gd'; b=open(p,'rb').read(); cr=b'\r\n' in b; s=b.decode().replace('\r\n','\n')
o='		"jump", "leap", "flip": return 0.08\n'; assert s.count(o)==1
s=s.replace(o,'		"jump", "leap", "flip": return 0.12\n')
open(p,'wb').write((s.replace('\n','\r\n') if cr else s).encode())
