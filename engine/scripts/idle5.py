import sys
p=sys.argv[1]+'/poses.gd'; s=open(p,'rb').read().decode('utf8'); cr='\r\n' in s; s=s.replace('\r\n','\n')
for o,n in [('	var over := 0.0 # he only','	var over := -1.0 # he only'),
('* 0.985\n','* 0.993\n'),
('		over += 0.012 * log(1.0 + exp(clampf(high / 0.012, -30.0, 30.0)))\n	move.y -= over\n','		over = maxf(over, high)\n	move.y -= 0.008 * log(1.0 + exp(clampf(over / 0.008, -30.0, 30.0)))\n')]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(p,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
