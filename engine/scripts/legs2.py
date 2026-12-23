import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
('straight on they take turns, and when he has to turn right round he lands on both.\n','and straight on they take turns.\n'),
('	rig.both = false; rig.lean_to = 0.0\n','	rig.lean_to = 0.0\n'),
('		rig.both = absf(turn) > 1.75\n',''),
('* absf(beside); rig.both = false\n		else: rig.both = true\n','* absf(beside)\n'),
])
ed('rig.gd',[('var both := false              # both feet together on the next touch\n','')])
ed('hero.gd',[
('		if both: _add("jmp0", 0.50, 1.0)\n		else: _add("run1", next + lerpf','		_add("run1", next + lerpf'),
('		if both: _add("jmp0", 0.50, _in)\n		else: _add("run1", next, _in)\n','		_add("run1", next, _in)\n'),
(' + (-0.14 if both else 0.0)\n','\n'),
('"hop", "swoop": return 0.045 if','"hop", "swoop": return 0.06 if'),
])
ed('vary.gd',[
('if s == "kick" and (hero.both or side == signf(hero.reach)):','if s == "kick" and side == signf(hero.reach):'),
('Vector3(side * (0.11 if hero.both else 0.05), 0, 0)','Vector3(side * 0.05, 0, 0)'),
('up * (0.0 if hero.both else 0.16)','up * 0.16'),
])
ed('posefilm.gd',[
(' h.both = false; h.lean_to = 0.0; h.zip',' h.lean_to = 0.0; h.zip'),
('h.zip = -h.push; h.both = false; h.hop_len','h.zip = -h.push; h.hop_len'),
('h.reach = h.side; h.both = wall == 0.0; h.hop_len','h.reach = h.side; h.hop_len'),
('				if k >= air: h.near = 9.0; h.set_state("perch", 0.05); h.animate(D); if each: each.call(h); continue\n','''				if k >= air:
					h.near = 9.0; h.set_state("perch", 0.05); h.animate(D)
					if each: each.call(h)
					continue
'''),
])
