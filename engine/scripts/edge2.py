import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n,c in reps:
        assert s.count(o)==c,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('camera_rig.gd',[(", -1.25, 0.75)",", -1.25, 1.0)",2)])
ed('chaintest.gd',[
(", -1.2, 0.74)",", -1.2, 0.98)",3),
("			if not p._can_hop(q, p.global_position + Vector3.UP): continue\n			seen += 1\n","			if not p._can_hop(q, p.global_position + Vector3.UP) or p._look().angle_to(q[0] + Vector3.UP * (0.6 if q[1] != 1 else -0.6) - main.cam.cam.global_position) > 0.06: continue\n			seen += 1\n",1),
])
ed('looktest.gd',[
("		await get_tree().create_timer(2.6).timeout\n","		await get_tree().create_timer(2.6).timeout\n		if args.has(\"--dots\"): _dots(p)\n		if args.has(\"--dots\"): await get_tree().create_timer(0.3).timeout\n",1),
("func _ms(vp: RID)","""func _dots(p: Player) -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1, 0.2, 1); m.disable_fog = true
	var b := SphereMesh.new(); b.radius = 0.22; b.height = 0.44; b.material = m
	for q: Array in p.edges.near(p.global_position, 56.0) + main.world.perches_near(p.global_position, 56.0):
		var s := MeshInstance3D.new(); s.mesh = b; s.position = q[0] + Vector3.UP * 0.2; add_child(s)


func _ms(vp: RID)""",1),
])
