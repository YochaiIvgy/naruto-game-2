import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('hero.gd',[
('lerpf(0.38, 0.19, clampf(vy / 15.0, 0.0, 1.0)) if vy > 0.0 else lerpf(0.40, 0.53, clampf(-vy / 24.0, 0.0, 1.0))','lerpf(0.31, 0.18, clampf(vy / 15.0, 0.0, 1.0)) if vy > 0.0 else lerpf(0.31, 0.37, clampf(-vy / 24.0, 0.0, 1.0)) # later on his hands come up in front of his face'),
])
ed('posefilm.gd',[
('				if a > most[0]:','				if a > 14.0 and OS.get_cmdline_user_args().has("--snaps"): print("   snap %s %.2f %s %d deg, melt %.2f len %.2f twin %s, clip pose moved %d" % [x.vary.playing, x.state_t, s.get_bone_name(x.vary._bones[i]), a, x.vary._melt, x.vary._melt_len, x.vary._twin, rad_to_deg(x.get_meta("src", x.vary._shown)[i].angle_to(x.vary._shown[i]))])\n				if a > most[0]:'),
('		last.assign(now)\n','		last.assign(now); x.set_meta("src", x.vary._shown.duplicate())\n'),
('	for v: float in [PI','	if DisplayServer.get_name() == "headless":\n		for w: String in ["jump", "leap", "zip", "stop", "stance"]: _measure(w)\n		print("measured"); get_tree().quit(); return\n	for v: float in [PI'),
])
