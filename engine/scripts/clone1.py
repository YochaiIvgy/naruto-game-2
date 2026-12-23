import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('rig.gd',[('var into_next := 0.0 ','''var hit_n := Vector3.BACK      # the wall he ran into, as he sees it: the way it pushes him
var hit_gap := 0.34
var brace := 0.0               # knees giving in: a hard touch, or loading for a throw
var lift_w := 0.0              # holds both hands up under somebody's feet
var lift_at := [Vector3.ZERO, Vector3.ZERO] # right, left
var into_next := 0.0 ''')])
ed('hero.gd',[
('		"perch": return "nut0"\n','		"perch", "wallhit": return "nut0"\n'),
('		"perch": return 0.08\n','		"perch": return 0.08\n		"wallhit": return 0.05\n'),
('	if state in ["idle", "move", "skid", "perch"]:\n		lift = INF','	if state in ["idle", "move", "skid", "perch", "wallhit"]:\n		lift = INF'),
('		"trunk": goal = Quaternion(Vector3.BACK, deg_to_rad(56.0 * side)); out = 0.39\n','''		"trunk": goal = Quaternion(Vector3.BACK, deg_to_rad(56.0 * side)); out = 0.39
		"wallhit": # feet on the wall, from whatever side it comes
			goal = Quaternion(Vector3.UP.cross(hit_n).normalized(), deg_to_rad(58.0))
			out = clampf((HIP_Y * 0.848 - hit_gap) / 0.848, -0.1, 0.55)
'''),
('(34.0 if state in ["hop", "swoop", "kick"] else 20.0)','(34.0 if state in ["hop", "swoop", "kick", "wallhit"] else 20.0)'),
])
ed('vary.gd',[
('				if before not in ["move", "skid", "dash", "trunk", "cling"]: _come_down(before)','				if before not in ["move", "skid", "dash", "trunk", "cling", "wallhit"] and s != "wallhit": _come_down(before)'),
('	var low: bool = clip and s in ["perch", "trunk"]\n','	var low: bool = clip and s in ["perch", "trunk", "wallhit"]\n	if clip and hero.brace > 0.01 and s in ["idle", "perch", "wallhit"]: v["m"].y -= 0.24 * hero.brace; v["c"].x -= 12.0 * hero.brace; v["h"].x += 10.0 * hero.brace\n	if s == "wallhit": hand = maxf(hand, smoothstep(0.0, 0.08, hero.state_t))\n	if hero.lift_w > 0.01: v["h"].x += 34.0 * hero.lift_w; v["c"].x += 10.0 * hero.lift_w\n'),
('	if _touch > 0.01 or hand > 0.01:\n','''	if hero.lift_w > 0.01:
		for k in 2:
			var n: String = ["R", "L"][k]
			if _id.has("hand" + n): _put("arm" + n, "fore" + n, "hand" + n, skel.global_transform.affine_inverse() * (hero.lift_at[k] as Vector3), hero.lift_w, 1.0)
	if _touch > 0.01 or hand > 0.01:
'''),
])
ed('sound.gd',[('	_s["thunk"] = ','	_s["poof"] = _noise(0.34, 800, 10.0, 0.9, 1500.0)\n	_s["thunk"] = ')])
ed('hud.gd',[('SPACE  jump, again in the air for a flip','SPACE  jump, again in the air for a flip, hold: a clone throws you up')])
ed('player.gd',[
('const STAMINA := 4.0\n','const STAMINA := 4.0\nconst CLIMB_UP := 11.8          # up a wall without sprinting. Sprinting he is as fast on a wall as on the ground\nconst LONG := 0.24              # Space held this long is a high jump: a clone throws him\nconst RIDE := 0.17              # time he stands on its hands\nconst THROW := 41.0\nconst THROW_GRAV := 38.0\n'),
# walls as fast as the ground
('			h = _run_dir * maxf(h.length(), 12.5)\n','			h = _run_dir * maxf(h.length(), SPRINT if _sprint else 12.5)\n'),
('	h = _run_dir * move_toward(h.length(), 15.5, 9.0 * dt)\n','	h = _run_dir * move_toward(h.length(), SPRINT if _sprint else 15.5, 9.0 * dt)\n'),
('move_toward(velocity.y, 11.8 if go_up else (-1.6 if stamina > 0.0 else -8.0), 60.0 * dt)','move_toward(velocity.y, (SPRINT if _sprint else CLIMB_UP) if go_up else (-1.6 if stamina > 0.0 else -8.0), 90.0 * dt)'),
('			_leave_wall(_n * 2.6, JUMP * 1.22, 0.26)\n','			_leave_wall(_n * 2.6, maxf(JUMP * 1.22, velocity.y * 1.12), 0.26)\n'),
('		var keep := maxf(h.length() * 0.92, 6.0)\n','		var keep := maxf(h.length() * 0.92, 6.0)\n		if state == S.CLIMB: keep = maxf(keep, velocity.y * 0.8)\n'),
# the hit
('func _start_climb(n: Vector3) -> void:\n	_n = Vector3(n.x, 0, n.z).normalized()\n','''## He runs into a wall in the air: he catches it with his feet and one hand and his knees give in. Only what is seen changes.
var _hit_t := 0.0              # how long that still shows
var _hit_n := Vector3.BACK
var _hug := 0.0                # still pressed against it
func _smack(n: Vector3, speed: float) -> void:
	_hit_n = (n * Vector3(1, 0, 1)).normalized()
	var hard := clampf((speed - 6.0) / 20.0, 0.0, 1.0)
	_hit_t = lerpf(0.12, 0.20, hard)
	rig.brace = 0.45 + 0.55 * hard
	sound.play("thunk", 1.1 - 0.2 * hard, -7.0 + 6.0 * hard)
	fx.dust(global_position + Vector3.UP * 0.65 - _hit_n * 0.3, 5 + int(8.0 * hard), 2.0 + 2.0 * hard, Color("d8c9ae"), _hit_n)
	cam.kick(-0.15 - 0.30 * hard)


func _feel_hit(rush: Vector3) -> void:
	_hug -= get_physics_process_delta_time()
	if not is_on_wall(): return
	var n := get_wall_normal()
	var into := -rush.dot((n * Vector3(1, 0, 1)).normalized())
	if absf(n.y) > 0.42 or into < 2.0: return
	if _hug <= 0.0 and _hit_t <= 0.0:
		if into < 6.0: return
		_smack(n, into)
	_hit_n = (n * Vector3(1, 0, 1)).normalized()
	_hug = 0.07


func _start_climb(n: Vector3) -> void:
	_n = Vector3(n.x, 0, n.z).normalized()
	if state in [S.AIR, S.DASH] and -h.dot(_n) > 6.0 and _hit_t <= 0.0 and _hug <= 0.0: _smack(_n, -h.dot(_n))
'''),
('	move_and_slide()\n	if is_on_floor() and not (_leaping and _t < 0.20 and velocity.y > 0.0): _land(); return','	var rush := velocity\n	move_and_slide()\n	_feel_hit(rush)\n	if is_on_floor() and not (_leaping and _t < 0.20 and velocity.y > 0.0): _land(); return'),
# the throw
('	_leaping = false\n	log_states[S.keys()[s]] = true\n','	_leaping = false; _long = false; _thrown = false; _ride = -1.0\n	log_states[S.keys()[s]] = true\n'),
('	_peak = global_position.y\n	_go(S.AIR)\n	sound.play("jump")\n','	_peak = global_position.y\n	_go(S.AIR); _long = true\n	sound.play("jump")\n'),
('func _air(dt: float) -> void:\n	var g := GRAV_DOWN\n','''## Space held down: a shadow clone appears under his feet, he crouches on its hands and it throws him up.
var _long := false             # this jump came from Space and Space is still down
var _ride := -1.0              # time on the clone's hands, below 0: not on them
var _thrown := false
var _ride_v := 0.0
var twin: Hero
var _twin_t := -1.0            # time since the clone appeared, below 0: there is none
var _twin_at := Vector3.ZERO
var _twin_v := Vector3.ZERO

func _call_clone() -> void:
	var up := global_position + Vector3.UP * 1.5
	_long = false
	if not _ray(up, up + Vector3.UP * 4.0, 1).is_empty(): return # no room above
	_ride = 0.0; _ride_v = velocity.y
	_twin_t = 0.0; _twin_at = global_position - Vector3.UP * 1.25
	if twin.code != rig.code: _make_twin()
	twin.vary._down_t = 9.0
	sound.play("poof")
	_smoke(_twin_at + Vector3.UP * 0.8, 16)


func _smoke(at: Vector3, amount: int) -> void:
	for i in amount:
		var o := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
		fx.puff(at + o * Vector3(0.35, 0.7, 0.35), o * randf_range(0.6, 2.2), randf_range(0.16, 0.34), randf_range(0.30, 0.55), Color(0.93, 0.94, 0.97))


func _on_hands(dt: float) -> void:
	_ride += dt
	var u := clampf(_ride / RIDE, 0.0, 1.0)
	velocity = Vector3(h.x, lerpf(_ride_v, 2.0, smoothstep(0.0, 0.5, u)), h.z)
	if u >= 1.0:
		_ride = -1.0; _thrown = true; _double = true
		velocity.y = THROW
		_twin_v = Vector3(h.x, 1.0, h.z)
		rig.pair = 0.0; rig.load_up = 1.0; rig.fresh_leap()
		sound.play("leap", 0.85, 1.0); cam.kick(0.9)
		var c := global_position
		fx.ring(c, 2.4, 0.4, Color(1, 0.9, 0.7, 0.9), Vector3.UP)
		for i in 12: fx.ember(c, Vector3(randf_range(-4, 4), randf_range(-3, 4), randf_range(-4, 4)), 0.04, 0.45)


func _make_twin() -> void:
	if twin: twin.queue_free()
	twin = Hero.new(); twin.code = rig.code; twin.top_level = true
	add_child(twin); twin.animate(0.0); twin.hide()


## Where the clone is and what it does: crouched under his feet, arms up, follows the throw through and is gone in smoke.
func _show_twin(dt: float) -> void:
	if _twin_t < 0.0: return
	_twin_t += dt
	var after := _twin_t - RIDE
	var u := clampf(_twin_t / RIDE, 0.0, 1.0)
	var push := smoothstep(0.45, 1.0, u)
	if _ride >= 0.0: _twin_at = shown - Vector3.UP * lerpf(1.22, 1.74, push)
	else:
		_twin_v += Vector3.DOWN * 16.0 * dt
		_twin_at += _twin_v * dt
	twin.visible = true
	twin.global_position = _twin_at; twin.rotation = Vector3(0, facing, 0)
	twin.speed = 0.0; twin.set_state("idle", 0.01)
	twin.brace = (0.55 + 0.45 * sin(PI * minf(u * 1.4, 1.0))) * (1.0 - push) + 0.35 * smoothstep(0.03, 0.15, after)
	twin.lift_w = smoothstep(0.0, 0.03, _twin_t) * (1.0 - 0.7 * smoothstep(0.10, 0.28, after))
	for k in 2:
		var sole: Vector3 = rig.socket(["footR", "footL"][k]) - Vector3.UP * 0.17
		twin.lift_at[k] = sole if _ride >= 0.0 else _twin_at + Vector3.UP * 1.95 + Basis(Vector3.UP, facing) * Vector3(0.16 * (1.0 if k == 0 else -1.0), 0, -0.06)
	twin.animate(dt)
	if after > 0.32:
		_smoke(_twin_at + Vector3.UP * 0.9, 18); sound.play("poof", 1.25, -5.0)
		_twin_t = -1.0; twin.hide()


func _air(dt: float) -> void:
	if _long:
		if not Input.is_action_pressed("jump") or _flip > 0.0 or locked: _long = false
		elif _t > LONG: _call_clone()
	if _ride >= 0.0:
		_on_hands(dt); move_and_slide()
		if is_on_ceiling(): _ride = -1.0
		_peak = maxf(_peak, global_position.y); return
	var g := GRAV_DOWN
'''),
('	if _leaping: g = LEAP_GRAV if','	if _thrown and velocity.y > 0.0 and _flip <= 0.0: g = THROW_GRAV if velocity.y > 5.0 else 24.0\n	if _leaping: g = LEAP_GRAV if'),
('	collision_mask = 3\n	choose_character("2nrt")\n','	collision_mask = 3\n	choose_character("2nrt")\n	_make_twin()\n'),
# what is shown
('			if _still_running() and sp > 0.7:','			if _ride >= 0.0: rig.set_state("perch", 0.05)\n			elif _hug > 0.0 or _hit_t > 0.0: rig.set_state("wallhit", 0.04)\n			elif _thrown and _flip <= 0.0 and velocity.y > -16.0: rig.set_state("leap", 0.05)\n			elif _still_running() and sp > 0.7:'),
('		S.CLIMB: rig.set_state("climb" if','		S.CLIMB: rig.set_state("wallhit" if _hit_t > 0.0 else "climb" if'),
('	rig.over_edge = state == S.VAULT\n','''	rig.over_edge = state == S.VAULT
	_hit_t -= dt
	if _ride >= 0.0: var u := _ride / RIDE; rig.brace = sin(PI * clampf(u * 0.9 + 0.1, 0.0, 1.0))
	elif _hit_t > 0.0 or _hug > 0.0: rig.brace = lerpf(rig.brace, 0.35, 1.0 - exp(-dt * 9.0))
	else: rig.brace = lerpf(rig.brace, 0.0, 1.0 - exp(-dt * 14.0))
	rig.hit_n = Basis(Vector3.UP, facing + _lag).inverse() * _hit_n
'''),
('	rig.animate(dt)\n	var fast','	rig.animate(dt)\n	_show_twin(dt)\n	var fast'),
])
ed('main.gd',[('	elif args.has("--hillfilm"):\n','	elif args.has("--movefilm"):\n		var t: Node = load("res://scripts/movefilm.gd").new(); t.main = self; add_child(t)\n	elif args.has("--hillfilm"):\n')])
