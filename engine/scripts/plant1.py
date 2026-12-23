import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('hero.gd',[
("""				clip.remove_track(i)
		if suffix not in""","""				# On the spot the body sways over planted feet, so that stays. Clips that travel are held still instead.
				if clip.track_get_type(i) == Animation.TYPE_POSITION_3D and suffix in GROUNDED: continue
				if clip.track_get_type(i) == Animation.TYPE_SCALE_3D: clip.remove_track(i); continue
				var still := skel.get_bone_rest(skel.find_bone(bone)).origin
				for k in clip.track_get_key_count(i): clip.track_set_key_value(i, k, still)
		if suffix not in"""),
("const FLIP := ","const GROUNDED := [\"nut0\", \"run1\", \"lan0\"]\nconst RUN_PACE := 5.4 # metres a second the feet push back at in the run clip\nconst FLIP := "),
('rate = clampf(speed / 8.0, 0.55, 1.6)','rate = clampf(speed / RUN_PACE, 0.40, 2.5)'),
])
ed('player.gd',[
("		var time := far / (clampf(h.length() * s, 18.0, 44.0) if air else s)\n","		var time := far / (clampf(h.length() * s, 18.0, 44.0) if air else s)\n		if time > 1.7: continue\n"),
("want * (0.55 if _leaping else 0.35) - (0.25 if held else 0.0)","want * (0.55 if _leaping else 0.35) - (0.45 if held else 0.0)"),
])
ed('chaintest.gd',[
("Player.S.PERCH] and n < 200: n += 1; await ticks(1)\n		var b: Vector3","Player.S.PERCH] and n < 300: n += 1; await ticks(1)\n		var b: Vector3"),
('		if p.state != Player.S.HOP: lost += 1; continue\n		flown += 1\n','		if p.state != Player.S.HOP: lost += 1; continue\n		flown += 1; to = p._perch[0]\n'),
('print("   no launch, state ", Player.S.keys()[p.state])','print("   no launch, state ", Player.S.keys()[p.state], " kind ", p._perch[1], " spot ", p._perch[0], " he ", p.global_position, " through ", p._through, " t ", p._t)'),
])
ed('main.gd',[
("	sun.light_angular_distance = 0.6 #","	sun.light_angular_distance = 0.0 # set to 0.6:"),
("	sun.shadow_blur = 1.0\n","	sun.shadow_blur = 1.6\n"),
("Sky.RADIANCE_SIZE_128","Sky.RADIANCE_SIZE_64"),
("	env.sdfgi_enabled = true\n","	env.sdfgi_enabled = OS.get_cmdline_user_args().has(\"--rich\") # real bounced light, too heavy for this PC: the sky fakes it instead\n"),
("	env.ssil_enabled = true\n","	env.ssil_enabled = env.sdfgi_enabled\n"),
("env.adjustment_saturation = 1.24\n	env.adjustment_contrast = 1.22","env.adjustment_saturation = 1.16\n	env.adjustment_contrast = 1.14"),
])
ed('../shaders/sky.gdshader',[("if (EYEDIR.y < 0.0) col *= mix(1.0, 0.45, smoothstep(0.0, -0.4, EYEDIR.y)); }",
"col = mix(col, vec3(0.50, 0.40, 0.27) * mix(vec3(1.0), vec3(1.0, 0.72, 0.55), sunset) * (1.0 - night_amount * 0.93), smoothstep(0.05, -0.30, EYEDIR.y)); } // sunlit ground throwing warm light back up\n	")])
ed('looktest.gd',[("p.choose_character(\"original\"); main.hud","if not args.has(\"--mine\"): p.choose_character(\"original\")\n	main.hud")])
