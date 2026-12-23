import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('rig.gd',[('var wire_at := Vector3.ZERO','var over_edge := false          # up a wall and over the roof edge: the tucked flip, or the vault on a plain ledge\nvar wire_at := Vector3.ZERO')])
ed('hero.gd',[('func _motion() -> String:\n','func _motion() -> String:\n	if over_edge and state in ["flip", "vault"]: return "" # the coded move, with its full turn\n')])
ed('player.gd',[('	rig.animate(dt)\n	wire.step','	rig.over_edge = state == S.VAULT\n	rig.animate(dt)\n	wire.step')])
ed('wirecheck.gd',[
('	if filming: await _film()','	if OS.get_cmdline_user_args().has("--eaves"): await _eaves(filming); return\n	if filming: await _film()'),
('					if bits.size() == 4: Input.action_press','					if bits.size() == 6: Input.action_press'),
('to - go * 4.0 + nn * 2.6 + Vector3.UP * 0.8','to - go * 2.6 + nn * 3.6 + Vector3.UP * 0.9'),
])
s=open(R+'/wirecheck.gd','rb').read().decode('utf8'); nl='\r\n' if '\r\n' in s else '\n'
s+='''

## Running straight up houses with a roof sticking out: he swings out round the edge and has to turn over once on the way.
func _eaves(filming: bool) -> void:
	var flips := 0; var turned := 0; var vaults := 0; var rows := 0; var most := []
	var out := Image.create(1680, 630, false, Image.FORMAT_RGB8)
	if filming: c = Camera3D.new(); c.fov = 50; add_child(c)
	for i in 17:
		for s: float in [1.0, -1.0]:
			if filming and rows >= 3: break
			var at := Vector3(14 * s, 6.0, -112.0 + i * 12.0)
			var hit := p._ray(at, at + Vector3(20 * s, 0, 0))
			if hit.is_empty() or absf(hit.normal.y) > 0.3: continue
			var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
			keys([]); p.place(hit.position + n * 1.0 - Vector3.UP * 2.0, 0.0)
			main.cam.yaw = atan2(n.x, n.z); main.cam.snap(); keys(["fwd", "sprint"]); p.h = -n * 12.0; p.velocity = p.h + Vector3.UP * 4.0; p._go(Player.S.AIR)
			var over := false; var sum := 0.0; var was_up := Vector3.ZERO; var bits: Array[Image] = []; var after := 0
			for f in 150:
				await get_tree().process_frame
				var now: bool = p.state == Player.S.VAULT and p._path_flip
				if p.state == Player.S.VAULT and not p._path_flip and f < 149 and not over: vaults += 1; break
				if now or (over and after < 6):
					if now and not over: over = true
					if not now: after += 1
					var sk := rig.skel
					var up: Vector3 = (sk.to_global(sk.get_bone_global_pose(rig._bone("neck")).origin) - sk.to_global(sk.get_bone_global_pose(rig._bone("Hips")).origin)).normalized()
					if was_up != Vector3.ZERO: sum += rad_to_deg(was_up.signed_angle_to(up, n.cross(Vector3.UP)))
					was_up = up
					if filming and bits.size() < 8 and (bits.is_empty() or f % 4 == 0):
						var to: Vector3 = p.shown + Vector3.UP * 0.9
						c.global_position = to + n.cross(Vector3.UP) * 4.4 + n * 2.6 + Vector3.UP * 0.5; c.look_at(to); c.make_current()
						await RenderingServer.frame_post_draw
						var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var h := im.get_height()
						im = im.get_region(Rect2i((im.get_width() - h * 7 / 10) / 2, h * 15 / 100, h * 7 / 10, h * 7 / 10)); im.resize(210, 210, Image.INTERPOLATE_LANCZOS); bits.append(im)
				elif over: break
			if over: flips += 1; turned += int(absf(sum) > 300.0); most.append(roundi(sum))
			if filming and over:
				for k in bits.size(): out.blit_rect(bits[k], Rect2i(0, 0, 210, 210), Vector2i(k * 210, rows * 210))
				rows += 1; out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/eaves.jpg"), 0.92)
	keys([])
	check("flips over the roof edge", flips > 3 and turned == flips or filming, "%d of %d turned right over, degrees %s; %d plain ledges" % [turned, flips, most, vaults])
	print("RESULT  %d failed" % fails); get_tree().quit()
'''.replace('\n',nl)
open(R+'/wirecheck.gd','wb').write(s.encode('utf8'))
