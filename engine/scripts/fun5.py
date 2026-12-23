import sys,os
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("const TOUCHES := 4 ","const TOUCHES := 12 "),
("# most surfaces he kicks off on one zip","# only a safety stop: the terrain decides how many there are"),
("const LONG := 14.0               # a jump longer than this gets a bounce off the ground or a roof on the way\n","const STEPS: Array[float] = [7.0, 9.5, 12.5] # how far ahead he looks for the next thing to touch, metres\n"),
("	while stops.size() < (TOUCHES if start.distance_to(goal) > 28.0 else TOUCHES - 1):\n","	while stops.size() < TOUCHES:\n"),
("	for f: float in [0.36, 0.50, 0.64]:\n		var mid","	for step in STEPS:\n		var f := step / whole\n		if f > 0.70: f = 0.5\n		var mid"),
("		if whole > LONG: # nothing beside him may still leave a roof or the ground to bounce off\n			for k","		if true: # a roof or the ground will do as well\n			for k"),
("	for q: Array in world.perches_near(from.lerp(goal, 0.5), 8.0): # treetops","	for q: Array in world.perches_near(from.lerp(goal, minf(9.5 / whole, 0.5)), 8.0): # treetops"),
("		if absf(off) < 8.0 and (last_side","		if absf(off) < 8.0 and from.distance_to(q[0]) < 17.0 and (last_side"),
("		var longer := (a + b) / whole\n		if longer > 1.38 or","		var longer := (a + b) / whole\n		var on_way := from.lerp(goal, clampf((at - from).dot(line) / (whole * whole), 0.0, 1.0))\n		if longer > 1.38 or b > whole - 3.0 or"),
("		var cost := longer - minf","		var cost := longer + maxf(on_way.y - at.y - 2.0, 0.0) * 0.03 - minf"),
("	_path_len = clampf(d / DIVE, 0.06, 0.70)\n","	_path_len = clampf(d / (DIVE + 3.0 * mini(_route.size(), 5)), 0.06, 0.70) # the longer the run of touches, the quicker he takes them\n"),
("	global_position = _along(lerpf(u, u * u, 0.4))\n	if u < 1.0: return\n	if _via","	global_position = _along(lerpf(u, u * u, 0.4 if _via.is_empty() else 0.15))\n	if u < 1.0: return\n	if _via"),
("	if _route:\n		_via = _route.pop_front()\n","	var more := not _route.is_empty()\n	if more:\n		_via = _route.pop_front()\n"),
("	cam.kick(0.8)\n	sound.play(\"leap\", 1.18, -4.0)","	cam.kick(0.35 if more else 0.8) # many touches in a row must not shake the view\n	sound.play(\"leap\", 1.18, -8.0 if more else -4.0)"),
("	cam.kick(-0.35)\n	if _via[2]","	cam.kick(-0.15 if _route else -0.35)\n	if _via[2]"),
])
ed('fx.gd',[
('var _rings := []\n','var _rings := []\nvar _ripples := []\n'),
('"ring": 0}','"ring": 0, "ripple": 0}'),
('	_trail = ImmediateMesh.new()\n','''	var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/ripple.gdshader"); rm.render_priority = 1
	b = MeshBuilder.new()
	b.quad([Vector3(-1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, -1)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], Color.WHITE, 0, false)
	_pool("ripple", b.mesh(rm), 64)
	_trail = ImmediateMesh.new()
'''),
('"ring": _rings}[n]','"ring": _rings, "ripple": _ripples}[n]'),
('	_step("ring", _rings, dt)\n','	_step("ring", _rings, dt)\n	_step("ripple", _ripples, dt)\n'),
('		if n == "ring":\n','		if n == "ring" or n == "ripple":\n'),
('	ring(p + Vector3.UP * 0.025, 0.55 + 0.35 * hard, 0.38, Color(0.94, 0.99, 1.0, 0.85))\n	ring(p + Vector3.UP * 0.020, 1.3 + 0.9 * hard, 1.05, Color(0.84, 0.95, 1.0, 0.42))\n	ring(p + Vector3.UP * 0.015, 2.1 + 1.3 * hard, 1.6, Color(0.80, 0.93, 1.0, 0.22))\n',
 '	ripple(p, 1.5 + 1.0 * hard, 1.5, 0.75)\n'),
('	ring(p + Vector3.UP * 0.03, 1.2 + 2.2 * strength, 0.9, Color(0.85, 0.97, 1.0, 0.8))\n	ring(p + Vector3.UP * 0.03, 0.7 + 1.2 * strength, 0.6, Color(0.85, 0.97, 1.0, 0.8))\n','	ripple(p, 2.0 + 3.0 * strength, 1.8, 1.0)\n	for i in int(5 + 8 * strength): puff(p + Vector3.UP * 0.15, Vector3(randf_range(-1.4, 1.4), randf_range(0.8, 2.6), randf_range(-1.4, 1.4)), randf_range(0.16, 0.30), randf_range(0.35, 0.6), Color(0.88, 0.97, 1.0))\n'),
("## A drop of water: falls","""## Waves running out over the surface.
func ripple(p: Vector3, size: float, life: float, strength: float) -> void:
	_emit("ripple", _ripples, {"p": Vector3(p.x, p.y + 0.02, p.z), "s": size, "life": life, "t": 0.0, "c": Color(randf(), randf(), 1.0, strength), "b": Basis.IDENTITY})


## A drop of water: falls"""),
# the splash is thrown up around the foot and carried along a little by it
("		drop(p + out * 0.10, out * randf_range(0.9, 2.2) * hard + back * randf_range(0.0, 1.5) + Vector3.UP * randf_range(2.2, 4.4) * hard, randf_range(0.022, 0.050), randf_range(0.35, 0.62))",
 "		drop(p + out * 0.10, out * randf_range(0.9, 2.4) * hard + v * randf_range(0.05, 0.40) + Vector3.UP * randf_range(2.4, 5.0) * hard, randf_range(0.030, 0.065), randf_range(0.40, 0.70))"),
("back * randf_range(2.0, 5.5) * hard + side * w * 1.7 +","v * randf_range(0.0, 0.30) + side * w * 2.4 * hard +"),
("randf_range(0.025, 0.062), randf_range(0.40, 0.75))","randf_range(0.030, 0.075), randf_range(0.40, 0.75))"),
])
open(R+'/../shaders/ripple.gdshader','w',newline='\n').write('''shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Waves spreading from one point. COLOR.a = strength fading with age, COLOR.rg = a random offset.
global uniform float night_amount;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 o = COLOR.rg * 40.0;
	float r = length(p) + (vnoise(p * 3.0 + o) - 0.5) * 0.10;
	float wave = sin(r * 26.0 - 1.2);
	float band = smoothstep(0.12, 0.45, r) * (1.0 - smoothstep(0.72, 1.0, r));
	float crest = smoothstep(0.55, 1.0, wave) * band * (0.35 + 0.9 * vnoise(p * 5.0 - o));
	float dark = smoothstep(0.55, 1.0, -wave) * band * 0.30;
	float foam = smoothstep(0.52, 0.80, vnoise(p * 9.0 + o) * 0.6 + vnoise(p * 21.0 - o) * 0.4 + (0.40 - r) * 0.7) * smoothstep(0.25, 0.8, COLOR.a);
	float light = max(crest * 0.75, foam);
	ALBEDO = mix(vec3(0.02, 0.07, 0.09), vec3(0.80, 0.90, 0.93), light / max(light + dark, 0.001)) * mix(1.0, 0.18, night_amount);
	ALPHA = clamp((light + dark) * COLOR.a, 0.0, 0.9);
}
''')
ed('chaintest.gd',[
("	var many := [0, 0, 0, 0]\n","	var many := []; many.resize(13); many.fill(0)\n"),
("touches 1/2/3/4:","touches 1, 2, 3...:"),
("[tried, direct, kicked","[tried, direct, kicked") if False else ("jerk < 0.95","jerk < 0.95 and slow < 2.0"),
])
