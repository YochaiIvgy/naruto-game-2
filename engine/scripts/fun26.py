import sys
f=sys.argv[1]+'/hud.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
for o,n in [
('Color("ff5cf4")','Color("ff86ff")'),
("(6.0 if locked else 13.0) * k * snap - out * fat * 0.9","(8.0 if locked else 21.0) * k * snap - out * fat * 0.7"),
("out * (25.0 * k + fat * 1.6)","out * ((26.0 if locked else 13.0) * k + fat * 1.3)"),
("(13.0 * k + fat * 0.9)","((15.0 if locked else 17.0) * k + fat * 0.7)"),
("tip + out * fat * 0.9, tip + back - wide]), ink, 5.0 * k + fat, true)","tip + out * fat * 0.7, tip + back - wide]), ink, 8.0 * k + fat * 0.9, true)"),
("if not locked: c.draw_circle(s, 4.0 * k + fat * 0.5, ink)","if not locked: c.draw_circle(s, 6.0 * k + fat * 0.5, ink)"),
("	c.draw_circle(s, 7.0 * k, Color(0.04, 0.02, 0.07, 0.8))\n	c.draw_circle(s, 4.0 * k, VIOLET)","	c.draw_circle(s, 11.0 * k, Color(0.04, 0.02, 0.07, 0.8))\n	c.draw_circle(s, 7.5 * k, VIOLET)"),
]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
