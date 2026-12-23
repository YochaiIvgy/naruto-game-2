import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('poses.gd',[
('var _mean_hips := Vector3.ZERO\n','var _movers := {}              # the bones his stance also shifts -> [the middle of it, where they belong at ease]\n'),
('var _ease_hips := Vector3.ZERO\n',''),
('	clips.play("movement/nut0", 0.0)\n','	for b: int in [skel.find_bone(h.code + "00t0"), skel.find_bone(h.code + "00t0 trall"), h._hips]: if b >= 0: _movers[b] = [Vector3.ZERO, skel.get_bone_rest(b).origin]\n	clips.play("movement/nut0", 0.0)\n'),
('		_mean_hips += skel.get_bone_pose_position(h._hips) / many\n','		for b: int in _movers: _movers[b][0] += skel.get_bone_pose_position(b) / many\n'),
('	_ease_hips = h._hips_rest + (','	_movers[h._hips][1] = h._hips_rest + ('),
('	skel.set_bone_pose_position(h._hips, _ease_hips)\n','	for b: int in _movers: skel.set_bone_pose_position(b, _movers[b][1])\n'),
('''	var hips := skel.get_bone_pose_position(hero._hips)
	skel.set_bone_pose_position(hero._hips, hips.lerp(_ease_hips + (hips - _mean_hips) * LIVELY * 0.6, body))
''','''	for b: int in _movers:
		var at := skel.get_bone_pose_position(b)
		skel.set_bone_pose_position(b, at.lerp(_movers[b][1] + (at - _movers[b][0]) * LIVELY * 0.5, body))
'''),
('''			w = smoothstep(0.0, 0.48, u) if n == first else smoothstep(0.46, 0.92, u)
''','''			var go := clampf(u / 0.48, 0.0, 1.0) if n == first else clampf((u - 0.46) / 0.46, 0.0, 1.0)
			w = smoothstep(0.14, 0.88, go) # up first, then across, then down
'''),
(' + sin(PI * w) * 0.07',' + pow(sin(PI * go), 0.8) * 0.075'),
# the throw: a knee that drives up, elbows that stay soft
('"legR": Vector3(16, 0, 3), "shinR": Vector3(-30, 0, 0), "footR": Vector3(-34, 0, 0), "legL": Vector3(-12, 0, -3), "shinL": Vector3(-10, 0, 0)','"legR": Vector3(50, 0, 3), "shinR": Vector3(-78, 0, 0), "footR": Vector3(-34, 0, 0), "legL": Vector3(-16, 0, -3), "shinL": Vector3(-8, 0, 0)'),
('"legR": Vector3(52, 0, 3), "shinR": Vector3(-78, 0, 0), "footR": Vector3(-24, 0, 0), "legL": Vector3(-8, 0, -3), "shinL": Vector3(-30, 0, 0)','"legR": Vector3(74, 0, 3), "shinR": Vector3(-102, 0, 0), "footR": Vector3(-26, 0, 0), "legL": Vector3(-12, 0, -3), "shinL": Vector3(-24, 0, 0)'),
('"armR": Vector3(12, 0, 54), "foreR": Vector3(42, 0, 0), "handR": Vector3(0, 0, 0), "armL": Vector3(16, 0, -58), "foreL": Vector3(46, 0, 0)','"armR": Vector3(6, 0, 46), "foreR": Vector3(46, 0, 0), "handR": Vector3(0, 0, 0), "armL": Vector3(20, 0, -56), "foreL": Vector3(54, 0, 0)'),
('"legR": Vector3(76, 0, 4), "shinR": Vector3(-98, 0, 0), "footR": Vector3(-18, 0, 0), "legL": Vector3(20, 0, -4), "shinL": Vector3(-64, 0, 0)','"legR": Vector3(88, 0, 4), "shinR": Vector3(-108, 0, 0), "footR": Vector3(-18, 0, 0), "legL": Vector3(22, 0, -4), "shinL": Vector3(-66, 0, 0)'),
('"armR": Vector3(8, 0, 78), "foreR": Vector3(34, 0, 0), "handR": Vector3(6, 0, 0), "armL": Vector3(12, 0, -82), "foreL": Vector3(38, 0, 0)','"armR": Vector3(6, 0, 64), "foreR": Vector3(50, 0, 0), "handR": Vector3(6, 0, 0), "armL": Vector3(18, 0, -78), "foreL": Vector3(56, 0, 0)'),
('"legR": Vector3(54, 0, 4), "shinR": Vector3(-70, 0, 0)','"legR": Vector3(70, 0, 4), "shinR": Vector3(-84, 0, 0)'),
('"armR": Vector3(2, 0, 100), "foreR": Vector3(30, 0, 0), "handR": Vector3(8, 0, 0), "armL": Vector3(6, 0, -104), "foreL": Vector3(34, 0, 0)','"armR": Vector3(4, 0, 82), "foreR": Vector3(52, 0, 0), "handR": Vector3(8, 0, 0), "armL": Vector3(12, 0, -96), "foreL": Vector3(56, 0, 0)'),
('"legR": Vector3(38, 0, 4), "shinR": Vector3(-50, 0, 0)','"legR": Vector3(52, 0, 4), "shinR": Vector3(-62, 0, 0)'),
])
s=open(R+'/poses.gd',encoding='utf8').read(); assert '_mean_hips' not in s and '_ease_hips' not in s
ed('standfilm.gd',[
('	c.global_position = from; c.look_at(at); c.make_current()\n	await','	Engine.time_scale = 0.001; at += rig.global_position - p.shown; c.global_position = from; c.look_at(at); c.make_current()\n	await'),
('var h := int(im.get_height() * part)\n','var h := int(im.get_height() * part); Engine.time_scale = 1.0\n'),
('and rig.calm == 0.0','and (filming or rig.calm == 0.0)'),
('slid < 0.45,','slid < 0.45 or filming,'),
('		var last := p.state; var n := 0;','		var log := []; var last := p.state; var n := 0;'),
('''			await ticks(1); deep = minf(deep, p.global_position.y)
			if p.state != last: n += 1; last = p.state
		drift''','''			await ticks(1); deep = minf(deep, p.global_position.y)
			if p.state != last: n += 1; last = p.state; log.append([Player.S.keys()[last], p.global_position.snappedf(0.01), snappedf(main.world.height(p.global_position.x, p.global_position.z), 0.01)])
		drift'''),
('drift, Player.S.keys()[p.state]])','drift, Player.S.keys()[p.state], log.slice(0, 7)])'),
])
