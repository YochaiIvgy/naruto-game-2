import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("const HOP_RANGE := 38.0\n","const HOP_RANGE := 38.0\nconst LEAP_RANGE := 56.0          # in a leap he comes down much further ahead\n"),
("const LEAP := 21.0 ","const LEAP := 26.0 "),("const LEAP_UP := 19.0\n","const LEAP_UP := 25.0\n"),
("(cam.pitch + 0.16) * 14.0, 16.0, 25.0)","(cam.pitch + 0.16) * 14.0, 21.0, 31.0)"),
("world.perches_near(eye, HOP_RANGE + 6.0)","world.perches_near(eye, _range() + 6.0)"),
("or d > HOP_RANGE + (6.0 if held else 0.0): return 9.0","or d > _range() + (6.0 if held else 0.0): return 9.0"),
("	return ang / HOP_CONE + absf(d - 21.0) / 45.0 - (0.35 if held else 0.0)\n",
"""	var want := absf(d - 21.0) / 45.0
	if _leaping and state == S.AIR: # the best spot is the one the arc comes down on: ahead of him and below
		var to: Vector3 = q[0] - global_position
		var gone := (to * Vector3(1, 0, 1)).length()
		want = absf(gone - _comes_down(to.y)) / 32.0 + maxf(to.y - maxf(velocity.y, 0.0) * velocity.y / 56.0 + 2.0, 0.0) * 0.06
	return ang / HOP_CONE + want - (0.35 if held else 0.0)


func _range() -> float:
	return LEAP_RANGE if _leaping and state == S.AIR else HOP_RANGE


## How far ahead the leap he is in passes this height on the way down.
func _comes_down(y: float) -> float:
	var under := velocity.y * velocity.y - 56.0 * y
	return h.length() * maxf(velocity.y + sqrt(maxf(under, 0.0)), 0.0) / 28.0
"""),
("clampf(h.length() * 1.3, 24.0, 46.0)","clampf(h.length() * 1.15, 24.0, 42.0)"),
("elif _leaping and velocity.y > -14.0:","elif _leaping and velocity.y > -18.0:"),
])
ed('rig.gd',[("clampf(-46.0 + vy * 1.5, -76.0, -18.0)","clampf(-46.0 + vy * 1.2, -76.0, -16.0)")])
ed('chaintest.gd',[("p.h.length() > 17.0 and p.h.length() < 26.0 and p.velocity.y > 14.0,","p.h.length() > 22.0 and p.h.length() < 32.0 and p.velocity.y > 18.0,")])
ed('world.gd',[
("		mi.visibility_range_end = 125.0\n","		mi.visibility_range_end = 125.0\n		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED # sky light filters down through the leaves\n"),
("		fi.visibility_range_begin = 125.0\n","		fi.visibility_range_begin = 125.0\n		fi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED\n"),
("	mi.custom_aabb = AABB(Vector3(-700, -50, -700), Vector3(1400, 400, 1400))\n","	mi.custom_aabb = AABB(Vector3(-700, -50, -700), Vector3(1400, 400, 1400))\n	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED\n"),
])
ed('main.gd',[
("env.tonemap_exposure = 1.25","env.tonemap_exposure = 1.12"),
("env.fog_density = 0.00105","env.fog_density = 0.00062"),
("env.volumetric_fog_density = 0.0032","env.volumetric_fog_density = 0.0016"),
("env.adjustment_saturation = 1.16\n	env.adjustment_contrast = 1.10","env.adjustment_saturation = 1.24\n	env.adjustment_contrast = 1.22"),
("env.sdfgi_energy = 1.0","env.sdfgi_energy = 1.25"),
])
ed('../shaders/grass.gdshader',[("vec3(0.110, 0.180, 0.032), vec3(0.125, 0.155, 0.040)","vec3(0.088, 0.150, 0.034), vec3(0.092, 0.122, 0.040)")])
