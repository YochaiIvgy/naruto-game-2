import sys,re
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('hero.gd',[
('var vary: Vary\n','var vary: Vary\nconst Poses := preload("res://scripts/poses.gd")\nvar poses: Poses               # standing at ease and the flight after the throw\nvar calm := 0.0                # 0 his wide stance, 1 standing at ease\nvar soar := false              # thrown up by the clone\nvar wind := false              # crouched on its hands\nvar _soar_w := 0.0\nconst CALM_AFTER := 2.2        # seconds in the wide stance before he stands up\n'),
('	vary = Vary.new(self)\n','	vary = Vary.new(self)\n	if _clips and _clips.has_animation("movement/nut0") and vary.ready(): poses = Poses.new(self)\n'),
('	loose.begin()\n	vary.undo()\n','	loose.begin()\n	vary.undo()\n	if state == "wallstand": calm = 1.0\n	elif state == "idle" and state_t > CALM_AFTER and _land <= 0.0 and brace < 0.01 and lift_w < 0.01: calm = minf(1.0, calm + dt / 1.25)\n	else: calm = 0.0\n	_soar_w = lerpf(_soar_w, 1.0 if soar or wind else 0.0, 1.0 - exp(-dt * (24.0 if wind else 14.0)))\n'),
('	if clip == "run1": rate = clampf(speed / 8.0, 0.55, 1.6)\n','	if clip == "run1": rate = clampf(speed / 8.0, 0.55, 1.6)\n	if clip == "nut0": rate = lerpf(1.0, 0.62, calm)\n'),
('	if state == "wallstand": skel.reset_bone_poses(); _coded_bones() # not his fighting stance: straight legs, arms hanging\n','	if poses and calm > 0.0: poses.stand(calm)\n	if poses and _soar_w > 0.01 and (wind and state == "perch" or state in ["leap", "fall", "dive", "jump"]): poses.soar(dt, vy, wind, _soar_w)\n'),
('			goal = Quaternion(Vector3.BACK, clampf(turn * 0.11, -0.38, 0.38)) * goal # leans','			if _soar_w > 0.01: goal = goal.slerp(Quaternion(Vector3.RIGHT, deg_to_rad(-5.0 - 13.0 * clampf(Vector2(world_vel.x, world_vel.z).length() / 16.0, 0.0, 1.0) * (1.0 - smoothstep(4.0, 26.0, -vy)))), _soar_w)\n			goal = Quaternion(Vector3.BACK, clampf(turn * 0.11, -0.38, 0.38)) * goal # leans'),
])
ed('vary.gd',[
('	var move: Array = MOVES.get(s, [])\n','	var look_of := "wallstand" if s == "idle" and hero.calm > 0.5 else s # at ease on the ground is the same as at ease on a wall\n	var move: Array = MOVES.get(look_of, [])\n	if hero.soar and s in IN_AIR: move = [[], 0.0, 8.0, Vector2(9, 9), false, 0.3]; _left = 0.0 # one clean shape, no arm of its own\n'),
('("tree" if tree else s), 0 if tree','("tree" if tree else look_of), 0 if tree'),
(', "swim": [[], 0.0, 3.0, Vector2(2, 4), false, 0.4],\n',',\n'),
])
s=open(R+'/rig.gd','rb').read().decode('utf8'); cr='\r\n' in s; s=s.replace('\r\n','\n')
a=s.index('		"swim":\n'); b=s.index('	return p\n',a); s=s[:a]+s[b:]
open(R+'/rig.gd','wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
s=open(R+'/player.gd','rb').read().decode('utf8'); cr='\r\n' in s; s=s.replace('\r\n','\n')
a=s.index('func _swim(dt'); b=s.index('func _land() -> void:'); s=s[:a]+s[b:]
a=s.index('func _over_water()'); b=s.index('func _land() -> void:')
s=s[:a]+'''## Nothing but water under him: no quay, no boat, no beach.
func _wet() -> bool:
	if world.height(global_position.x, global_position.z) > -0.08: return false
	var hit := _ray(global_position + Vector3.UP * 0.5, global_position - Vector3.UP * 0.25)
	return hit.is_empty() or hit.position.y < -0.04


func _over_water() -> bool:
	if global_position.y > 0.03 or velocity.y > 0.5 or _water_cd > 0.0: return false
	if not _wet(): return false
	var drop := _peak - global_position.y
	var at := Vector3(global_position.x, 0, global_position.z)
	if state == S.GROUND and drop < 0.6: # walks in from the beach
		fx.ripple(at, 1.6, 1.4, 0.7); fx.glow_step(at, Vector3.UP)
	else:
		var hard := clampf(drop / 14.0, 0.1, 1.0)
		fx.splash(at, hard); fx.glow_step(at, Vector3.UP)
		if hard > 0.3: fx.ring(at + Vector3.UP * 0.05, 1.2 + hard * 2.6, 0.55, Fx.CHAKRA)
		sound.play("splash", 1.1 - hard * 0.3)
		rig.land(clampf((drop - 1.0) / 16.0, 0.0, 1.0))
		if hard > 0.6: cam.kick(-hard)
		global_position.y = 0.0
	velocity.y = 0.0; _peak = 0.0; _since_land = 0.0
	_reset_air()
	_go(S.WATER)
	return true


## Water carries him like the ground does, standing still as well: the chakra under his feet holds him.
func _water(dt: float) -> void:
	_steer(dt, SPRINT * 0.96 if _sprint else _target(), 0.8)
	velocity = Vector3(h.x, 0, h.z)
	if _buffer > 0.0:
		_water_cd = 0.15; fx.splash(global_position, 0.3); _jump(); return
	_step_up(dt)
	move_and_slide()
	if state != S.WATER: return
	if _obstacle(): return
	var deep := world.height(global_position.x, global_position.z)
	if deep > -0.04: _peak = global_position.y; _go(S.GROUND); return
	if is_on_floor() and deep < -0.25: _peak = global_position.y; _go(S.AIR); return
	global_position.y = move_toward(global_position.y, 0.0, dt * 1.5)
	_peak = 0.0


## Chakra on the water: flames and rings where he stands, a glow under each foot that is down when he moves.
func _water_feet(dt: float) -> void:
	_flame += dt; _pulse += dt
	if _flame < 0.035: return
	_flame = 0.0
	var still := h.length() < 0.7
	var ring := still and _pulse > 0.9
	if ring: _pulse = 0.0
	for k: String in ["footR", "footL"]:
		var at: Vector3 = rig.socket(k)
		if at.y > 0.24: continue
		var on := Vector3(at.x, 0.0, at.z)
		fx.hold_foot(on, Vector3.UP, ring)
		if ring: fx.ripple(on, 1.1, 1.9, 0.55)


'''+s[b:]
s=s.replace(', S.SWIM','').replace('WATER, SWIM, HOP','WATER, HOP')
for o,n in [
('		S.SWIM: _swim(dt)\n',''),
('		S.SWIM: rig.set_state("swim", 0.18)\n',''),
(' or state == S.SWIM or ',' or '),
('		S.WATER: rig.set_state("move", 0.08)\n','		S.WATER: rig.set_state("move" if sp > 0.7 else "idle", 0.08 if sp > 0.7 else 0.20)\n'),
('	if _obstacle(): return\n	if not is_on_floor():\n','	if _obstacle(): return\n	if global_position.y < -0.06 and _over_water(): return\n	if not is_on_floor():\n'),
('			fx.water_step(Vector3(foot.x, 0, foot.z), h)\n','			fx.water_step(Vector3(foot.x, 0, foot.z), h)\n			fx.glow_step(Vector3(foot.x, 0, foot.z), Vector3.UP)\n'),
('	if _stands: _wall_flames(dt)\n','	if _stands: _wall_flames(dt)\n	elif state == S.WATER: _water_feet(dt)\n'),
('	var wall := 1.0 if state in [S.WALLRUN, S.CLIMB] and velocity.y > -2.0 else 0.0\n','	var wall := 1.0 if state in [S.WALLRUN, S.CLIMB] and velocity.y > -2.0 or state == S.WATER and sp > 6.0 else 0.0\n'),
('	rig.over_edge = state == S.VAULT\n','	rig.over_edge = state == S.VAULT\n	rig.wind = _ride >= 0.0; rig.soar = _thrown and _flip <= 0.0 and state == S.AIR\n'),
('		rig.pair = 0.0; rig.load_up = 1.0; rig.fresh_leap()\n','		rig.pair = 0.0; rig.load_up = 1.0\n'),
('	twin.vary._down_t = 9.0\n','	twin.vary._down_t = 9.0; twin.state_t = 0.0; twin.calm = 0.0\n')]:
    assert s.count(o)==1,(s.count(o),o); s=s.replace(o,n)
assert 'SWIM' not in s and '_swim' not in s, [l for l in s.split('\n') if 'swim' in l.lower()]
open(R+'/player.gd','wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('autotest.gd',[
('	hold(["fwd"]); await sec(1.4)\n	await snap("swim")\n	check("swim", p.state == Player.S.SWIM, "")\n	hold(["fwd", "sprint"]); await sec(1.0)\n	check("swim back up to a water run", p.state in [Player.S.WATER, Player.S.AIR], "")\n',
 '	hold([]); await sec(1.4)\n	await snap("stands on the water")\n	check("stands on the water", p.state == Player.S.WATER and p.h.length() < 0.1 and absf(p.global_position.y) < 0.02, "")\n	hold(["fwd", "sprint"]); await sec(1.0)\n	check("and runs on", p.state in [Player.S.WATER, Player.S.AIR], "")\n')])
ed('main.gd',[('	elif args.has("--movefilm"):\n','	elif args.has("--standfilm"):\n		var t: Node = load("res://scripts/standfilm.gd").new(); t.main = self; add_child(t)\n	elif args.has("--movefilm"):\n')])
