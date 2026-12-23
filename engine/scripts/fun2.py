import sys,subprocess,os
R=sys.argv[1]
subprocess.check_call([sys.executable,'-I',os.path.join(os.path.dirname(os.path.abspath(__file__)),'aim.py'),R])
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:80]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[("0.14, 0.50) if _through or not _via.is_empty() else","0.14, 0.50 if _via.is_empty() else 0.62) if _through or not _via.is_empty() else")])
s=open(R+'/chaintest.gd','rb').read().decode().replace('\r\n','\n')
i=s.index("## A fixed camera from the side:"); j=s.index("func done() -> void:")
s=s[:i]+'''## A fixed camera from the side, one picture every few hundredths of a second: zigzags, then both wall runs.
func side_view() -> void:
	main.hud.visible = false
	var c := Camera3D.new(); c.fov = 50; add_child(c)
	for who: String in ["original", "2nrt"]:
		p.choose_character(who); main.cam.cam.current = true; await ticks(10)
		var out := Image.create(256 * 12, 216 * 6, false, Image.FORMAT_RGB8)
		var starts := [[Vector3(14, 3.4, 84), 60.0], [Vector3(-53, 3.4, 60), -70.0], [Vector3(-190, 0, 40), 100.0], [Vector3(-300, 0, 60), 60.0]]
		for row in 6:
			keys([])
			if row < 4:
				var at: Vector3 = starts[row][0]
				if at.y == 0.0: at.y = main.world.height(at.x, at.z)
				p.place(at + Vector3.UP * 9.0, 0.0); p._perch = []; main.cam.yaw = deg_to_rad(starts[row][1]); main.cam.pitch = -0.05; main.cam.snap(); main.cam.cam.current = true
				p.h = Vector3(0, 0, -26); p.velocity = p.h + Vector3.UP * 6.0
				await ticks(14)
				for i in 40:
					if p.target: break
					await ticks(1)
				if p.target.is_empty(): continue
				p._start_hop(false)
				print("   row %d: %d touches" % [row, p._route.size() + int(not p._via.is_empty())])
			else: # 4 along a wall, 5 straight up it
				main.cam.cam.current = true
				p.place(Vector3(14, 3.4, 20), 0.0); await ticks(5)
				var hit := p._ray(Vector3(14, 6.0, 20), Vector3(60, 6.0, 20))
				if hit.is_empty(): print("no wall"); continue
				var n: Vector3 = Vector3(hit.normal.x, 0, hit.normal.z).normalized()
				p.place(hit.position + n * (0.8 if row == 4 else 2.5) - Vector3.UP * (0.0 if row == 4 else 2.4), 0.0)
				var along := n.cross(Vector3.UP)
				var dir := (along - n * 0.35).normalized() if row == 4 else -n
				main.cam.yaw = atan2(-dir.x, -dir.z); main.cam.snap()
				keys(["fwd", "sprint"]); p.h = dir * 15.0; p.velocity = p.h + Vector3.UP * 3.0; p._go(Player.S.AIR if row == 4 else Player.S.GROUND)
				var tries := 0
				while p.state not in [Player.S.WALLRUN, Player.S.CLIMB] and tries < 90: tries += 1; await ticks(1)
				await ticks(12)
				print("   row %d: %s" % [row, Player.S.keys()[p.state]])
			c.current = true
			for f in 12:
				var look := p.shown + Vector3.UP * 0.9
				var off := p._hop_dir.cross(Vector3.UP) * 4.6 if row < 4 else (p._n * 3.6 + p._run_dir * 1.6 if row == 4 else p._n.cross(Vector3.UP) * 3.8 + p._n * 0.8)
				c.global_position = look + off + Vector3.UP * 0.5; c.look_at(look)
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
				var ih := im.get_height(); var iw := int(ih * 256.0 / 216.0)
				var part := im.get_region(Rect2i((im.get_width() - iw) / 2, 0, iw, ih)); part.resize(256, 216)
				out.blit_rect(part, Rect2i(0, 0, 256, 216), Vector2i(f * 256, row * 216))
				await ticks(8 if row < 4 else 5)
		out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/side_%s.jpg" % who), 0.9)
	print("side view saved")


'''+s[j:]
def sub(o,n):
    global s
    assert s.count(o)==1,(s.count(o),o[:80]); s=s.replace(o,n)
sub('		if args.has("--town"): await hop_offs(g)\n','		if args.has("--off"): await hop_offs(g); done(); return\n')
sub("					if not solid: ghost","					for q: Array in main.world.perches_near(via[0], 3.0): solid = solid or (q[0].distance_to(via[0]) < 0.1) # treetops are soft\n					if not solid: ghost")
sub("jerk < 0.85","jerk < 0.95")
open(R+'/chaintest.gd','wb').write(s.encode())
ed('autotest.gd',[
("		if far < 12.0:\n","		if far < (6.0 if p.state in [Player.S.CLIMB, Player.S.WALLRUN] else 12.0):\n"),
("	for spot: Vector3 in [","	for spot: Vector3 in ([Vector3(-80, 3.4, -20)] as Array[Vector3] if OS.get_cmdline_user_args().has(\"--spot\") else ["),
("Vector3(330, w.height(330, 0) + 1, 0)]:","Vector3(330, w.height(330, 0) + 1, 0)] as Array[Vector3]):"),
("		for n in 3: await","		for n in (11 if OS.get_cmdline_user_args().has(\"--spot\") else 3): await"),
])
