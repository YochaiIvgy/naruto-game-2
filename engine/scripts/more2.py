import sys
f=sys.argv[1]+'/player.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
for o,n in [
("	for i in mini(best.size(), 160):\n","	for i in best.size():\n"),
("		if not same and shut.any(func(s: Vector3) -> bool: return s.dot(line) > 0.9978): continue\n		if shut.size() > 30: break\n",
"""		if not same: # the more is hidden, the further aside he looks
			var wide := 0.9978 if shut.size() < 10 else 0.992 if shut.size() < 20 else 0.975
			var hid := false
			for z in shut:
				if z.dot(line) > wide: hid = true; break
			if hid: continue
		if shut.size() > 34: break
"""),
]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
