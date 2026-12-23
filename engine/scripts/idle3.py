import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('poses.gd',[
('''	var above := skel.get_bone_global_pose(skel.get_bone_parent(hero._hips)).basis
	skel.set_bone_pose_position(hero._hips, skel.get_bone_pose_position(hero._hips) + above.inverse() * move)
	for n: String in _leg:
''','''	var over := 0.0 # he only comes up as far as his legs reach, so no foot is pulled along
	for n: String in _leg:
		var top := skel.get_bone_global_pose(_leg[n][0]).origin; var knee := skel.get_bone_global_pose(_leg[n][1]).origin; var foot := skel.get_bone_global_pose(_leg[n][2]).origin
		var most := (top.distance_to(knee) + knee.distance_to(foot)) * 0.985
		var side: Vector3 = (ends[n] - top - move) * Vector3(1, 0, 1)
		var high: float = top.y + move.y - ends[n].y - sqrt(maxf(most * most - side.length_squared(), 0.01))
		over += 0.012 * log(1.0 + exp(clampf(high / 0.012, -30.0, 30.0)))
	move.y -= over
	var above := skel.get_bone_global_pose(skel.get_bone_parent(hero._hips)).basis
	skel.set_bone_pose_position(hero._hips, skel.get_bone_pose_position(hero._hips) + above.inverse() * move)
	for n: String in _leg:
'''),
('		_reach(n, ends[n], tip)\n','''		var was := skel.get_bone_pose_rotation(_leg[n][2])
		_reach(n, ends[n], tip)
		if tip > 0.01: # the toes stay on the ground while the heel comes up
			var low := lerpf(g0, _floor, body) + 0.04 - skel.get_bone_global_pose(_leg[n][3]).origin.y
			if low > 0.0: skel.set_bone_pose_rotation(_leg[n][2], was); _reach(n, ends[n] + Vector3.UP * low, tip)
'''),
])
ed('loose.gd',[
('var _time := 0.0\n','var _time := 0.0\nvar swing := {}                # how far each kind hangs away from its own shape right now, in degrees\n'),
('	for n in chains.size():\n		var c := chains[n]\n		var base','	swing = {}\n	for n in chains.size():\n		var c := chains[n]\n		var base'),
('			skel.set_bone_pose_rotation(bones[i], (g.inverse() * aimed).normalized())\n','			skel.set_bone_pose_rotation(bones[i], (g.inverse() * aimed).normalized())\n			if i == 0: var kind := _kind(bones[0]); swing[kind] = maxf(swing.get(kind, 0.0), rad_to_deg(rest.angle_to(dir)))\n'),
])
s=open(R+'/clothfilm.gd',encoding='utf8').read()
i=s.index('			for i in rig.skel.get_bone_count():'); j=s.index('			if filming and f % 8',i)
s=s[:i]+'			for k: String in ["cloth", "hair"]: most[k + " " + what] = maxf(most.get(k + " " + what, 0.0), snappedf(rig.loose.swing.get(k, 0.0), 0.1))\n'+s[j:]
s=s.replace('''strip([row], "cloth_same")''','''strip([row], "cloth_same")
		for mi in rig.cloth.mat_on: for m in mi.mesh.get_surface_count(): mi.set_surface_override_material(m, null)
		rig.cloth = null; rig.cloth = preload("res://scripts/cloth.gd").new(rig)
		for k in 2: # big ones, in a sprint on land
			p.place(Vector3(14, 3.4, 60), 0); main.cam.yaw = PI; main.cam.snap(); keys(["fwd", "sprint"]); await ticks(90)
			var at: Vector3 = p.shown + Vector3.UP * 0.9; var v := Basis(Vector3.UP, p.facing)
			Engine.time_scale = 0.001; at += rig.global_position - p.shown; c.fov = 34; c.global_position = at + v * ([Vector3(2.4, 0.2, 0.5), Vector3(-1.0, 0.6, 2.3)][k]); c.look_at(at); c.make_current(); await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_jpg(ProjectSettings.globalize_path("res://../test_shots/cloth_big%d.jpg" % k), 0.93); Engine.time_scale = 1.0''')
s=s.replace('most.get("cloth still", 0.0) + 4.0','most.get("cloth still", 0.0) + 3.0')
open(R+'/clothfilm.gd','w',encoding='utf8',newline='\n').write(s)
ed('standfilm.gd',[('await ticks(6); check("moves off','await ticks(6); await get_tree().process_frame; await get_tree().process_frame; check("moves off'),
 ('for k in 2: if now[k].y - p.shown.y < 0.125 and (now[k] - was[k]).length() / dt > 0.4: print("slip t %.2f foot %d high %.3f speed %.2f calm %.2f" % [t, k, now[k].y - p.shown.y, (now[k] - was[k]).length() / dt, rig.calm])','for k in 2: if now[k].y - p.shown.y < 0.125 and ((now[k] - was[k]) * Vector3(1, 0, 1)).length() / dt > 0.4: print("slip t %.2f foot %d high %.3f speed %.2f calm %.2f" % [t, k, now[k].y - p.shown.y, ((now[k] - was[k]) * Vector3(1, 0, 1)).length() / dt, rig.calm])')])
