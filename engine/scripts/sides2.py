import sys
R=sys.argv[1]; f=R+'/player.gd'
b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
i=s.index('func _beside(q: Array, air: bool) -> Array:'); j=s.index('\n\n\n',i)
new='''func _beside(q: Array, air: bool) -> Array:
	var got := _wall_under(q, air)
	return got if got[1] is int else []


## The wall spot itself, or what speaks against it.
func _wall_under(q: Array, air: bool) -> Array:
	if q[1] != World.P.TOP or q.size() < 5: return ["", "flat top"]
	var n: Vector3 = (q[4] as Vector3) * Vector3(1, 0, 1)
	var to: Vector3 = q[0] - global_position
	var flat := to * Vector3(1, 0, 1)
	if n.length() < 0.5: return ["", "no side"]
	if flat.length() < 6.0 or -to.y > flat.length() * 0.45: return ["", "from above"]
	n = n.normalized()
	if absf(flat.normalized().dot(n)) > 0.85: return ["", "head on"]
	if _launch_dir().dot(n) < -0.30: return ["", "wants over it"]
	var hit := {}
	for down: float in [0.95, 1.35]: # under a roof the wall stands further in
		var at: Vector3 = q[0] - Vector3.UP * down
		hit = _ray(at + n * 1.3, at - n * 0.9, 1)
		if hit and absf(hit.normal.y) < 0.35 and hit.normal.dot(n) > 0.75: break
		hit = {}
	if hit.is_empty(): return ["", "no wall there"]
	n = (hit.normal * Vector3(1, 0, 1)).normalized()
	var at: Vector3 = hit.position
	if not _ray(at + n * 1.0, at + n * 1.0 - Vector3.UP * 1.7).is_empty(): return ["", "something below"]
	if _ray(at + n * 0.9 - Vector3.UP * 0.6, at - n * 0.4 - Vector3.UP * 0.6, 1).is_empty(): return ["", "wall too low"]
	if _throw(at + n * 0.42 - Vector3.UP * 0.5, air).is_empty(): return ["", "no way there"]
	return [at, World.P.TRUNK, 0.0, 1, n, true]


func _why_not(q: Array) -> String:
	var got := _wall_under(q, true)
	return "good" if got[1] is int else got[1]'''
s=s[:i]+new+s[j:]
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
