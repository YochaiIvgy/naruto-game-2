import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
import os
FIX=[("		if not _ray(global_position + Vector3.UP * 1.2, Vector3(global_position.x, top.y + 0.9, global_position.z)).is_empty(): continue\n",
"""		if not _ray(global_position + Vector3.UP * 1.2, Vector3(global_position.x, top.y + 0.9, global_position.z)).is_empty(): continue
		var walled := false # a ledge behind a wall is the inside of a house
		for up: float in [0.4, 1.2]: walled = walled or not _ray(Vector3(global_position.x, top.y + up, global_position.z), top + Vector3.UP * up).is_empty()
		if walled: continue
""")]
ed('player.gd',FIX)
ed('chaintest.gd',[
("		var seen := p.target\n		await ticks(12)","		var seen := p.target\n		if seen.is_empty(): continue\n		await ticks(12)"),
("		if p.state != Player.S.HOP:\n			refused","		var over := 0\n		while p.state == Player.S.VAULT and over < 70: over += 1; await ticks(1) # over the edge first\n		if p.state != Player.S.HOP:\n			refused"),
("		if args.has(\"--off\"): await hop_offs(g); done(); return\n","		if args.has(\"--off\"): await hop_offs(g); done(); return\n		if args.has(\"--houses\"): await houses(); done(); return\n"),
("var off := p._hop_dir.cross(Vector3.UP) * 4.6 if row < 4 else Basis(Vector3.UP, main.cam.yaw) * Vector3(1.6, 0.4, 3.4)","var off := p._hop_dir.cross(Vector3.UP) * 4.6 if row < 4 else p._n * 3.6 + Basis(Vector3.UP, main.cam.yaw) * Vector3(0, 0.3, 1.6)"),
("## Running on the river, seen from close behind and from the side.\n",'''## Running and jumping at house walls all over town: he must never end up inside one.
func houses() -> void:
	var tried := 0; var inside := 0; var vaults := 0
	for i in 17:
		var z := -112.0 + i * 12.0
		for s: float in [1.0, -1.0]:
			var at := Vector3(14 * s, 6.0, z)
			var hit := p._ray(at, at + Vector3(20 * s, 0, 0))
			if hit.is_empty() or absf(hit.normal.y) > 0.3: continue
			var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
			for way in 2: # along the wall, then straight at it
				tried += 1
				keys([]); p.place(hit.position + n * (0.8 if way == 0 else 3.0) - Vector3.UP * (0.0 if way == 0 else 2.4), 0.0); p.log_states.clear()
				var dir: Vector3 = (n.cross(Vector3.UP) - n * 0.35).normalized() if way == 0 else -n
				main.cam.yaw = atan2(-dir.x, -dir.z); main.cam.snap()
				keys(["fwd", "sprint"]); p.h = dir * 15.0; p.velocity = p.h + Vector3.UP * 3.0; p._go(Player.S.AIR if way == 0 else Player.S.GROUND)
				await ticks(75)
				vaults += int(p.log_states.has("VAULT"))
				var c := p.global_position + Vector3.UP
				var shut := not p._ray(c, c + Vector3.UP * 12.0).is_empty()
				for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]: shut = shut and not p._ray(c, c + d * 14.0).is_empty()
				if shut: inside += 1; print("   stuck inside a house at ", p.global_position, " started ", hit.position, " way ", way)
	keys([])
	check("house walls are solid", inside == 0 and tried > 20, "%d walls tried, %d vaults, ended inside %d" % [tried, vaults, inside])


## Running on the river, seen from close behind and from the side.
'''),
])
if os.environ.get('NOFIX'):
    b=open(R+'/player.gd','rb').read().decode('utf8'); n=FIX[0][1].split('\n',1)[1]
    b=b.replace(n.replace('\n','\r\n'),''); open(R+'/player.gd','wb').write(b.encode('utf8'))
