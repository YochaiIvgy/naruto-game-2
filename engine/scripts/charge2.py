import sys
f=sys.argv[1]+'/player.gd'; b=open(f,'rb').read(); nl=b'\r\n' if b'\r\n' in b else b'\n'
o=b"0, -1, Vector3.ZERO]"+nl+b"\t\t_leap()"+nl; assert b.count(o)==1
open(f,'wb').write(b.replace(o,o+b"\t\treturn"+nl))
