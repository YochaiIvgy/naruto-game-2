import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('fx.gd',[
('const GOLD := Color("ffc25a")\n','const GOLD := Color("ffc25a")\nconst CHAKRA := Color(0.36, 0.74, 1.0, 0.95)\n'),
('	ring(p + up * 0.04, 0.75, 0.42, Color(1.0, 0.76, 0.36, 0.95), up)\n','	ring(p + up * 0.04, 0.75, 0.42, CHAKRA, up)\n'),
('randf_range(-1, 1)) * 1.2, randf_range(0.02, 0.045), randf_range(0.3, 0.7))\n','''randf_range(-1, 1)) * 1.2, randf_range(0.02, 0.045), randf_range(0.3, 0.7), CHAKRA)


## What holds him on a wall: small flames licking up around his soles, and now and then a ring running out over the wall.
func hold_foot(p: Vector3, up: Vector3, pulse: bool) -> void:
	var a := up.cross(Vector3.UP if absf(up.y) < 0.8 else Vector3.RIGHT).normalized().rotated(up, randf() * TAU)
	ember(p + a * randf_range(0.07, 0.15) + up * 0.02, up * randf_range(0.35, 0.9) + a * 0.15, randf_range(0.022, 0.042), randf_range(0.30, 0.55), CHAKRA)
	if pulse: ring(p + up * 0.03, 0.42, 0.9, Color(CHAKRA, 0.7), up)
'''),
])
ed('rig.gd',[('		"idle":\n			var br := sin(idle_t * 1.9)','		"idle", "wallstand":\n			var br := sin(idle_t * 1.9)'),('		"cling":\n','		"cling", "wallhit":\n')])
ed('hero.gd',[
('		"perch", "wallhit": return "nut0"\n','		"perch", "wallhit", "wallstand": return "nut0"\n'),
('		"wallhit": return 0.05\n','		"wallhit": return 0.05\n		"wallstand": return 0.26\n'),
('"skid", "perch", "wallhit"]:\n		lift = INF','"skid", "perch", "wallhit", "wallstand"]:\n		lift = INF'),
('		"kick":\n			goal = Quaternion.from_euler','''		"wallstand": # simply stands, only that the wall is his floor
			goal = Quaternion(Vector3.UP.cross(hit_n).normalized(), WALL_TIP)
			out = clampf(HIP_Y - hit_gap / sin(WALL_TIP), -0.1, 0.65)
		"kick":
			goal = Quaternion.from_euler'''),
('const STRIKE_L := ','const WALL_TIP := 1.50 # nearly straight out from the wall\nconst STRIKE_L := '),
])
ed('vary.gd',[
('	"idle": [IDLE, 1.0, 2.4, Vector2(2.2, 5.0), true, 1.0],','	"idle": [IDLE, 1.0, 2.4, Vector2(2.2, 5.0), true, 1.0], "wallstand": [IDLE, 0.8, 2.4, Vector2(2.2, 5.0), true, 0.9],'),
('"cling", "wallhit"] and s != "wallhit": _come_down','"cling", "wallhit", "wallrun", "climb", "wallstand"] and s not in ["wallhit", "wallstand"]: _come_down'),
('	elif s in ["idle", "perch", "trunk"] and not off:','	elif s in ["idle", "wallstand", "perch", "trunk"] and not off:'),
('			elif clip and s in ["idle", "perch"]:','			elif clip and s in ["idle", "wallstand", "perch"]:'),
])
ed('player.gd',[
('	_leaping = false; _long = false;','	_leaping = false; _stands = false; _tired = false; _long = false;'),
# running along: letting go of the keys, turning back or running out of breath ends in standing there
('	if hit.is_empty() or stamina <= 0.0 or _t > 3.0 or _wish.dot(_n) > 0.75:\n','	if not hit.is_empty() and (_wish.length() < 0.2 or stamina <= 0.0 or _wish.dot(_run_dir) < -0.5):\n		_stop_on_wall(); return\n	if hit.is_empty() or _wish.dot(_n) > 0.75:\n'),
('''	if _wish.dot(_n) > 0.5 or stamina < -1.2:
		_wall_cd = 0.3;''','''	if _wish.dot(_n) > 0.5:
		_wall_cd = 0.3;'''),
('	var feet := global_position + Vector3.UP * 0.25\n','''	if stamina <= 0.0: _tired = true
	elif stamina > STAMINA * 0.6: _tired = false
	if _wish.length() < 0.2 or _tired or _stands and into < 0.25 and _slide.length() > 5.0 and _wish.dot(_slide) < 0.0:
		_hold_on(dt); return
	_stands = false
	var along := _wish + _n * into
	if into < 0.25 and along.length() > 0.3 and _t > 0.12: # sideways he runs
		_run_dir = along.normalized()
		rig.side = 1.0 if _n.dot(_run_dir.cross(Vector3.UP)) < 0.0 else -1.0
		h = _run_dir * maxf(h.dot(_run_dir), RUN); velocity.y = clampf(velocity.y, 1.5, 6.0)
		_go(S.WALLRUN); return
	var feet := global_position + Vector3.UP * 0.25
'''),
('func _leave_wall(push: Vector3','''## Nothing pressed on a wall: he comes to a stop and stands there, held by his feet, for as long as he likes.
var _stands := false
var _tired := false            # out of breath: stands until he has it back
var _slide := Vector3.ZERO     # what is left of his run
var _faces := Vector3.ZERO     # the way he ran along the wall, zero: up
var _flame := 0.0
var _pulse := 0.0

func _stop_on_wall() -> void:
	var was := h + Vector3.UP * velocity.y
	var dir := _run_dir
	_go(S.CLIMB)
	_stands = true; _slide = was; _faces = dir


func _hold_on(dt: float) -> void:
	if not _stands:
		_stands = true; _faces = Vector3.ZERO
		_slide = velocity - _n * velocity.dot(_n)
	stamina = minf(STAMINA, stamina + dt * 4.0)
	_slide *= exp(-dt * 8.0)
	if _slide.length() < 0.25: _slide = Vector3.ZERO
	var o := global_position + Vector3.UP * 0.9
	var next := o + _slide * 0.06 + _slide.normalized() * 0.35
	if _slide and _ray(next, next - _n * 1.3).is_empty(): _slide = Vector3.ZERO # not past the end of the wall
	var hit := _ray(o, o - _n * 1.4)
	if hit.is_empty(): hit = _ray(o - Vector3.UP * 0.55, o - Vector3.UP * 0.55 - _n * 1.4)
	if hit.is_empty(): # the wall is gone
		velocity = _slide; h = _slide * Vector3(1, 0, 1); _wall_cd = 0.15; _peak = global_position.y; _go(S.AIR); return
	_n = _n.slerp(Vector3(hit.normal.x, 0, hit.normal.z).normalized(), 0.3).normalized()
	if _faces: _faces = (_faces - _n * _faces.dot(_n)).normalized()
	var gap: float = (o - hit.position).dot(_n)
	rig.hit_gap = lerpf(rig.hit_gap, gap, 1.0 - exp(-dt * 14.0))
	h = _slide * Vector3(1, 0, 1)
	velocity = _slide - _n * clampf((gap - 0.40) * 12.0, -4.0, 8.0)
	move_and_slide()


## Chakra under his soles while he stands on a wall.
func _wall_flames(dt: float) -> void:
	_flame += dt; _pulse += dt
	if _flame < 0.035: return
	_flame = 0.0
	var ring := _pulse > 0.8
	if ring: _pulse = 0.0
	for k: String in ["footR", "footL"]:
		var at: Vector3 = rig.socket(k)
		fx.hold_foot(at - _n * maxf((at - shown).dot(_n) + rig.hit_gap, 0.0), _n, ring)


func _leave_wall(push: Vector3'''),
('func _smack(n: Vector3, speed: float) -> void:\n','func _smack(n: Vector3, speed: float) -> void:\n	rig.hit_gap = 0.34\n'),
('		S.CLIMB: want = atan2(_n.x, _n.z)\n','		S.CLIMB: want = atan2(-_faces.x, -_faces.z) if _stands and _faces else atan2(_n.x, _n.z)\n'),
('"climb" if velocity.y > 1.0 else "cling", 0.10)','("climb" if _faces == Vector3.ZERO else "wallrun") if _stands and _slide.length() > 7.0 else "wallstand" if _stands else "climb", 0.10)\n'),
('	rig.speed = sp if state != S.CLIMB else velocity.y + 5.0\n','	rig.speed = sp if state != S.CLIMB else _slide.length() if _stands else velocity.y + 5.0\n'),
('	rig.hit_n = Basis(Vector3.UP, facing + _lag).inverse() * _hit_n\n','	rig.hit_n = Basis(Vector3.UP, facing + _lag).inverse() * (_n if _stands else _hit_n)\n'),
('	rig.animate(dt)\n	_show_twin(dt)\n','	rig.animate(dt)\n	_show_twin(dt)\n	if _stands: _wall_flames(dt)\n'),
('	if absf(to.x) > 115.0: to = Vector2.ZERO','''	if _stands: # the same, seen from somebody who stands on the wall
		var ahead: Vector3 = target[0] - shown if target else Basis(Vector3.UP, cam.yaw) * Basis(Vector3.RIGHT, cam.pitch) * Vector3.FORWARD
		var mine := Basis(Vector3.UP, facing + _lag)
		var own: Vector3 = (mine * Basis(Quaternion(Vector3.UP, mine.inverse() * _n))).inverse() * ahead.normalized()
		to = Vector2(rad_to_deg(atan2(-own.x, -own.z)), rad_to_deg(asin(clampf(own.y, -1.0, 1.0))))
	if absf(to.x) > 115.0: to = Vector2.ZERO'''),
# the clone holds the soles themselves
('	if _ride >= 0.0: _twin_at = shown - Vector3.UP * lerpf(1.22, 1.74, push)\n','	if _ride >= 0.0: _twin_at = Vector3(shown.x, minf(rig.socket("footR").y, rig.socket("footL").y) - 0.10 - lerpf(1.16, 1.60, push), shown.z)\n'),
])
