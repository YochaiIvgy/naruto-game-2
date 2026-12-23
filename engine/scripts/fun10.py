import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
# --- every touch has to earn its place
("	var least := 0.05 if not air or falls else 1e9 # what going without any touch is worth\n","	var least := _strain(start, goal) if not air or falls else 1e9 # what going without any touch is worth\n"),
("				if q[3]: c += 0.75 if w[5] else 0.10\n				else:\n					c -= 0.33 + (0.06 if wall else 0.0) + (0.10 if wall and steep > 0.35 else 0.0)\n",
"""				if q[3] and w[5]: continue # one push off the ground is all he ever needs
				c += _strain(w[2], at)
				if q[3]: c += 0.12
				else:
					c -= 0.10 + (0.08 if wall else 0.0) + (0.10 if wall and steep > 0.35 else 0.0)
					if depth > 0 and not wall and w[8] and absf(at.y - w[2].y) < 1.5: c += 0.45 # hopping along something flat adds nothing
"""),
("paths.append([x[0], w[1] + [q], q[0], x[3], x[4], q[3], x[5], x[6]])","paths.append([x[0], w[1] + [q], q[0], x[3], x[4], q[3] or w[5], x[5], x[6], q[1].y > 0.5])"),
("	# [cost, touches, position, progress, side, last was ground, length, direction]\n","	# [cost, touches, position, progress, side, has used the ground, length, direction, last was flat]\n"),
("on_ground, 0.0, heading]]","on_ground, 0.0, heading, false]]"),
("			var sum: float = x[7] + maxf(turn - 1.25, 0.0) * 0.55\n","			var sum: float = x[7] + maxf(turn - 1.25, 0.0) * 0.55 + _strain(q[0], goal)\n"),
("## Everything he could put a foot on between two points:","""## How much a single jump asks for: a long or steep one is worth breaking up, a short one is not.
func _strain(a: Vector3, b: Vector3) -> float:
	return maxf(a.distance_to(b) - 14.0, 0.0) * 0.05 + maxf(b.y - a.y - 6.0, 0.0) * 0.06


## Everything he could put a foot on between two points:"""),
# --- E: a low, hard push forward from tree to tree
("const LEAP := 27.0\nconst LEAP_UP := 13.5\n","const LEAP := 36.0               # E throws him forward, low and hard\nconst LEAP_UP := 5.5\n"),
("if _leaping: g = 21.0 if velocity.y > 0.0 else 25.0","if _leaping: g = 19.0 if _t < 0.45 else 36.0 # flat while the push lasts, then he really drops"),
("(1.5 if _leaping else 5.0) * dt)","(1.5 if _leaping else 5.0) * dt)\n	if _leaping and h.length() > 24.0: h = h.move_toward(h.normalized() * 24.0, 14.0 * dt)"),
("clampf(LEAP_UP + (cam.pitch + 0.16) * 11.0, 8.5, 20.0) + 0.3 * k","clampf(LEAP_UP + (cam.pitch + 0.16) * 20.0, 3.5, 19.0)"),
("	rig.leap_style = (rig.leap_style + 1) % 3\n","	_leaps += 1\n	rig.leap_style = 0 if _leaps % 4 != 0 else 2 # mostly stretched out low, now and then a corkscrew\n"),
("var _leaping := false\n","var _leaping := false\nvar _leaps := 0\n"),
("	var lift := 0.0 if air else 0.8 + d * 0.07 #","	var lift := 0.0 if air else (0.3 + d * 0.025 if _through else 0.8 + d * 0.07) #"),
("	var push := Vector3.UP * (0.8 + d * 0.07) if","	var push := Vector3.UP * (0.3 + d * 0.025 if _through else 0.8 + d * 0.07) if"),
])
ed('rig.gd',[
('			p["_pitch"] = lerpf(-50, -34, a)\n','			p["_pitch"] = lerpf(-64, -58, a) if leap_style == 0 else lerpf(-50.0, -34.0, a)\n'),
])
ed('chaintest.gd',[
("all[i9].size() > 3 and all[i9 - 1].size() > 3 and all[i9][3] and all[i9 - 1][3]: twice += 1","all.slice(0, i9 + 1).filter(func(z: Array) -> bool: return z.size() > 3 and z[3]).size() > 1 and all[i9][3]: twice += 1"),
("off the ground twice %d","off the ground more than once %d"),
('p.lit and p._leaping and p.chain == 1, "zip %.2f s, %s, %.0f m/s" % [zip, Player.S.keys()[p.state], p.h.length()])','p.lit and p._leaping and p.chain == 1 and p.h.length() > 32.0 and p.velocity.y < 9.0, "zip %.2f s, %s, %.0f m/s forward, %.1f up" % [zip, Player.S.keys()[p.state], p.h.length(), p.velocity.y])'),
])
