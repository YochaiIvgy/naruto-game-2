import sys
f=sys.argv[1]+'/hud.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
for o,n in [('Color("7dff9a") if locked','Color("2ff3ff") if locked'),
 ("			var r := 13.0 * k + fat * 0.75\n","			var r := 17.0 * k + fat * 0.75\n			c.draw_arc(s, 29.0 * k, 0.0, TAU, 40, ink, 4.0 * k + fat, true)\n"),
 ("solid green","solid cyan in a ring")]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
