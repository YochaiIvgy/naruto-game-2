import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('loose.gd',[
('const TAIL := {"pull": 0.0012, "bend": 1.25, "air": 2.0, "flutter": 1.30, "fall": 9.8, "slow": 3.2, "lag": 0.55}',
 'const TAIL := {"pull": 0.0012, "bend": 0.70, "air": 1.9, "flutter": 0.42, "fall": 9.8, "slow": 5.0, "lag": 0.40}'),
])
ed('main.gd',[
("var clock := 0.36 ","var clock := 0.335 "),
("	sun.shadow_blur = 1.1\n","	sun.shadow_blur = 1.0\n	sun.shadow_normal_bias = 1.2\n"),
("	sun.light_angular_distance = 0.0\n","	sun.light_angular_distance = 0.6 # shadows are crisp at the feet and soften with distance, like the real sun\n"),
("	sky.radiance_size = Sky.RADIANCE_SIZE_64\n","	sky.radiance_size = Sky.RADIANCE_SIZE_128\n	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL\n"),
("Environment.AMBIENT_SOURCE_COLOR\n","Environment.AMBIENT_SOURCE_SKY\n	env.ambient_light_sky_contribution = 0.85\n"),
("Environment.TONE_MAPPER_ACES\n	env.tonemap_white = 5.0\n","Environment.TONE_MAPPER_AGX\n	env.tonemap_exposure = 1.25\n"),
("	env.ssao_radius = 1.6\n	env.ssao_intensity = 2.4\n	env.ssao_light_affect = 0.12\n",
"""	env.ssao_radius = 1.4
	env.ssao_intensity = 2.0
	env.ssao_light_affect = 0.08
	# light that bounces: off the ground onto walls, off walls into the shade
	env.sdfgi_enabled = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.4
	env.sdfgi_use_occlusion = true
	env.sdfgi_read_sky_light = true
	env.sdfgi_bounce_feedback = 0.4
	env.sdfgi_energy = 1.0
	env.ssil_enabled = true
	env.ssil_radius = 4.0
	env.ssil_intensity = 1.0
	RenderingServer.gi_set_use_half_resolution(true)
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_16)
	RenderingServer.environment_set_sdfgi_frames_to_converge(RenderingServer.ENV_SDFGI_CONVERGE_IN_15_FRAMES)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, 50.0, 300.0)
"""),
("	env.adjustment_saturation = 1.12\n	env.adjustment_contrast = 1.07\n","	env.adjustment_saturation = 1.16\n	env.adjustment_contrast = 1.10\n"),
("lerpf(lerpf(2.05, 1.9, dusk), 0.42, night)","lerpf(lerpf(3.3, 2.9, dusk), 0.42, night)"),
("	env.ambient_light_energy = lerpf(0.74, 0.70, night)\n","	env.ambient_light_energy = lerpf(0.85, 0.70, night)\n"),
])
ed('../shaders/sky.gdshader',[("	if (EYEDIR.y > 0.015) {","	if (AT_CUBEMAP_PASS) { col = mix(col, mix(vec3(0.80, 0.84, 0.88), vec3(0.95, 0.60, 0.42), sunset) * (1.0 - night_amount * 0.94), 0.30 * smoothstep(0.0, 0.2, y)); if (EYEDIR.y < 0.0) col *= mix(1.0, 0.45, smoothstep(0.0, -0.4, EYEDIR.y)); }\n	else if (EYEDIR.y > 0.015) {")])
ed('../shaders/leaf.gdshader',[
("	vec3 tint = pow(COLOR.rgb, vec3(2.2));\n","	vec3 tint = pow(COLOR.rgb, vec3(2.2)); tint = mix(vec3(dot(tint, vec3(0.3, 0.6, 0.1))), tint, 0.80);\n"),
("	EMISSION = ALBEDO * 0.10 * (1.0 - night_amount);\n",""),
])
ed('looktest.gd',[
("	for i in VIEWS.size():\n","	if args.has(\"--costs\"): await _costs(c, vp); get_tree().quit(); return\n	for i in VIEWS.size():\n"),
])
f=R+'/looktest.gd'; s=open(f).read()
s+='''

func _ms(vp: RID) -> float:
	await get_tree().create_timer(0.9).timeout
	var best := []
	for k in 30:
		await RenderingServer.frame_post_draw
		best.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	best.sort()
	return best[15]


func _costs(c: Camera3D, vp: RID) -> void:
	var p: Player = main.player; var e: Environment = main.env; var sun: DirectionalLight3D = main.sun
	for i in [0, 2]:
		var v: Array = VIEWS[i]
		var at: Vector3 = v[0]; at.y = maxf(at.y, main.world.height(at.x, at.z))
		p.place(at, 0.0); p.locked = true
		await get_tree().create_timer(0.5).timeout
		c.global_position = p.shown + v[2]; c.look_at(p.shown + v[3]); c.current = true
		await get_tree().create_timer(1.0).timeout
		var said := "view %d  all on %.1f ms" % [i, await _ms(vp)]
		for n: String in ["sdfgi_enabled", "ssil_enabled", "ssao_enabled", "volumetric_fog_enabled", "glow_enabled"]:
			e.set(n, false); said += " | without %s %.1f" % [n.trim_suffix("_enabled"), await _ms(vp)]; e.set(n, true)
		sun.light_angular_distance = 0.0; said += " | without soft sun %.1f" % await _ms(vp); sun.light_angular_distance = 0.6
		print("saved cost ", said)
'''
open(f,'w',newline='\n').write(s)
