import sys
f=sys.argv[1]+'/hero.gd'; b=open(f,'rb').read(); a=b"RUN_PACE := 5.4 "; assert b.count(a)==1
open(f,'wb').write(b.replace(a,b"RUN_PACE := 6.05 "))
