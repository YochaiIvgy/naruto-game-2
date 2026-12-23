import sys
f=sys.argv[1]+'/looktest.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
i=s.index("	for i in 4:\n		var at: Vector3 = VIEWS[i][0]"); j=s.index('		await RenderingServer.frame_post_draw\n		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(1600, 900)')
s=s[:i]+"""	for i in 4: # a house from below, the forest, then in the middle of an E leap over the town and over the forest
		var at: Vector3 = [Vector3(14, 3.4, 60), VIEWS[2][0], Vector3(14, 22, 70), Vector3(-190, 0, 40)][i]; at.y = maxf(at.y, main.world.height(at.x, at.z) + (26.0 if i == 3 else 0.0))
		var yaw: float = [-0.55, 0.0, 0.0, PI * 0.5][i]
		p.place(at, yaw); main.cam.yaw = yaw; main.cam.pitch = [0.34, 0.12, -0.22, -0.22][i]; main.cam.snap(); p.lit = false
		p.locked = i > 1
		if i > 1: # let him feel the place out first
			for k in 200: p.place(at, yaw); await get_tree().physics_frame
			p.lit = true; p.locked = false; p.h = Vector3(-sin(yaw), 0, -cos(yaw)) * 26.0; p.velocity = p.h + Vector3.UP * 14.0; p._leaping = true
			for k in 45: await get_tree().physics_frame
		else: await get_tree().create_timer(3.0).timeout
"""+s[j:]
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
