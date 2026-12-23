import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
# The arc of 22 December (26 forward, 25 up, gravity 30), flown 1.19 times as fast: speeds x 1.19, gravity x 1.42, same shape.
ed('player.gd',[
("const LEAP := 42.0               # nearly as fast as Q.","const LEAP := 31.0               #"),
("const LEAP_UP := 56.0\n","const LEAP_UP := 29.8\n"),
("const LEAP_GRAV := 62.0         # high, but quick up and quick down, never floating","const LEAP_GRAV := 42.5"),
("const LEAP_RANGE := 80.0 ","const LEAP_RANGE := 56.0 "),
("absf(velocity.y) > 7.0 else 40.0 #","absf(velocity.y) > 5.4 else 27.0 #"),
("(cam.pitch + 0.16) * 14.0, 50.0, 62.0)","(cam.pitch + 0.16) * 16.7, 25.0, 37.0)"),
("(LEAP + 0.8 * k + 8.0 * big)","(LEAP + 0.95 * k + 10.7 * big)"),
("(up + 14.0 * big)","(up + 16.7 * big)"),
("-72.0 if _leaping","-52.0 if _leaping"),
("(50.0 if _leaping else 30.0)","(42.0 if _leaping else 30.0)"),
("velocity.y * velocity.y - 118.0 * y","velocity.y * velocity.y - 79.0 * y"),
("maxf(under, 0.0)), 0.0) / 59.0","maxf(under, 0.0)), 0.0) / 39.5"),
("maxf(velocity.y, 0.0) * velocity.y / 118.0","maxf(velocity.y, 0.0) * velocity.y / 79.0"),
("_comes_down(to.y)) / 55.0","_comes_down(to.y)) / 32.0"),
("const STEER := 50.0\n","const STEER := 37.0\n"),
("[44.0, 38.0, 50.0, 31.0, 56.0, 24.0]):","[32.0, 27.0, 36.0, 23.0, 39.0, 18.0]):"),
("time > (3.0 if sure else 2.7) or (time < 0.18 ","time > (1.9 if sure else 1.6) or (time < 0.21 "),
("to.y / time + 31.0 * time, 10.0, 54.0)","to.y / time + 21.3 * time, 9.5, 40.0)"),
("if g < 27.0 / slack or g > 102.0 *","if g < 21.0 / slack or g > 71.0 *"),
("absf(g - LEAP_GRAV) / 30.0","absf(g - LEAP_GRAV) / 20.0"),
("if g < 14.0 or g > 220.0: continue","if g < 9.0 or g > 160.0: continue"),
])
ed('edges.gd',[(".normalized() * 34.0 +",".normalized() * 20.0 +"),("d < best and d < 88.0","d < best and d < 66.0")])
ed('chaintest.gd',[("p.velocity.y > 30.0","p.velocity.y > 22.0"),("fastest < 110.0","fastest < 75.0")])
