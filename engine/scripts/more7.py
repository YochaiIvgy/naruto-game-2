import sys
f=sys.argv[1]+'/hud.gd'; s=open(f,newline='',encoding='utf8').read()
for o,n in [("c.draw_circle(s, 4.6 * k, Color(0.04, 0.02, 0.07, 0.42 * seen))","c.draw_circle(s, 7.0 * k, Color(0.04, 0.02, 0.07, 0.62 * seen))"),
("c.draw_circle(s, 3.0 * k, Color(VIOLET, 0.62 * seen))","c.draw_circle(s, 4.4 * k, Color(1, 1, 1, 0.92 * seen))")]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(f,'w',newline='',encoding='utf8').write(s)
