import sys
p=sys.argv[1]+'/legcheck.gd'; s=open(p,'rb').read().decode('utf8'); cr='\r\n' in s; s=s.replace('\r\n','\n')
for o,n in [('		for n in 12:\n','		for n in 45:\n			if n >= 12 and (trunks > 0 or start[0].y < 10.0): break # goes on through the trees until he has been on a trunk\n			if n in [22, 34]: keys([]); p.place(start[0], 0); turn_to(start[1] + Vector3(n - 28, 0, 28 - n) * 4.0, 1.0); keys(["fwd"]); await ticks(70)\n')]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(p,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
p=sys.argv[1]+'/standfilm.gd'; s=open(p,'rb').read().decode('utf8'); s='\n'.join(l for l in s.split('\n') if 'print("slip' not in l); open(p,'wb').write(s.encode('utf8'))
