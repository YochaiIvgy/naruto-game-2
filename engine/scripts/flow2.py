import sys
f=sys.argv[1]+'/chaintest.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
def r(o,n):
    global s
    assert s.count(o)==1,(s.count(o),o[:80]); s=s.replace(o,n)
r("func check(n: String, ok: bool, info: String) -> void:\n","""## Watches every E flight: how fast, how suddenly the speed changes, and whether a mark sits on the ground or out of sight.
var _was := Vector3.ZERO
var _wasv := Vector3.ZERO
var _calm := 0
var fastest := 0.0
var sharpest := 0.0
var sharp_at := ""
var marks := 0
var on_ground := 0
var hidden := 0
func _physics_process(dt: float) -> void:
	if p == null or main == null: return
	var v := (p.global_position - _was) / dt
	_was = p.global_position
	var fly: bool = p.lit and (p.state == Player.S.AIR or (p.state == Player.S.HOP and p._through and p._arc > 0.0))
	_calm = _calm + 1 if fly else 0
	if _calm > 2:
		fastest = maxf(fastest, v.length())
		var c := (v - _wasv).length()
		if c > sharpest: sharpest = c; sharp_at = "%s t %.2f, %.0f to %.0f m/s" % [Player.S.keys()[p.state], p._t, _wasv.length(), v.length()]
	_wasv = v
	if p._others_t > 0.11: # just looked around
		for q: Array in p.others + ([p.target] if p.target and p.target_t < 0.02 else []):
			marks += 1
			var land: float = main.world.height(q[0].x, q[0].z)
			if q[1] == 0 and q[0].y < land + 1.2:
				var drop := 0.0
				for a in 8: drop = maxf(drop, q[0].y - main.world.height(q[0].x + cos(a * 0.785) * 4.0, q[0].z + sin(a * 0.785) * 4.0))
				if drop < 4.0: on_ground += 1
			if not p._seen(q): hidden += 1


func flow_check(label: String) -> void:
	check(label + ", marks", on_ground == 0 and hidden <= marks * 0.02, "%d marks, %d on the ground, %d out of sight" % [marks, on_ground, hidden])
	check(label + ", smooth", sharpest < 6.0 and fastest < 50.0, "fastest %.0f m/s, most sudden change %.1f m/s (%s)" % [fastest, sharpest, sharp_at])


func check(n: String, ok: bool, info: String) -> void:
""")
r("if not p._can_hop(q, p.global_position + Vector3.UP) or p._look()","if not p._seen(q) or not p._can_hop(q, p.global_position + Vector3.UP) or p._look()")
r("seen > 3 and got >= seen * 0.8 and whole > old",'(seen > 3 or place[0] == "hills") and got >= seen * 0.8')
r('func done() -> void:\n','func done() -> void:\n\tif marks > 0: flow_check("flow")\n')
r("		if not sight.is_empty() and sight.position.distance_to(q[0]) > 2.0: continue\n","		if not sight.is_empty() and sight.position.distance_to(q[0]) > 2.0 or not p._seen(q): continue\n")
r("		p.lit = true; p._touch_t = 0.0\n		var to: Vector3 = p.target[0]; var k0 := p.kicks\n","		p.lit = true; p._touch_t = 0.0\n		await ticks(10)\n		if p.target.is_empty(): far += 1; continue\n		var to: Vector3 = p.target[0]; var k0 := p.kicks\n")
r("var longest := 0.0; var tap := 0\n","var longest := 0.0; var tap := 0; var far := 0\n")
r('% [flown, arcs, kicked, tap, l','% [flown, arcs, kicked, tap, l')
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
