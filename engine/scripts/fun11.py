import sys
f=sys.argv[1]+'/player.gd'; b=open(f,'rb').read()
o=b"const GRACE := 0.35 "; assert b.count(o)==1
open(f,'wb').write(b.replace(o,b"const GRACE := 0.80 "))
