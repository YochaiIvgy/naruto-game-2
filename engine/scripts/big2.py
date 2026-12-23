import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("	_seek_t = 0.04\n","	_seek_t = 0.05 if _leaping else 0.04\n"),
("	for q: Array in world.perches_near(eye, _range() + 6.0) + edges.near(eye, _range()):\n","""	var arc := _in_flow() and state in [S.AIR, S.HOP] # what his arc can never come down on is not worth a look
	var fly := velocity if state == S.HOP else Vector3(h.x, velocity.y, h.z)
	var run := Vector2(fly.x, fly.z)
	var pace := run.length()
	for q: Array in _spots(eye, _range() + 6.0, ray):
		if arc:
			var to: Vector3 = q[0] - global_position
			var gone := Vector2(to.x, to.z)
			if gone.dot(run) <= 0.0 or pace < 8.0: continue
			var time := gone.length() / pace
			var g := 2.0 * (fly.y * time - to.y) / maxf(time * time, 0.001)
			if g < 11.0 or g > 170.0: continue
"""),
("		if away > 3000.0 and q.size() > 5 and posmod(int(q[0].x) + int(q[0].z), 3) and not is_same(q, target): continue # far edges: one in three is plenty\n",""),
("## On the way to a spot, the next one is looked for from where he will land.\n","""## The spots in the patches in front of him. Far away one in three is plenty.
func _spots(p: Vector3, reach: float, look: Vector3) -> Array:
	var out := []
	var side := World.CELL
	var way := Vector2(look.x, look.z).normalized()
	for x in range(floori((p.x - reach) / side), floori((p.x + reach) / side) + 1):
		for z in range(floori((p.z - reach) / side), floori((p.z + reach) / side) + 1):
			var to := Vector2((x + 0.5) * side - p.x, (z + 0.5) * side - p.z)
			var l := to.length()
			if l > reach + side * 0.71 or (l > side * 1.3 and to.dot(way) < (l * 0.3 if l > side * 2.5 else 0.0)): continue
			var k := Vector2i(x, z)
			for from: Dictionary in [world.perches, edges.found, world.extras]:
				var here: Array = from.get(k, [])
				if l < side * 2.2: out.append_array(here)
				else:
					for i in range(0, here.size(), 3): out.append(here[i])
	if target and not is_same(target, _aimed): out.append(target)
	return out


## On the way to a spot, the next one is looked for from where he will land.
"""),
])
b=open(R+'/world.gd','rb').read(); nl=b'\r\n' if b'\r\n' in b else b'\n'
o=b"const SIZE := 1200.0"+nl; assert b.count(o)==1 and b"const CELL" not in b
open(R+'/world.gd','wb').write(b.replace(o,o+b"const CELL := 24.0               # patches the landing spots are kept in"+nl))
ed('chaintest.gd',[
("seek_top = maxi(seek_top, p.seek_us)\n","seek_top = maxi(seek_top, p.seek_us); seek_slow += int(p.seek_us > 6000)\n"),
("var seek_top := 0\n","var seek_top := 0\nvar seek_slow := 0\n"),
("%.1f at worst\" % [","%.1f at worst, over 6 ms %d of %d times\" % ["),
("seek_top / 1000.0])","seek_top / 1000.0, seek_slow, seek_n])"),
])
