import sys
f=sys.argv[1]+'/chaintest.gd'; s=open(f,newline='',encoding='utf8').read()
for a,n in [("while links < 14 and dry < 260 and","while links < 14 and dry < 520 and"),("	if dry >= 260: print","	if dry >= 520: print"),
("	while p.state in [Player.S.HOP, Player.S.KICK] and m < 100: m += 1; await ticks(1)\n	if p.state != Player.S.PERCH: stuck += 1\n",
 "	while p.state in [Player.S.HOP, Player.S.KICK] and m < 240: m += 1; await ticks(1)\n	if p.state != Player.S.PERCH: stuck += 1; print(\"   did not end on a spot: %s after %d ticks at %s, spot %s\" % [Player.S.keys()[p.state], m, p.global_position, p._perch])\n")]:
    if s.count(a)!=1: a=a.replace('\n','\r\n'); n=n.replace('\n','\r\n')
    assert s.count(a)==1,a; s=s.replace(a,n)
open(f,'w',newline='',encoding='utf8').write(s)
