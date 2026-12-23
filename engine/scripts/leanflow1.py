import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('rig.gd',[('var over_edge := false','var into_next := 0.0           # E: how much he turns on the next spot, + is left. He comes down leaning that way already\nvar over_edge := false')])
ed('player.gd',[
('	if absf(flat.normalized().dot(n)) > 0.85:','	if absf(flat.normalized().dot(n)) > 0.92:'),
('	rig.over_edge = state == S.VAULT\n','''	rig.over_edge = state == S.VAULT
	var bend := 0.0
	if _through and _perch and _perch[1] != World.P.TRUNK and (state == S.PERCH or state == S.HOP and _arc > 0.0 and _path_len - _t < 0.40):
		var came := _hop_dir if state == S.PERCH else velocity * Vector3(1, 0, 1)
		if came.length() > 0.5: bend = clampf(came.signed_angle_to(_launch_dir(), Vector3.UP) / 1.1, -1.0, 1.0)
	elif state == S.AIR and _leaping: bend = rig.into_next * (1.0 - smoothstep(0.0, 0.25, _t))
	rig.into_next = lerpf(rig.into_next, bend, 1.0 - exp(-dt * 11.0))
'''),
])
ed('hero.gd',[
('	var f := 1.0 - exp(-dt * (34.0 if','	if absf(into_next) > 0.02 and state in ["leap", "perch"]: goal = Quaternion(Vector3.BACK, deg_to_rad(19.0 * into_next)) * goal\n	var f := 1.0 - exp(-dt * (34.0 if'),
])
# the wall landing, tried on every edge of the town that allows it
s=open(R+'/edgecheck.gd','rb').read().decode('utf8').replace('\r\n','\n')
i=s.index('## E landing on walls below an edge'); j=s.index('## Where E comes down all over town')
s=s[:i]+'''## E at every edge of the town he can fly along: does he plant his feet on the wall below it, and does he get away from there?
func _sides(filming: bool) -> void:
	if filming: c = Camera3D.new(); c.fov = 50; add_child(c)
	var out := Image.create(1680, 630, false, Image.FORMAT_RGB8); var rows := 0
	var good := 0; var stood := 0; var left := 0; var why := {}; var seen := {}; var all: Array = []
	for at: Vector3 in [Vector3(14, 3.4, 84), Vector3(14, 3.4, 40), Vector3(14, 3.4, 0), Vector3(14, 3.4, -40)]:
		keys([]); p.place(at, 0); p.lit = true
		for k in 90: main.cam.yaw += 0.07; await ticks(1)
		for from: Dictionary in [main.world.perches, p.edges.found, main.world.extras]:
			for cell: Array in from.values():
				for q: Array in cell:
					if q[1] == World.P.TOP and q.size() > 4 and (q[4] as Vector3).length() > 0.5 and q[0].distance_to(at) < 45.0 and not seen.has(q[0]): seen[q[0]] = true; all.append(q)
	var tried := 0
	for q: Array in all:
		if good >= (3 if filming else 14) or tried > 500: break
		for s: float in [1.0, -1.0]:
			var n: Vector3 = ((q[4] as Vector3) * Vector3(1, 0, 1)).normalized(); var go := n.cross(Vector3.UP) * s
			var a: Vector3 = q[0] - go * 13.0 + n * 3.0 + Vector3.UP * 0.5
			tried += 1
			if not p._ray(a, a - Vector3.UP * 0.5).is_empty() or not p._ray(a + Vector3.UP, q[0] + n * 1.2).is_empty(): continue
			keys([]); p.place(a, 0.0); p.h = go * 26.0; p.velocity = p.h + Vector3.UP * 8.0; p.lit = true; p._leaping = true; p._t = 0.2; p.state = Player.S.AIR
			var look := (go + n * 0.25).normalized(); main.cam.yaw = atan2(-look.x, -look.z); main.cam.pitch = -0.16; main.cam.snap(); p.facing = main.cam.yaw
			var no: String = p._why_not(q); why[no] = why.get(no, 0) + 1
			if no != "good": continue
			good += 1; p.target = q; p.target_t = 9.0; p._start_hop(true); p._holding = true; p.charge = 0.0; p._held = -9.0; Input.action_press("launch")
			var bits: Array[Image] = []; var was := Vector3.ZERO; var on := false
			for f in 110:
				await get_tree().process_frame
				if p.state == Player.S.PERCH:
					if not on: on = true; was = p.global_position; stood += int(p._perch[1] == World.P.TRUNK and not p._ray(was + Vector3.UP, was + Vector3.UP - p._n * 0.9).is_empty())
					if p._t > 0.25: Input.action_release("launch"); p._holding = false
				if filming and bits.size() < 8 and (on or p._path_len - p._t < 0.30) and f % 4 == 0:
					var to: Vector3 = p.shown + Vector3.UP * 0.8; c.global_position = to - go * 3.4 + n * 3.4 + Vector3.UP * 0.8; c.look_at(to); c.make_current()
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var h := im.get_height()
					im = im.get_region(Rect2i((im.get_width() - h * 7 / 10) / 2, h * 15 / 100, h * 7 / 10, h * 7 / 10)); im.resize(210, 210, Image.INTERPOLATE_LANCZOS); bits.append(im)
				if on and p.state == Player.S.AIR and p._t > 0.25: break
			Input.action_release("launch")
			left += int(on and p.global_position.distance_to(was) > 5.0)
			if filming:
				for i in bits.size(): out.blit_rect(bits[i], Rect2i(0, 0, 210, 210), Vector2i(i * 210, rows * 210))
				rows += 1; out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/sides.jpg"), 0.92)
			break
	print("   ", all.size(), " edges, ", why)
	check("E lands on the wall below an edge", good > 2 and stood == good, "%d of %d" % [stood, good])
	check("and gets away from there", left == good, "%d of %d" % [left, good])
	print("RESULT  %d failed" % fails); get_tree().quit()


'''+s[j:]
s=s.replace('await _sides(); print("sides film done"); get_tree().quit()','await _sides(filming)')
open(R+'/edgecheck.gd','wb').write(s.encode('utf8'))
