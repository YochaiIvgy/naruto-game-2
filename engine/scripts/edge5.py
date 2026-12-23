import sys
f=sys.argv[1]+'/player.gd'; b=open(f,'rb').read(); a=b"- (0.45 if held else 0.0)"; assert b.count(a)==1
open(f,'wb').write(b.replace(a,b"- (0.28 if held else 0.0)"))
