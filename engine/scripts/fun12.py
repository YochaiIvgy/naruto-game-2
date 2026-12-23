import sys
f=sys.argv[1]+'/chaintest.gd'; s=open(f,'rb').read().decode()
o="			refused += 1; continue\n"; assert s.count(o)==1
s=s.replace(o,"			refused += 1; print(\"   refused: %s from %s now %s t %.2f, target %d, lit %s, old age %.2f, dist %.0f, at %s\" % [\"E\" if bounce else \"Q\", air, Player.S.keys()[p.state], p._t, p.target.size(), p.lit, p.target_t, a.distance_to(seen[0]), p.global_position]); continue\n")
open(f,'wb').write(s.encode())
