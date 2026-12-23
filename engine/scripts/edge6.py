import sys
f=sys.argv[1]+'/player.gd'; b=open(f,'rb').read()
for a,n in [(b"s.dot(line) > 0.9978)",b"s.dot(line) > 0.9996)"),(b"if shut.size() > 30: break",b"if shut.size() > 45: break"),(b"	if is_on_floor(): _land(); return\r\n	if is_on_ceiling()",b"	if is_on_floor() and not (_leaping and _t < 0.20 and velocity.y > 0.0): _land(); return # brushing the slope he leaps off is not a landing\r\n	if is_on_ceiling()")]:
    if b.count(a)!=1: a=a.replace(b'\r\n',b'\n'); n=n.replace(b'\r\n',b'\n')
    assert b.count(a)==1,a; b=b.replace(a,n)
open(f,'wb').write(b)
