import sys
f=sys.argv[1]+'/chaintest.gd'; s=open(f,'rb').read().decode()
o="while p.target.is_empty() and p.state == Player.S.AIR and n < 20:"; assert s.count(o)==1
s=s.replace(o,"while (p.target.is_empty() or n < 14) and p.state == Player.S.AIR and n < 30:")
open(f,'wb').write(s.encode())
