class_name Player
extends CharacterBody3D
## Player movement. The rule everywhere: keep the speed the player earned.

enum S { GROUND, AIR, WALLRUN, CLIMB, DASH, ROLL, VAULT, WATER, HOP, PERCH, KICK }

const WALK := 2.6
const RUN := 8.2
const SPRINT := 16.5
const JUMP := 11.6
const GRAV_UP := 25.0
const GRAV_CUT := 58.0
const GRAV_DOWN := 34.0
const STAMINA := 4.0
const CLIMB_UP := 11.8          # up a wall without sprinting. Sprinting he is as fast on a wall as on the ground
const LONG := 0.24              # Space held this long is a high jump: a clone throws him
const RIDE := 0.17              # time he stands on its hands
const THROW := 41.0
const THROW_GRAV := 38.0

var world: World
var cam: CameraRig
var rig: Hero
var fx: Fx
var sound: Sound
var state := S.AIR
var stamina := STAMINA
var locked := false

var shown := Vector3.ZERO        # smoothed position for drawing
var h := Vector3.ZERO            # horizontal velocity
var facing := 0.0
var _prev := Vector3.ZERO
var _wish := Vector3.ZERO
var _sprint := false
var _t := 0.0                    # time in state
var _coyote := 0.0
var _buffer := 0.0
var _dash_buf := 0.0
var _dash_cd := 0.0
var _wall_cd := 0.0
var _water_cd := 0.0
var _double := true
var _air_dash := true
var _n := Vector3.ZERO           # wall normal
var _run_dir := Vector3.ZERO
var _dash_dir := Vector3.ZERO
var _path: Array[Vector3] = []
var _path_len := 0.4
var _path_flip := false
var _after := Vector3.ZERO
var _skid := 0.0
var _flip := 0.0
var _peak := 0.0
var _turn := 0.0
var _last_h := Vector3.ZERO
var _accel := 0.0
var log_states := {}
var flow := 0
var _since_land := 9.0
# Chain jump: Q zips to the marked spot and holds there. E, on the way or any time on the spot, launches off it.
# From then on E in the air touches the next marked spot and launches straight off that. Anywhere else E is a dash.
const HOP_RANGE := 38.0
const LEAP_RANGE := 56.0          # in a leap he comes down much further ahead
const HOP_CONE := 0.60           # how far from the middle of the view a spot can be, radians
const HOP_SPEED := 56.0
const LOAD := 0.07              # shortest time spent loading the legs
const TOUCH := 0.05              # shortest time on a spot when Q goes straight to the next one
const Q_SPEED := 50.0            # the opening jump, a touch slower than the links of a chain
const FLOW := 0.35               # launching within this time of the landing keeps building the chain's speed
const GRACE := 0.80              # a lit chain survives brushing something this long
# He is never pulled through the air. He shoots down to the closest thing he can touch, kicks off it, and
# bounces off whatever stands beside the way until he reaches the marked spot.
const DIVE := 64.0
const TOUCHES := 12               # only a safety stop: the terrain decides how many there are
const KICK := 0.045              # time spent on the surface he kicks off
const LEAP := 31.0               # E is a leap: forward and up, a hang at the top, then down
const LEAP_UP := 29.8
const LEAP_GRAV := 42.5
var target := []                 # marked spot
var target_t := 0.0
var chain := 0
var _perch := []
var _hop_buf := 0.0
var _launch_buf := 0.0
var _through := false            # launch again as soon as he touches the spot
var _via := []                   # surface to kick off on the way: [position, normal, water]
var _route: Array = []            # the touches after that one
var _stood := []                 # the last spot he held on: he can push off it again right after a jump
var _marks := PackedFloat32Array() # distance along the flight at even steps, so he never surges on a curve
var _land_at := Vector3.ZERO     # where the zip ends
var kicks := 0
var lit := false                 # the chain is alive
var _touch_t := 0.0              # how long a lit chain has been touching something
var _old_target := []            # what was marked just before, for presses that land right on a switch
var _clear_t := 9.0              # time since the marked spot was last in clear view
var _hop_dir := Vector3.FORWARD
var _hop_side := 1.0
var state_before := S.GROUND
var _seek_t := 0.0
var _next := []                  # Q pressed on the way to a spot: where to go after touching it
var _next_e := false             # and E pressed after that: launch off that one
var _leaping := false
var _leaps := 0
var _arc := 0.0 # seconds left of a leap that reaches the spot by itself
const Edges := preload("res://scripts/edges.gd")
var edges: Edges                # every edge around him
var _aimed := []                 # the surface right where the player looks, as a spot of its own
var _aim_cost := 0.0
## Holding E loads the next launch: the longer, the bigger. It only goes off against something he touches.
const HOLD := 0.14               # shorter than this is a tap
const HOLD_FULL := 0.70
var charge := 0.0                # 0 a tap, 1 fully loaded
var _held := 0.0
var _pushing := true             # a move key was already down
var _left_y := 0.0               # how high the spot was he launched from: the higher above it, the further he sees
var _hop_v := Vector3.ZERO        # how fast the zigzag really moves him
var seek_us := 0                 # what looking for spots cost this tick
var _holding := false            # E has been down since a press that has not launched yet
var _over_t := -1
var _over_eye := Vector3.ZERO
var _highs: Array[Vector3] = []


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.32
	c.height = 1.65
	cs.shape = c
	cs.position.y = 0.825
	add_child(cs)
	floor_max_angle = deg_to_rad(58)
	floor_snap_length = 0.45
	safe_margin = 0.02
	collision_mask = 3
	choose_character("2nrt")
	_make_twin()


func choose_character(code: String) -> void:
	var next := Hero.new()
	next.code = code
	if rig:
		next.transform = rig.global_transform
		rig.hide()
		rig.queue_free()
	rig = next
	rig.top_level = true
	add_child(rig)
	rig.footstep.connect(_on_step)
	rig.animate(0.0)


func place(p: Vector3, yaw := 0.0) -> void:
	global_position = p
	_prev = p; shown = p; h = Vector3.ZERO; velocity = Vector3.ZERO; facing = yaw; stamina = STAMINA
	_peak = p.y
	_go(S.AIR)


var _ran_off := false          # in the air only because the ground dropped away under his feet
var _cam_was := 0.0

func _go(s: int) -> void:
	_ran_off = false
	state = s
	_t = 0.0
	_leaping = false; _stands = false; _tired = false; _long = false; _thrown = false; _ride = -1.0
	log_states[S.keys()[s]] = true


func _ray(a: Vector3, b: Vector3, mask := 0xFFFFFFFF) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask)
	q.exclude = [get_rid()]
	q.hit_back_faces = true
	return get_world_3d().direct_space_state.intersect_ray(q)


func _physics_process(dt: float) -> void:
	_prev = global_position
	_t += dt
	var iv := Vector2.ZERO if locked else Input.get_vector("left", "right", "fwd", "back", 0.18)
	_wish = Basis(Vector3.UP, cam.yaw) * Vector3(iv.x, 0, iv.y)
	_sprint = not locked and Input.is_action_pressed("sprint")
	if not locked and Input.is_action_just_pressed("jump"): _buffer = 0.14
	if not locked and Input.is_action_just_pressed("dash"): _dash_buf = 0.14
	_since_land += dt
	if _since_land > 1.2 and state == S.GROUND: flow = 0
	_hop_buf -= dt
	if not locked and Input.is_action_just_pressed("hop"): _hop_buf = 0.16
	_launch_buf -= dt
	_touch_t = 0.0 if state in [S.AIR, S.DASH, S.VAULT, S.HOP, S.KICK, S.PERCH] else _touch_t + dt
	if _touch_t > GRACE: lit = false; chain = 0
	if not locked and Input.is_action_just_pressed("launch"): _launch_buf = 0.35 if lit and state == S.AIR else 0.18
	_load_up(dt)
	var began := Time.get_ticks_usec()
	_seek(dt)
	seek_us = Time.get_ticks_usec() - began
	if _holding and lit and state == S.AIR: _launch_buf = maxf(_launch_buf, 0.03) # held in the air: the first spot that comes into reach
	if _launch_buf > 0.0:
		_use_launch()
		if _launch_buf > 0.0 and target.is_empty() and _seek_t <= 0.0 and lit and state == S.AIR: # that mark had just gone: take the next one in the same breath
			_seek(0.0)
			if target: _use_launch()
	if (_hop_buf > 0.0 or _launch_buf > 0.0) and target.is_empty() and _old_target and target_t < 0.20 and state in [S.AIR, S.GROUND, S.PERCH] and _score(_old_target, true) < 9.0: target = _old_target
	if state in [S.HOP, S.KICK] and not (_through and _arc > 0.0) and not locked and Input.is_action_just_pressed("jump"): _break_off()
	if state == S.HOP and _arc > 0.0 and _hop_buf > 0.0 and target: _let_go()
	if state in [S.HOP, S.KICK] and _hop_buf > 0.0:
		if target and _via: _redirect(_pick()); _hop_buf = 0.0
		elif _next: _hop_buf = 0.0
		elif target: # past the last touch: land first, then go on
			_next = _pick(); _hop_buf = 0.0
			_through = false
		elif not _through: _hop_buf = maxf(_hop_buf, 0.12) # nothing marked yet: keep the press until he lands
	if state == S.VAULT and _hop_buf > 0.0: _hop_buf = maxf(_hop_buf, 0.05)
	if _hop_buf > 0.0 and target and not (state == S.PERCH and (_through or _t < TOUCH)) and state not in [S.HOP, S.KICK, S.VAULT] and not (_leaping and _t < 0.10): _start_hop(false)
	_buffer -= dt; _dash_buf -= dt; _dash_cd -= dt; _wall_cd -= dt; _water_cd -= dt; _coyote -= dt; _flip -= dt
	if _dash_buf > 0.0 and _dash_cd <= 0.0 and state not in [S.VAULT, S.DASH, S.HOP, S.KICK] and (_air_dash or state in [S.GROUND, S.WATER, S.ROLL]): _start_dash()
	match state:
		S.GROUND: _ground(dt)
		S.AIR: _air(dt)
		S.WALLRUN: _wallrun(dt)
		S.CLIMB: _climb(dt)
		S.DASH: _dash(dt)
		S.ROLL: _roll(dt)
		S.VAULT: _vault(dt)
		S.WATER: _water(dt)
		S.HOP: _hop()
		S.PERCH: _hold_perch()
		S.KICK: _kick_off()
	if state in [S.GROUND, S.WATER, S.ROLL]: stamina = minf(STAMINA, stamina + dt * 5.0)
	var lim := World.SIZE * 0.5 - 8.0
	global_position.x = clampf(global_position.x, -lim, lim)
	global_position.z = clampf(global_position.z, -lim, lim)
	if global_position.y < world.height(global_position.x, global_position.z) - 4.0:
		place(Vector3(global_position.x, world.height(global_position.x, global_position.z) + 1.0, global_position.z), facing)


## Speeds up and steers without throwing momentum away.
func _steer(dt: float, target: float, grip: float) -> void:
	var sp := h.length()
	if _wish.length() < 0.05:
		h = h.move_toward(Vector3.ZERO, 44.0 * grip * dt)
		return
	var wd := _wish.normalized()
	if sp < 0.6:
		h = wd * maxf(sp, 2.2)
		sp = h.length()
	var ang := h.signed_angle_to(wd, Vector3.UP)
	if absf(ang) > 2.2 and sp > 9.5 and _skid <= 0.0 and state == S.GROUND:
		_skid = 0.20
		sound.play("skid", 0.7)
		fx.dust(global_position, 7, 2.5, _ground_col())
	if _skid > 0.0:
		_skid -= dt
		h = h.move_toward(Vector3.ZERO, 70.0 * dt)
		if _skid <= 0.0: h = wd * maxf(h.length(), 9.0)
		return
	var rate := lerpf(15.0, 5.6, clampf((sp - 6.0) / 11.0, 0.0, 1.0)) * grip
	var dir := h.normalized().rotated(Vector3.UP, clampf(ang, -rate * dt, rate * dt))
	var acc := 52.0 if sp < RUN else 20.0
	if sp > target: acc = 3.5 if _sprint and state == S.GROUND else 16.0
	h = dir * move_toward(sp, target, acc * dt * (1.0 - 0.35 * minf(absf(ang), 1.0)))


func _target() -> float:
	var m := _wish.length()
	if _sprint: return SPRINT * m
	if Input.is_action_pressed("walk") or m < 0.5: return WALK
	return RUN * m


func _ground(dt: float) -> void:
	_steer(dt, _target(), 1.0)
	velocity = Vector3(h.x, -3.0, h.z)
	_double = true; _air_dash = true; _coyote = 0.13
	if _buffer > 0.0:
		_jump(); return
	if not locked and Input.is_action_just_pressed("roll") and h.length() > 1.0:
		_go(S.ROLL); sound.play("roll"); return
	_step_up(dt)
	move_and_slide()
	if _obstacle(): return
	if global_position.y < -0.06 and _over_water(): return
	if not is_on_floor():
		if _over_water(): return
		velocity.y = maxf(get_real_velocity().y, 0.0) * 0.6
		_peak = global_position.y
		_go(S.AIR); _ran_off = true


func _step_up(dt: float) -> void:
	if h.length() < 0.5: return
	var m := h.normalized() * maxf(h.length() * dt, 0.10)
	if not test_move(global_transform, m): return
	var up := Vector3.UP * 0.60
	if test_move(global_transform, up): return
	var t := global_transform.translated(up)
	if test_move(t, m): return
	var col := KinematicCollision3D.new()
	if test_move(t.translated(m), -up, col) and col.get_normal().y > 0.65:
		global_position += up + m * 0.5 + col.get_travel()


## Running into something: hop it if it is low, run up it if it is tall.
func _obstacle() -> bool:
	if _wish.length() < 0.3 or _t < 0.03: return false
	var d := _wish.normalized()
	var hit := _ray(global_position + Vector3.UP * 0.75, global_position + Vector3.UP * 0.75 + d * 0.8)
	if hit.is_empty() or absf(hit.normal.y) > 0.5 or -d.dot(hit.normal) < 0.45: return false
	if _try_ledge(hit.normal, 2.1): return true
	if _sprint and stamina > 0.4:
		_start_climb(hit.normal); return true
	return false


func _jump(power := JUMP) -> void:
	if state in [S.GROUND, S.ROLL] and _since_land < 0.20 and h.length() > 10.0:
		flow = mini(flow + 1, 4)
		h = h.normalized() * minf(h.length() + 2.2, 24.0)
		fx.ring(global_position + Vector3.UP * 0.05, 1.5, 0.35, Color(1, 0.78, 0.4, 0.9))
		if sound.music_on: sound.play("chime", 1.0 + flow * 0.12, -14.0)
		cam.kick(0.35)
	rig.jump_style = [0, 1].pick_random() if h.length() > 9.0 else 0
	_buffer = 0.0; _coyote = 0.0
	velocity = Vector3(h.x, power + h.length() * 0.10, h.z)
	_peak = global_position.y
	_go(S.AIR); _long = true
	sound.play("jump")
	fx.dust(global_position, 6, 1.8, _ground_col())


## Space held down: a shadow clone appears under his feet, he crouches on its hands and it throws him up.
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
	twin.vary._down_t = 9.0; twin.state_t = 0.0; twin.calm = 0.0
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
		rig.pair = 0.0; rig.load_up = 1.0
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
	if _ride >= 0.0: _twin_at = Vector3(shown.x, minf(rig.socket("footR").y, rig.socket("footL").y) - 0.10 - lerpf(1.16, 1.60, push), shown.z)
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
	if velocity.y > 0.0: g = GRAV_UP if Input.is_action_pressed("jump") or _t < 0.09 or _flip > 0.0 else GRAV_CUT
	if _thrown and velocity.y > 0.0 and _flip <= 0.0: g = THROW_GRAV if velocity.y > 5.0 else 24.0
	if _leaping: g = LEAP_GRAV if absf(velocity.y) > 5.4 else 27.0 # one round arc, same way up as down, a touch lighter over the top
	if absf(velocity.y) < 2.2 and Input.is_action_pressed("jump"): g *= 0.55 # brief hang at the top
	velocity.y = maxf(velocity.y - g * dt, -52.0 if _leaping else -44.0)
	if _wish.length() > 0.05:
		var cap := maxf(h.length(), (SPRINT * 0.85 if _sprint else RUN) * _wish.length())
		h = h.move_toward(_wish.normalized() * cap, (42.0 if _leaping else 30.0) * dt)
	else: h = h.move_toward(Vector3.ZERO, (1.5 if _leaping else 5.0) * dt)
	velocity.x = h.x; velocity.z = h.z
	_peak = maxf(_peak, global_position.y)
	if _buffer > 0.0:
		if _coyote > 0.0: _jump(); return
		if _wall_cd <= 0.0 and _wall_kick(): return
		if _double:
			_double = false; _buffer = 0.0; _flip = 0.46; _leaping = false
			velocity.y = JUMP * 1.02
			if _wish.length() > 0.1: h = _wish.normalized() * maxf(h.length(), RUN)
			_t = 0.0
			rig.set_state("flip", 0.05); sound.play("flip")
			for i in 10: fx.ember(global_position + Vector3.UP * 0.2, Vector3(randf_range(-2, 2), randf_range(-3, 0), randf_range(-2, 2)), 0.04, 0.5)
			fx.ring(global_position, 0.9, 0.35, Color(1, 0.78, 0.4, 0.9))
	var rush := velocity
	move_and_slide()
	_feel_hit(rush)
	if is_on_floor() and not (_leaping and _t < 0.20 and velocity.y > 0.0): _land(); return # brushing the slope he leaps off is not a landing
	if _off_the_side(): return
	if is_on_ceiling(): velocity.y = minf(velocity.y, 0.0)
	if _over_water(): return
	_find_wall()


## E while he scrapes along a trunk or a wall: that is a touch, so he launches off it.
func _off_the_side() -> bool:
	if not lit or not _leaping or _t < 0.10 or not (_launch_buf > 0.0 or _holding) or not is_on_wall(): return false
	var n := get_wall_normal() * Vector3(1, 0, 1)
	if n.length() < 0.5: return false
	_n = n.normalized()
	_perch = [global_position, World.P.TRUNK, 0.0, -1, _n]
	_peak = global_position.y
	_leap()
	return true


func _find_wall() -> void:
	if _wall_cd > 0.0 or _wish.length() < 0.25: return
	var o := global_position + Vector3.UP * 0.95
	var wd := _wish.normalized()
	var hd := h.normalized() if h.length() > 1.0 else wd
	for d: Vector3 in [wd, hd, hd.rotated(Vector3.UP, PI * 0.5), hd.rotated(Vector3.UP, -PI * 0.5)]:
		var hit := _ray(o, o + d * 0.85)
		if hit.is_empty() or absf(hit.normal.y) > 0.42: continue
		var n: Vector3 = Vector3(hit.normal.x, 0, hit.normal.z).normalized()
		var into := -wd.dot(n)
		if into > 0.3 and _try_ledge(n, 1.75): return
		if stamina <= 0.15: return
		var along := h - n * h.dot(n)
		if along.length() > 6.5 and into < 0.80 and into > -0.35 and velocity.y < 9.0:
			_n = n; _run_dir = along.normalized()
			velocity.y = clampf(velocity.y * 0.5 + 3.2, 2.0, 6.0)
			rig.side = 1.0 if n.dot(_run_dir.cross(Vector3.UP)) < 0.0 else -1.0
			h = _run_dir * maxf(h.length(), SPRINT if _sprint else 12.5)
			_reset_air(); _go(S.WALLRUN); return
		if into > 0.55 and velocity.y > -26.0:
			_start_climb(n); return


func _reset_air() -> void:
	_double = true; _air_dash = true; _flip = 0.0


## He runs into a wall in the air: he catches it with his feet and one hand and his knees give in. Only what is seen changes.
var _hit_t := 0.0              # how long that still shows
var _hit_n := Vector3.BACK
var _hug := 0.0                # still pressed against it
func _smack(n: Vector3, speed: float) -> void:
	rig.hit_gap = 0.34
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
	velocity = Vector3.UP * maxf(velocity.y, 8.0)
	_reset_air()
	_go(S.CLIMB)


func _wallrun(dt: float) -> void:
	stamina -= dt * 0.9
	var o := global_position + Vector3.UP * 0.9
	var hit := _ray(o, o - _n * 1.3)
	if _buffer > 0.0:
		_leave_wall(_run_dir * h.length() * 0.95 + _n * 7.5, JUMP * 1.05); return
	if not hit.is_empty() and (_wish.length() < 0.2 or stamina <= 0.0 or _wish.dot(_run_dir) < -0.5):
		_stop_on_wall(); return
	if hit.is_empty() or _wish.dot(_n) > 0.75:
		_wall_cd = 0.15
		velocity = h + Vector3.UP * maxf(velocity.y, 2.5)
		_peak = global_position.y
		_go(S.AIR); return
	_n = _n.slerp(Vector3(hit.normal.x, 0, hit.normal.z).normalized(), 0.25).normalized()
	_run_dir = (_run_dir - _n * _run_dir.dot(_n)).normalized()
	var ahead := _ray(o, o + _run_dir * 0.8)
	if not ahead.is_empty() and absf(ahead.normal.y) < 0.4:
		_start_climb(ahead.normal); return
	if -_wish.normalized().dot(_n) > 0.90 and _t > 0.25:
		_start_climb(_n); return
	h = _run_dir * move_toward(h.length(), SPRINT if _sprint else 15.5, 9.0 * dt)
	velocity.y = maxf(velocity.y - 7.5 * dt, -6.0)
	var gap: float = o.distance_to(hit.position) - 0.42
	velocity = h + Vector3.UP * velocity.y - _n * clampf(gap * 14.0, -4.0, 8.0)
	move_and_slide()
	if is_on_floor() and velocity.y <= 0.0: _land()


func _climb(dt: float) -> void:
	var into := -_wish.dot(_n)
	var go_up := into > 0.25 and stamina > 0.0
	stamina -= dt * (1.0 if go_up else 0.35)
	if _buffer > 0.0:
		if into > 0.25 and stamina > 0.3: # kick further up the wall
			stamina -= 0.55
			_leave_wall(_n * 2.6, maxf(JUMP * 1.22, velocity.y * 1.12), 0.26)
		else: _leave_wall(_n * 9.0, JUMP)
		return
	if _wish.dot(_n) > 0.5:
		_wall_cd = 0.3; h = _n * 2.0; velocity = h; _peak = global_position.y; _go(S.AIR); return
	if stamina <= 0.0: _tired = true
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
	var top := global_position + Vector3.UP * 1.55
	var low := _ray(feet, feet - _n * 1.2)
	var high := _ray(top, top - _n * 1.2)
	if go_up and _under_eave(): return
	if high.is_empty():
		if _try_ledge(_n, 2.3): return
		if low.is_empty():
			_wall_cd = 0.1; h = -_n * 4.0; velocity = h + Vector3.UP * 5.0; _peak = global_position.y; _go(S.AIR); return
	var use := high if not high.is_empty() else low
	_n = _n.slerp(Vector3(use.normal.x, 0, use.normal.z).normalized(), 0.3).normalized()
	var across := _n.cross(Vector3.UP)
	var side := across * _wish.dot(across) * (5.0 if go_up else 2.0)
	velocity.y = move_toward(velocity.y, (SPRINT if _sprint else CLIMB_UP) if go_up else (-1.6 if stamina > 0.0 else -8.0), 90.0 * dt)
	var gap: float = (global_position + Vector3.UP * 0.9).distance_to(global_position + Vector3.UP * 0.9 - _n * 0.42) - 0.42
	if not low.is_empty(): gap = feet.distance_to(low.position) - 0.40
	h = side
	velocity = side + Vector3.UP * velocity.y - _n * clampf(gap * 12.0, -4.0, 8.0)
	move_and_slide()
	if is_on_floor() and _t > 0.2 and velocity.y <= 0.5: _land()


## Nothing pressed on a wall: he comes to a stop and stands there, held by his feet, for as long as he likes.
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
	if _slide.y < 1.0 and not _ray(global_position + Vector3.UP * 0.2, global_position - Vector3.UP * 0.45).is_empty(): # the street is right under him: he steps down
		velocity = _n * 1.5; h = velocity; _wall_cd = 0.25; _peak = global_position.y; _go(S.AIR); return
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


func _leave_wall(push: Vector3, up: float, cd := 0.22) -> void:
	_buffer = 0.0
	_wall_cd = cd
	h = push
	velocity = h + Vector3.UP * up
	_peak = global_position.y
	_go(S.AIR)
	rig.set_state("jump", 0.06)
	sound.play("jump", 1.12)
	fx.glow_step(global_position + Vector3.UP * 0.5 - _n * 0.3, _n)


## A jump pressed right next to a wall counts even without touching it.
func _wall_kick() -> bool:
	for a in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, a * PI * 0.25)
		var hit := _ray(global_position + Vector3.UP * 0.8, global_position + Vector3.UP * 0.8 + d * 0.8)
		if hit.is_empty() or absf(hit.normal.y) > 0.4: continue
		_n = Vector3(hit.normal.x, 0, hit.normal.z).normalized()
		var along := h - _n * h.dot(_n)
		_reset_air()
		_leave_wall(along + _n * 8.5, JUMP * 1.05)
		return true
	return false


func _try_ledge(n: Vector3, reach: float) -> bool:
	for depth: float in [0.55, 0.85]:
		var p := global_position - n * (0.32 + depth)
		var hit := _ray(p + Vector3.UP * (reach + 0.5), p + Vector3.UP * 0.35)
		if hit.is_empty() or hit.normal.y < 0.5: continue
		var top: Vector3 = hit.position
		if not _ray(top + Vector3.UP * 0.1, top + Vector3.UP * 1.6).is_empty(): continue
		if not _ray(global_position + Vector3.UP * 1.2, Vector3(global_position.x, top.y + 0.9, global_position.z)).is_empty(): continue
		var walled := false # a ledge behind a wall is the inside of a house
		for up: float in [0.4, 1.2]: walled = walled or not _ray(Vector3(global_position.x, top.y + up, global_position.z), top + Vector3.UP * up).is_empty()
		if walled: continue
		var keep := maxf(h.length() * 0.92, 6.0)
		if state == S.CLIMB: keep = maxf(keep, velocity.y * 0.8)
		_after = -n * keep if state != S.GROUND else h.normalized() * keep
		_path = [global_position, Vector3(global_position.x, top.y + 0.35, global_position.z), top + Vector3.UP * 0.45, top + Vector3.UP * 0.04]
		_path_len = clampf(0.16 + (top.y - global_position.y) * 0.09, 0.2, 0.36)
		_path_flip = false
		_reset_air(); _go(S.VAULT); sound.play("vault")
		return true
	return false


## Climbing into an overhanging roof: swing out around the edge and land on top.
func _under_eave() -> bool:
	var head := global_position + Vector3.UP * 0.95
	if _ray(head, head + Vector3.UP * 1.65).is_empty(): return false
	var d := 0.3
	while d < 4.4:
		var p := head + _n * d
		if not _ray(head, p).is_empty(): return false
		if _ray(p, p + Vector3.UP * 4.0).is_empty():
			var q := p - _n * 0.75
			var hit := _ray(q + Vector3.UP * 4.0, q)
			if hit.is_empty() or hit.normal.y < 0.4: return false
			var out := global_position + _n * (d + 0.55)
			_path = [global_position, out + Vector3.UP * 0.2, Vector3(out.x, hit.position.y + 1.7, out.z), hit.position + Vector3.UP * 0.05]
			_path_len = 0.50
			_path_flip = true
			_after = -_n * 7.0
			_reset_air(); _go(S.VAULT); sound.play("flip")
			return true
		d += 0.25
	return false


func _vault(_dt: float) -> void:
	var u := clampf(_t / _path_len, 0.0, 1.0)
	var e := u * (1.4 - 0.4 * u)
	global_position = _path[0].bezier_interpolate(_path[1], _path[2], _path[3], minf(e, 1.0))
	if u >= 1.0:
		h = _after if _wish.length() > 0.2 else _after * 0.3
		velocity = Vector3(h.x, 0, h.z)
		_peak = global_position.y
		if _buffer > 0.0: _jump()
		else:
			_go(S.GROUND); _coyote = 0.13


func _start_dash() -> void:
	_dash_buf = 0.0; _dash_cd = 0.42
	if state not in [S.GROUND, S.WATER, S.ROLL]: _air_dash = false
	var d := _wish.normalized() if _wish.length() > 0.2 else Vector3(-sin(facing), 0, -cos(facing))
	if state in [S.CLIMB, S.WALLRUN] and d.dot(_n) < 0.1:
		d = (d - _n * d.dot(_n)).normalized() if state == S.WALLRUN else _n
		_wall_cd = 0.12
	_dash_dir = d
	h = d * 31.0
	_flip = 0.0
	_go(S.DASH)
	sound.play("dash"); cam.kick(1.0)
	var c := global_position + Vector3.UP * 0.9
	fx.ring(c, 1.3, 0.32, Color(1, 0.8, 0.45, 0.95), d)
	for i in 14: fx.ember(c + Vector3(randf_range(-.4, .4), randf_range(-.6, .6), randf_range(-.4, .4)), -d * randf_range(2, 9), 0.045, 0.45)


func _dash(_dt: float) -> void:
	velocity = h
	if _buffer > 0.0 and _t > 0.05:
		h = _dash_dir * 21.0 # dash-jump keeps extra speed
		var y := _ray(global_position + Vector3.UP * 0.3, global_position - Vector3.UP * 0.7)
		if not y.is_empty() or _double:
			if y.is_empty(): _double = false
			_jump(); return
	_step_up(_dt)
	move_and_slide()
	if is_on_wall():
		var n := get_wall_normal()
		if absf(n.y) < 0.42:
			var flat := Vector3(n.x, 0, n.z).normalized()
			if not _try_ledge(flat, 2.0): _start_climb(flat) if stamina > 0.2 else _go(S.AIR)
			return
	if _t > 0.19:
		h = _dash_dir * 18.0
		velocity = h
		_peak = global_position.y
		if is_on_floor(): _go(S.GROUND)
		elif not _over_water(): _go(S.AIR)


# ------------------------------------------------------------ chain jump
## Marks the landing spot closest to where the player is looking.
func _seek(dt: float) -> void:
	target_t += dt
	_clear_t += dt
	_seek_t -= dt
	if target and is_same(target, _aimed): # glides along with the look
		var now := _aim()
		if now and now[1] == _aimed[1] and now[0].distance_to(_aimed[0]) < 2.5: _aimed[0] = now[0]; _aimed[3] = now[3]; _aimed[4] = now[4]
	if target.size() > 5: _glide(target)
	if edges == null: edges = Edges.new(); edges.world = world; edges.feel = func(a: Vector3, b: Vector3) -> Dictionary: return _ray(a, b, 1)
	edges.step(global_position, _look(), dt)
	if _seek_t > 0.0: return
	_seek_t = 0.05 if _leaping else 0.04
	if locked or (_through and state == S.PERCH):
		target = []; return
	if state in [S.HOP, S.KICK] and _next: return # already chosen
	var eye := _seek_from() + Vector3.UP
	var best := []
	var lens: Vector3 = cam.cam.global_position
	var ray := _look()
	var far := _range() + 6.0; far *= far
	var arc := _in_flow() and state in [S.AIR, S.HOP] # what his arc can never come down on is not worth a look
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
			if g < 9.0 or g > 160.0: continue
		var line: Vector3 = q[0] - lens
		var away := line.length_squared()
		if away > far * 1.4 or line.dot(ray) < 0.0: continue
		if line.dot(ray) < line.length() * (0.45 if _leaping else 0.5): continue # far outside the view
		var v := _score(q)
		if v < 9.0: best.append([v, q])
	var here := _aim()
	if here:
		if is_same(target, _aimed) and here[1] == _aimed[1] and here[0].distance_to(_aimed[0]) < 2.5: _aimed[0] = here[0]; _aimed[3] = here[3]; _aimed[4] = here[4]
		else: _aimed = here
		var v := _score(_aimed)
		if v < 9.0: best.append([v + _aim_cost, _aimed])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var shut: Array[Vector3] = [] # directions something stands in: whatever else lies there is hidden too
	for i in best.size():
		var q: Array = best[i][1]
		var same := is_same(q, target)
		var line: Vector3 = (q[0] + Vector3.UP * 0.8 - eye).normalized()
		if not same: # the more is hidden, the further aside he looks
			var wide := 0.9978 if shut.size() < 6 else 0.992 if shut.size() < 12 else 0.975
			var hid := false
			for z in shut:
				if z.dot(line) > wide: hid = true; break
			if hid: continue
		if shut.size() > 22: break
		if _reach(q, eye):
			_clear_t = 0.0
			if not same:
				_old_target = target.duplicate() if is_same(target, _aimed) else target
				target = q; target_t = 0.0
			return
		shut.append(line)
		if same and _clear_t < (0.06 if _in_flow() else 0.25): return # a branch passing in front does not lose it
	if target and _clear_t < (0.06 if _in_flow() else 0.25): return
	if target: _old_target = target.duplicate() if is_same(target, _aimed) else target; target_t = 0.0
	target = []


## The spots in the patches in front of him. Far away one in three is plenty.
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
func _seek_from() -> Vector3:
	if state == S.HOP and _arc > 0.0: return global_position
	if state in [S.HOP, S.KICK]: return _via[0] if _via else _land_at # a new target is reached from the next touch
	return global_position


## How good a spot is right now, lower is better, 9 if out of reach. The marked spot gets extra
## slack on every limit, so it stays put unless the player clearly looks at another one.
func _score(q: Array, was_marked := false) -> float:
	if q[3] < 0 or is_same(q, _perch) or (_perch and q[0].distance_squared_to(_perch[0]) < 6.0): return 9.0
	var held := was_marked or is_same(q, target)
	var d: float = _seek_from().distance_to(q[0] - Vector3.UP)
	var near := 5.0 + maxf(h.length() - 12.0, 0.0) * 0.32 if state == S.AIR else 2.8 # flying fast, a close one would be gone before he can press
	if d < (2.6 if held else near) or d > _range() + (6.0 if held else 0.0): return 9.0
	var size: float = q[2] if q[1] == World.P.CROWN and q[2] > 0.0 else SIZES[q[1]] # looking at any part of a treetop counts as looking at it
	var to_it: Vector3 = q[0] + Vector3.UP * (0.6 if q[1] != World.P.CROWN else -0.6) - cam.cam.global_position
	var on: Vector3 = to_it * cam.cam.global_basis
	var up := atan2(on.y, Vector2(on.x, on.z).length()) - 0.10
	var ang := Vector2(atan2(on.x, -on.z), up * (0.45 if up > 0.0 else 0.6 if _leaping else 1.0)).length() # looking roughly below a thing is looking at it
	ang = maxf(ang - atan(size / maxf(to_it.length(), 1.0)), 0.0) + 0.8 * ang if not is_same(q, _aimed) else 0.0
	if not held and not cam.cam.is_position_in_frustum(q[0]): return 9.0
	if not (_leaping and _in_flow()) and ang > HOP_CONE + (0.80 if was_marked else 0.25 if held else 0.0): return 9.0
	var want := absf(d - 21.0) / 45.0 + maxf(13.0 - d, 0.0) * 0.10 # a tiny hop only when he looks straight at it
	if _leaping and state == S.AIR: # the best spot is the one the arc comes down on: ahead of him and below
		var to: Vector3 = q[0] - global_position
		var gone := (to * Vector3(1, 0, 1)).length()
		want = absf(gone - _comes_down(to.y)) / 32.0 + maxf(to.y - maxf(velocity.y, 0.0) * velocity.y / 79.0 + 2.0, 0.0) * 0.06
	return ang / 0.22 + want * (0.55 if _leaping else 0.30) - (0.12 if held else 0.0) + (1.0 if d < 9.0 and state != S.AIR else 0.0) + (1.2 if q[3] == 2 else 0.0) # where he looks decides, distance only settles a tie


const SIZES := [0.9, 1.9, 1.4] # by kind: solid top, treetop, trunk

func _look() -> Vector3:
	return -cam.cam.global_basis.z.rotated(cam.cam.global_basis.x, 0.10)


## An edge is one long place: the mark runs along it with the look.
func _glide(q: Array) -> void:
	var along: Vector3 = (q[4] as Vector3).cross(Vector3.UP)
	if along.length() < 0.5: return
	var home: Vector3 = q[5]
	var eye: Vector3 = cam.cam.global_position
	var look := _look()
	var w := home - eye
	var b := along.dot(look)
	var den := 1.0 - b * b
	if den < 0.02: return
	var s := clampf((b * look.dot(w) - along.dot(w)) / den, -1.1, 1.1)
	var at := home + along * s
	var hit := _ray(at + Vector3.UP * 0.7, at - Vector3.UP * 0.7, 1)
	if hit and hit.normal.y > 0.5: q[0] = hit.position


## The raised surface or trunk right where he looks, or nothing. Never the ground.
func _aim() -> Array:
	var look := _look()
	var from: Vector3 = cam.cam.global_position
	from += look * maxf((shown + Vector3.UP - from).dot(look), 0.0)
	var hit := _ray(from, from + look * (_range() + 4.0))
	if hit.is_empty(): return []
	var at: Vector3 = hit.position
	var n: Vector3 = hit.normal
	if n.dot(look) > 0.0: n = -n
	if n.y > 0.5:
		if at.y < maxf(world.height(at.x, at.z), 0.0) + 2.0 or not _ray(at + Vector3.UP * 0.2, at + Vector3.UP * 1.7).is_empty(): return []
		_aim_cost = 0.45 # an edge close by is better
		return [at, World.P.TOP, 0.0, 2 if _tucked(at) else 1, Vector3.ZERO]
	if n.y > -0.5 and hit.collider is CollisionObject3D and hit.collider.collision_layer & 2 and at.y > world.height(at.x, at.z) + 3.0:
		_aim_cost = 0.3
		return [at, World.P.TRUNK, 0.0, 1, Vector3(n.x, 0, n.z).normalized()]
	return []


## Can the player see it? Walls, roofs and hills hide a spot, trees do not.
func _seen(q: Array) -> bool:
	var at: Vector3 = q[0] + Vector3.UP * 0.12
	var block := _ray(cam.cam.global_position, at, 1)
	return block.is_empty() or at.distance_to(block.position) < 0.8


## What E can do from here: only spots that one jump really reaches.
func _in_flow() -> bool:
	return leaping_mode() and (state != S.HOP or _arc > 0.0) and state not in [S.KICK, S.PERCH]


func _reach(q: Array, eye: Vector3) -> bool:
	if not _seen(q): return false
	if not _in_flow(): return _can_hop(q, eye)
	if q[3] == 0 and not _settled(q): return false
	return not _throw(q[0], state in [S.AIR, S.HOP, S.DASH]).is_empty()


func _range() -> float:
	return LEAP_RANGE + clampf((global_position.y - _left_y) * 0.5, 0.0, 12.0) if (_leaping and state == S.AIR) or (state == S.HOP and _arc > 0.0 and _through) else HOP_RANGE


## How far ahead the leap he is in passes this height on the way down.
func _comes_down(y: float) -> float:
	var under := velocity.y * velocity.y - 79.0 * y
	return h.length() * maxf(velocity.y + sqrt(maxf(under, 0.0)), 0.0) / 39.5


## The spot a press means: if the mark moved a split second ago, the player was reacting to the old one.
func _pick() -> Array:
	if target_t < 0.12 and _old_target and _score(_old_target, true) < 9.0 and _reach(_old_target, _seek_from() + Vector3.UP): return _old_target
	return target.duplicate() if is_same(target, _aimed) else target


## First look at a spot: puts it onto the real surface, or drops it for good.
func _settled(q: Array) -> bool:
	q[3] = 1
	if q[1] != World.P.TOP: return true
	var hit := _ray(q[0] + Vector3.UP * 1.3, q[0] - Vector3.UP * 1.3)
	if hit.is_empty() or hit.normal.y < 0.3 or hit.position.y < maxf(world.height(q[0].x, q[0].z), 0.0) + Edges.RAISED or not _ray(hit.position + Vector3.UP * 0.2, hit.position + Vector3.UP * 1.7).is_empty():
		q[3] = -1
		return false
	q[0] = hit.position
	if _tucked(q[0]): q[3] = 2
	return true


func _can_hop(q: Array, eye: Vector3) -> bool:
	if q[3] == 0 and not _settled(q): return false
	var goal: Vector3 = q[0] + Vector3.UP * 0.8
	var block := _ray(eye, goal)
	if block.is_empty() or goal.distance_to(block.position) < [1.5, 5.0, 2.5][q[1]]: return true # a tree's own branches do not hide its top
	if state == S.AIR: return false
	return _over_it(eye, goal) # something to push off: up and over whatever is in the way


## Right under a roof or a branch: a bad place to go on from.
func _tucked(at: Vector3) -> bool:
	return not _ray(at + Vector3.UP * 0.3, at + Vector3.UP * 4.0).is_empty()


## From under a roof he first swings out, then goes over.
func _over_it(eye: Vector3, goal: Vector3) -> bool:
	if _over_t != Engine.get_physics_frames() or _over_eye != eye:
		_over_t = Engine.get_physics_frames(); _over_eye = eye; _highs = []
		var high := eye + Vector3.UP * 4.5
		if _ray(eye, high).is_empty(): _highs.append(high)
		else:
			for a in 6:
				var side := eye + Vector3(3.6, 0.3, 0).rotated(Vector3.UP, a * 1.047)
				if _ray(eye, side).is_empty() and _ray(side, side + Vector3.UP * 5.5).is_empty(): _highs.append(side + Vector3.UP * 5.5)
	for high in _highs:
		if _ray(high, goal).is_empty(): return true
	return false


## How long E has been held since the last launch, and how it shows on him.
func _load_up(dt: float) -> void:
	if locked: _holding = false; charge = 0.0; return
	if Input.is_action_just_pressed("launch"): _holding = true; _held = 0.0; charge = 0.0
	if not _holding: return
	if not Input.is_action_pressed("launch"): _holding = false; return # what is loaded stays until the touch
	if not (lit or _through): _held += dt; return # E is a dash here
	var was := charge
	_held += dt
	charge = clampf((_held - HOLD) / (HOLD_FULL - HOLD), 0.0, 1.0)
	if charge <= 0.0: return
	var c := global_position + Vector3.UP * 0.8
	if randf() < 0.25 + 0.35 * charge:
		var o := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * (0.7 + 0.5 * charge)
		fx.ember(c + o, velocity - o * 4.0, 0.03 + 0.025 * charge, 0.22)
	if charge >= 1.0 and was < 1.0:
		sound.play("chime", 1.5, -14.0)
		fx.ring(c, 1.0, 0.25, Color(1, 0.8, 0.45, 0.9))


## Still loading: he stays down on the spot until E is let go or he is full.
func _loading() -> bool:
	return _holding and charge < 1.0


## What E means right now.
func _use_launch() -> void:
	match state:
		S.HOP, S.KICK:
			_launch_buf = 0.0
			if _next: _next_e = true
			elif _through and _arc > 0.0:
				_launch_buf = 0.0
				if target: _let_go(); _start_hop(true)
			elif _through and target and _via: _redirect(_pick())
			else: _go_on()
		S.PERCH:
			_launch_buf = 0.0
			_go_on()
		S.AIR:
			if _leaping and _t < 0.10: return # just left: keep the press for a moment
			if target and lit: _start_hop(true)
			elif lit: return # nothing to push off up here: the press waits for a spot, as long as it is held
			else: _dash_buf = 0.14; _launch_buf = 0.0
		S.VAULT: _launch_buf = maxf(_launch_buf, 0.05) # over the edge first, then go
		_:
			if lit and target: _start_hop(true)
			elif _held > HOLD: _launch_buf = 0.0 # was waiting for a spot, not asking for a dash
			else: _dash_buf = 0.14; _launch_buf = 0.0


## In the leaping flow: E means "on to the next one".
func leaping_mode() -> bool:
	return lit and (_through or state not in [S.HOP, S.KICK, S.PERCH])


func _go_on() -> void:
	if _through: return
	if not lit or (state == S.PERCH and _t > FLOW): chain = 0
	_through = true; lit = true


var _zip_from := Vector3.ZERO
var _on_foot := false          # this leg starts from a touch, so the foot is already chosen

## Which foot pushes and which one touches next. Off to the right he pushes with the left foot, off a wall with the foot
## on that side, and straight on they take turns.
func _choose_feet(leg: Vector3) -> void:
	var flat := leg * Vector3(1, 0, 1)
	var dir := flat.normalized() if flat.length() > 0.5 else _hop_dir
	var front := Vector3(-sin(facing), 0, -cos(facing))
	if _on_foot: rig.push = rig.reach
	elif state_before in [S.AIR, S.DASH]: rig.push = 0.0
	else: rig.push = -1.0 if front.signed_angle_to(dir, Vector3.UP) < 0.0 else 1.0
	rig.lean_to = 0.0
	rig.reach = -rig.push if rig.push != 0.0 else -signf(rig.reach)
	var n := Vector3.UP
	var on := dir
	if _via:
		n = _via[1]
		var to: Vector3 = ((_route[0][0] if _route else _perch[0]) - _via[0]) * Vector3(1, 0, 1)
		if to.length() > 0.5: on = to.normalized()
		var turn := dir.signed_angle_to(on, Vector3.UP)
		if absf(turn) > 0.18: rig.reach = 1.0 if turn > 0.0 else -1.0
	elif _perch[1] == World.P.TRUNK: n = _n
	if n.y < 0.5:
		var beside := n.dot(on.cross(Vector3.UP))
		if absf(beside) > 0.35: rig.reach = -signf(beside); rig.lean_to = 57.0 * rig.reach * absf(beside)
	_on_foot = false


## Every leg of a zigzag has its own lean: to the right when it goes off to the right of the way to the goal, to the left
## when it goes left, and the sharper the angle the more. Straight ahead there is nothing to lean for: only when he was
## already flying another way does he lean into the turn.
func _lean_into(leg: Vector3) -> void:
	_choose_feet(leg)
	var way: Vector3 = (_perch[0] - _zip_from) * Vector3(1, 0, 1)
	var flat := leg * Vector3(1, 0, 1)
	if flat.length() < 1.0 or way.length() < 1.0: rig.zip = 0.0; return
	var angle := -way.signed_angle_to(flat, Vector3.UP)
	if _via.is_empty() and global_position.distance_to(_zip_from) < 1.0: # no touch on the way: one straight leap
		angle = -_flew.signed_angle_to(flat, Vector3.UP) * 0.7 if _flew.length() > 7.0 else 0.0
	rig.zip = signf(angle) * smoothstep(7.0, 32.0, rad_to_deg(absf(angle)))


## An edge can be taken from its side as well: when he comes along it and looks along it or away from it, he plants his feet
## on the wall right below the edge and goes on from there. Whoever comes from above or wants over it lands on top.
func _beside(q: Array, air: bool) -> Array:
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
	if absf(flat.normalized().dot(n)) > 0.92: return ["", "head on"]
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
	return "good" if got[1] is int else got[1]


var _flew := Vector3.ZERO      # how he was moving when he pressed

func _start_hop(through: bool) -> void:
	_flew = h
	_zip_from = global_position; _on_foot = false; state_before = state
	var air := state in [S.AIR, S.DASH]
	_hop_buf = 0.0
	if not through: _launch_buf = 0.0
	_through = through
	_next = []; _next_e = false; _via = []; _route = []
	if state == S.PERCH and _t > FLOW: chain = 0
	_perch = _pick()
	if through:
		var side := _beside(_perch, air)
		if side: _perch = side
	var free := _throw(_perch[0], air) if through else []
	if through and free.is_empty(): # it was marked, so he goes
		free = _throw(_perch[0], air, global_position, 1.0, true) # on with the arc he is in, bent as much as it takes
	if through and free.is_empty(): # gone by now: look again at once, the press is still there
		_perch = []; _through = false; target = []; _old_target = []; _seek_t = 0.0; return
	target = []; _old_target = []
	_land_at = _perch[0]
	_arc = _carry(_perch[0]) if air else 0.0
	if free: # E: one jump gets him there, so that is all he does
		_arc = free[0]; _launch_buf = 0.0
		if not air: h = free[1] * Vector3(1, 0, 1); velocity = free[1]
	else:
		_route = _weave(global_position, _perch[0], air, Vector3(h.x, velocity.y, h.z), state in [S.GROUND, S.ROLL, S.WATER])
	if _route: _via = _route.pop_front(); _arc = 0.0
	if through and not air: rig.load_up = 0.0; rig.fresh_leap()
	if through: sound.play("snap", 0.95 + 0.05 * mini(chain, 5), -9.0)
	else:
		sound.play("snap", 0.95 + 0.05 * mini(chain, 5))
		cam.kick(0.55)
	if _via: _dive_to(_via[0])
	else: _fly(air)
	var c := global_position + Vector3.UP * 0.9
	if not through: fx.ring(c, 1.1, 0.28, Color(1, 0.8, 0.45, 0.9), (_path[3] - global_position).normalized())
	if not air: fx.dust(global_position, 5, 2.0, _ground_col())


## Nothing ever pulls him. The one thing he can do with no surface is throw himself down, so a spot
## well below him is simply where he comes down.
func _just_below(b: Vector3) -> bool:
	var to := b - global_position
	return -to.y > 1.5 and -to.y > (to * Vector3(1, 0, 1)).length()


## Every touch between here and the goal: [touch, touch, ...]. Looks at everything he could reach along the way
## and takes the run of touches that carries his momentum best: ahead when he flies ahead, up walls and trunks
## when the goal is up, never back on himself, and never twice off the ground.
func _weave(start: Vector3, goal: Vector3, air: bool, vel: Vector3, on_ground: bool) -> Array:
	var line := goal - start
	var whole := line.length()
	if whole < 1.0: return []
	var axis := line / whole
	var flat := line * Vector3(1, 0, 1)
	var level := flat.length()
	flat = flat.normalized() if level > 1.0 else Vector3(-sin(facing), 0, -cos(facing))
	var across := flat.cross(Vector3.UP)
	var steep := clampf(axis.y, 0.0, 1.0)
	var fast := clampf(vel.length() / 29.0, 0.0, 1.3) if air else 0.0
	var heading := (vel * Vector3(1, 0.5, 1)).normalized() if fast > 0.1 else axis
	var falls := air and (_arc > 0.0 or _just_below(goal)) # he can come down on it by himself, touches only make it better
	var run := vel * Vector3(1, 0, 1)
	var quick := run.length() if air else 0.0
	var way := run.normalized() if quick > 5.0 else flat
	var turning := way.dot(flat) < 0.2 # the goal is behind him: first down along his way, then back from there
	var nodes := _touchables(start, goal, air, vel)
	var best: Array = []
	var least := _strain(start, goal) if not air or falls else 1e9 # what going without any touch is worth
	# [cost, touches, position, progress, side, has used the ground, length, direction, last was flat]
	var paths: Array = [[0.0, [], start, 0.0, 0.0, on_ground, 0.0, heading, false]]
	for depth in TOUCHES:
		var next: Array = []
		for w: Array in paths:
			for q: Array in nodes:
				var at: Vector3 = q[0]
				var d := at - (w[2] as Vector3)
				var l := d.length()
				if l > (45.0 if depth == 0 and air else 17.0) or (l < 4.5 and not (depth == 0 and air)): continue
				var on := (at - start).dot(axis) / whole
				var reach := d * Vector3(1, 0, 1)
				var gone := reach.length()
				if on > 0.96: continue
				if depth == 0 and air:
					if not turning and on * whole < -0.3: continue
					var f := reach.dot(way)
					if quick > 5.0 and (f < gone * 0.5 or f < minf(maxf(-d.y, 0.0) * 0.45 * minf(quick / 24.0, 1.0), 1e9 if turning else (line * Vector3(1, 0, 1)).length() * 0.45)): continue # momentum does not stop or turn round in the air
				elif on < w[3] + 3.0 / whole or reach.dot(flat) < (gone * 0.3 if steep < 0.75 else -0.4): continue
				var b := at.distance_to(goal)
				if b < 3.0: continue
				if steep < 0.75 and level > 6.0 and (at - start).dot(flat) > level - 0.3: continue # never past it and back
				if falls and depth == 0 and at.y > start.y - 1.0: continue
				var n: Vector3 = q[1]
				var wall := n.y < 0.5
				var out := (goal - at) * Vector3(1, 0, 1)
				if wall and out.length() > 1.5 and n.dot(out.normalized()) < 0.0: continue # it would push him the wrong way
				var dir := d / maxf(l, 0.01)
				var c: float = w[0]
				var bend: float = (w[7] as Vector3).angle_to((dir * Vector3(1, 0.5, 1)).normalized() if depth == 0 else dir)
				if depth == 0 and air: c += fast * bend * bend * 1.30
				elif depth > 0: c += maxf(bend - 1.25, 0.0) * 0.55
				var aside := (at - start).dot(across)
				c += maxf(absf(aside) - 5.0, 0.0) * 0.05
				if depth == 0: c += absf(aside) * 0.035 * fast
				c += maxf(lerpf(start.y, goal.y, clampf(on, 0.0, 1.0)) - at.y - 3.0, 0.0) * (0.015 + 0.05 * steep) # dropping far off the line
				if depth > 0 and steep > 0.25: c += maxf(w[2].y - at.y, 0.0) * 0.10 * steep # going up means up
				if q[3] and w[5]: continue # one push off the ground is all he ever needs
				c += _strain(w[2], at)
				if q[3]: c += 0.12
				else:
					c -= 0.10 + (0.08 if wall else 0.0) + (0.10 if wall and steep > 0.35 else 0.0)
					if depth > 0 and not wall and w[8] and absf(at.y - w[2].y) < 1.5: c += 0.45 # hopping along something flat adds nothing
					var side := signf((at - (w[2] as Vector3)).dot(across))
					if w[4] != 0.0: c += -0.06 if side != w[4] else 0.06
				if q.size() > 4: c -= 0.35 # still right above the spot he jumped off
				var far: float = w[6] + l
				next.append([c, w, q, on, signf((at - (w[2] as Vector3)).dot(across)), far, dir, c + 1.3 * ((far + b) / whole - 1.0), b])
		next.sort_custom(func(x: Array, y: Array) -> bool: return x[7] < y[7])
		paths = []
		var tries := 0
		for x: Array in next:
			if tries >= 22 or paths.size() >= 5: break
			tries += 1
			var w: Array = x[1]
			var q: Array = x[2]
			if not _open(w[2], q[0]): continue
			paths.append([x[0], w[1] + [q], q[0], x[3], x[4], q[3] or w[5], x[5], x[6], q[1].y > 0.5])
			var turn: float = (x[6] as Vector3).angle_to(goal - q[0])
			var sum: float = x[7] + maxf(turn - 1.25, 0.0) * 0.55 + _strain(q[0], goal)
			if sum < least and _open(q[0] + (q[1] as Vector3) * 0.2, goal): least = sum; best = paths[-1][1]
		if paths.is_empty(): break
	if best.is_empty() and air and not falls: # nothing sits well: the closest thing below him still beats a pull
		var last := _ahead_down(goal, way)
		if last: best = [last]
	return best


## How much a single jump asks for: a long or steep one is worth breaking up, a short one is not.
func _strain(a: Vector3, b: Vector3) -> float:
	return maxf(a.distance_to(b) - 14.0, 0.0) * 0.05 + maxf(b.y - a.y - 6.0, 0.0) * 0.06


## Everything he could put a foot on between two points: [position, normal, water, ground, (just left)].
func _touchables(start: Vector3, goal: Vector3, air: bool, vel: Vector3) -> Array:
	var line := goal - start
	var whole := line.length()
	var axis := line / whole
	var flat := (line * Vector3(1, 0, 1)).normalized() if (line * Vector3(1, 0, 1)).length() > 1.0 else Vector3(-sin(facing), 0, -cos(facing))
	var across := flat.cross(Vector3.UP)
	var raw: Array = []
	var stops := clampi(int(whole / 5.0), 1, 7)
	for i in stops:
		var p := start + line * ((i + 1.0) / (stops + 1.0)) + Vector3.UP
		var aims: Array[Vector3] = [Vector3.DOWN * 16.0]
		for k: float in [1.0, -1.0]:
			for dip: float in [0.0, -0.6, -1.5]: aims.append((across * k + Vector3.UP * dip).normalized() * 11.0)
		if axis.y > 0.3: aims.append(flat * 10.0); aims.append((flat + across).normalized() * 10.0); aims.append((flat - across).normalized() * 10.0)
		for a in aims: _feel(raw, p, a)
	if air: # ahead along the way he is flying, a little to either side, then steeper
		var from := start + Vector3.UP * 0.8
		var way := (vel * Vector3(1, 0, 1)).normalized() if (vel * Vector3(1, 0, 1)).length() > 4.0 else flat
		for turn: float in [0.0, 0.3, -0.3, 0.75, -0.75]:
			for slope: float in [0.10, 0.30, 0.55, 0.90]: _feel(raw, from, (way.rotated(Vector3.UP, turn) * cos(slope) - Vector3.UP * sin(slope)) * 45.0)
		for slope: float in [0.45, 0.80]: _feel(raw, from, (flat * cos(slope) - Vector3.UP * sin(slope)) * 45.0)
		_feel(raw, from, Vector3.DOWN * 60.0)
		if _stood and _t < 0.8 and start.distance_to(_stood[0]) < 5.0 and start.y > _stood[0].y - 0.3: raw.append([_stood[0], _stood[1], false, false, true])
	var soft := 0
	for q: Array in world.perches_near(start.lerp(goal, 0.5), whole * 0.5 + 4.0): # treetops are soft, no ray finds them
		if q[1] == World.P.TRUNK or q[3] < 0 or is_same(q, _perch) or soft > 13: continue
		var d: Vector3 = q[0] - start
		var on := clampf(d.dot(axis), 0.0, whole)
		if d.distance_to(axis * on) > 9.0 or not _can_hop(q, q[0] + Vector3.UP * 2.0): continue
		soft += 1
		raw.append([q[0], Vector3.UP, false, false])
	var out: Array = []
	for q: Array in raw:
		var twin := false
		for o: Array in out:
			if o[0].distance_squared_to(q[0]) < 5.0 and (o[1] as Vector3).dot(q[1]) > 0.7: twin = true; break
		if not twin: out.append(q)
	return out


func _feel(into: Array, from: Vector3, reach: Vector3) -> void:
	var hit := _ray(from, from + reach)
	var d := reach.normalized()
	if d.y < -0.05 and from.y > 0.0 and (hit.is_empty() or hit.position.y < 0.0): # the river counts as ground for a moment
		var w := from - d * (from.y / d.y)
		if from.distance_to(w) <= reach.length() and world.height(w.x, w.z) < -0.3:
			into.append([w, Vector3.UP, true, true]); return
	if hit.is_empty(): return
	var q := _stand(hit.position, hit.normal, d)
	if q: into.append([q[0], q[1], q[2], q[1].y > 0.5 and q[0].y < world.height(q[0].x, q[0].z) + 0.7])


## Out of a leap that was heading for a spot, back to plain flying with the speed he really has.
func _let_go() -> void:
	var u := clampf(_t / _path_len, 0.0, 1.0)
	velocity = _path[0].bezier_derivative(_path[1], _path[2], _path[3], u) / _path_len
	h = velocity * Vector3(1, 0, 1)
	_arc = 0.0
	_go(S.AIR)


## Space in the middle of a zigzag: forget the spot, he flies on free with the way he had.
func _break_off() -> void:
	var flat := _hop_v * Vector3(1, 0, 1)
	var up := clampf(_hop_v.y * 0.35, -4.0, 9.0) + 5.0
	if state == S.KICK: # off the surface he is standing on
		var n: Vector3 = _via[1]
		flat = _hop_dir * 22.0 + (n * 9.0 if n.y < 0.5 else Vector3.ZERO)
		up = 12.0
	h = flat.limit_length(26.0)
	velocity = h + Vector3.UP * up
	_let_loose()
	_flip = 0.40
	rig.set_state("flip", 0.05)
	sound.play("flip")
	fx.ring(global_position + Vector3.UP * 0.6, 1.0, 0.28, Color(1, 0.8, 0.45, 0.8), Vector3.UP)


## Shift on the spot: out of the stance and off he runs, where the keys say or where he looks.
func _run_off() -> void:
	var d := _launch_dir()
	if _perch[1] == World.P.TRUNK and d.dot(_n) < 0.3: d = (d - _n * d.dot(_n) + _n * 0.5).normalized()
	h = d * SPRINT
	velocity = h + Vector3.UP * (2.0 if _perch[1] == World.P.TRUNK else 0.0)
	_let_loose()
	if _perch_solid(): _go(S.GROUND)


func _perch_solid() -> bool:
	return not _ray(global_position + Vector3.UP * 0.3, global_position - Vector3.UP * 0.4, 1).is_empty()


## Nothing of the chain is left: no spot, no touches to come, no launch waiting.
func _let_loose() -> void:
	_reset_air()
	_via = []; _route = []; _next = []; _next_e = false; _arc = 0.0
	_through = false; lit = false; chain = 0; charge = 0.0; _holding = false
	_perch = []; target = []; _old_target = []; target_t = 0.0
	_hop_buf = 0.0; _launch_buf = 0.0; _buffer = 0.0; _dash_buf = 0.0
	_wall_cd = 0.20
	_peak = global_position.y
	_go(S.AIR)


## A new target in the middle of a zigzag: the next thing he touches sends him there instead.
func _redirect(q: Array) -> void:
	_perch = q
	_land_at = q[0]
	_next = []; _next_e = false
	target = []; _old_target = []
	_route = _weave(_via[0], q[0], false, Vector3.ZERO, _via[1].y > 0.5 and _via[0].y < world.height(_via[0].x, _via[0].z) + 0.7)
	sound.play("snap", 1.15, -4.0)


## Where his feet go on a surface: [position, normal, water], or nothing if he cannot stand on it.
func _stand(p: Vector3, n: Vector3, d: Vector3, wet := false) -> Array:
	if n.dot(d) > 0.0: n = -n
	if n.y < -0.2: return []
	if n.y < 0.5: # a wall: sideways on it
		n = Vector3(n.x, 0, n.z).normalized()
		return [p + n * 0.42 - Vector3.UP * 0.5, n, false]
	if not wet and not _ray(p + Vector3.UP * 0.1, p + Vector3.UP * 1.6).is_empty(): return []
	return [p, Vector3.UP, wet]


func _open(a: Vector3, b: Vector3) -> bool:
	var end := b + Vector3.UP * 0.9
	var block := _ray(a + Vector3.UP * 0.9, end)
	return block.is_empty() or end.distance_to(block.position) < 1.5


## The surface his own momentum brings him to: down along the way he is flying, never back.
func _ahead_down(goal: Vector3, way: Vector3) -> Array:
	var from := global_position + Vector3.UP * 0.8
	var spare := []
	var span := (goal - global_position) * Vector3(1, 0, 1)
	for slope: float in [0.75, 0.60, 0.95, 0.45, 1.10, 0.30, 1.25, 1.40, 1.50]:
		for turn: float in [0.0, 0.25, -0.25]:
			var d := way.rotated(Vector3.UP, turn) * cos(slope) - Vector3.UP * sin(slope)
			var got: Array = []
			_feel(got, from, d * 110.0)
			if got.is_empty(): continue
			var n: Vector3 = got[0][1]
			if n.y < 0.5: continue
			var there: Vector3 = (got[0][0] - global_position) * Vector3(1, 0, 1)
			if way.dot(span) > 0.0 and there.dot(span.normalized()) > span.length() * 0.9: continue # past the goal means coming back
			if _open(got[0][0] + n * 0.2, goal): return got[0]
			if spare.is_empty(): spare = got[0]
	return spare


## Can the leap he is already in carry him there by itself? Gives the flight time, 0 if it cannot.
func _carry(b: Vector3) -> float:
	var to := b - global_position
	var flat := to * Vector3(1, 0, 1)
	if h.length() < 12.0 or flat.length() < 4.0 or h.angle_to(flat) > 0.45: return 0.0
	var time := flat.length() / clampf(h.length() * 1.3, 24.0, 46.0)
	var g := 2.0 * (velocity.y * time - to.y) / (time * time)
	if g < 6.0 or g > 75.0: return 0.0
	var was := global_position + Vector3.UP * 0.9
	for i in 3:
		var t := time * (i + 1.0) / 4.0
		var at := global_position + Vector3.UP * (0.9 + velocity.y * t - 0.5 * g * t * t) + flat * (t / time)
		if not _ray(was, at).is_empty(): return 0.0
		was = at
	return time


## The single real jump that ends on b: [time, speed at the start], or nothing if physics or something solid says no.
## In the air he goes on with the speed he has: only as much steering and falling as a body could do.
## With something under his feet he can push off as hard as it takes.
const STEER := 37.0
func _throw(b: Vector3, air: bool, a := global_position, slack := 1.0, sure := false) -> Array:
	var to := b - a
	var flat := to * Vector3(1, 0, 1)
	var far := flat.length()
	if far < (1.0 if sure else 4.0): return []
	var now := velocity if state == S.HOP else Vector3(h.x, velocity.y, h.z)
	var run := now * Vector3(1, 0, 1)
	if air and (run.length() < 8.0 or run.dot(flat) < 0.0): return []
	var ways := []
	for s: float in ([1.0, 1.07, 0.93, 1.14, 0.86, 1.21, 0.79, 0.73] if air else [32.0, 27.0, 36.0, 23.0, 39.0, 18.0]):
		var time := far / (run.length() * s if air else s)
		if time > (2.4 if sure else 2.1) or (time < 0.21 and not sure): continue
		var start := now if air else flat / time + Vector3.UP * clampf(to.y / time + 21.3 * time, 9.5, 40.0)
		var g := 2.0 * (start.y * time - to.y) / (time * time)
		var pull := 2.0 * (flat - start * Vector3(1, 0, 1) * time) / (time * time)
		if g < 21.0 / slack or g > 71.0 * minf(slack, 1.2) or pull.length() > STEER * slack:
			if not sure: continue
		ways.append([absf(g - LEAP_GRAV) / 20.0 + pull.length() / STEER, time, start, g, pull])
	ways.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in mini(ways.size(), 2 if air else 4):
		var time: float = ways[i][1]
		var was := a + Vector3.UP * 0.9
		var open := true
		for k in 7:
			var t := time * (0.94 if k == 6 else (k + 1.0) / 7.0)
			var at: Vector3 = a + Vector3.UP * 0.9 + ways[i][2] * t + (ways[i][4] - Vector3.UP * ways[i][3]) * 0.5 * t * t
			if not sure and not _ray(was, at).is_empty(): open = false; break
			was = at
		if open: return [time, ways[i][2]]
	return []


## One leg of a zigzag: head first to the next surface.
func _dive_to(b: Vector3) -> void:
	var a := global_position
	var d := a.distance_to(b)
	_path_len = clampf(d / (DIVE + 3.0 * mini(_route.size(), 5)), 0.06, 0.85) # the longer the run of touches, the quicker he takes them
	var v := (h + Vector3.UP * clampf(velocity.y, -20.0, 4.0)).limit_length(28.0)
	var push := Vector3.UP * (0.3 + d * 0.025 if _through else 0.8 + d * 0.07) if state not in [S.AIR, S.DASH] else Vector3.ZERO
	_path = [a, a + v * _path_len * 0.33 + push, b.lerp(a, 0.25) + _via[1] * minf(d * 0.08, 1.2), b]
	_measure()
	_path_len = maxf(_path_len, _marks[16] / 90.0) # a long bend takes its time
	_go(S.HOP)
	var flat := (b - a) * Vector3(1, 0, 1)
	if flat.length() > 1.0: _hop_dir = flat.normalized()
	elif h.length() > 1.0: _hop_dir = h.normalized()
	h = flat.limit_length(1.0) * minf(flat.length() / _path_len, 34.0)
	velocity = (b - a) / _path_len
	rig.hop_len = _path_len
	rig.hop_tilt = (b - a).normalized().y * 50.0
	_lean_into(b - a)


## Measures the curve, so distance along it can follow the clock.
func _measure() -> void:
	_marks.resize(17)
	var was: Vector3 = _path[0]
	var sum := 0.0
	for i in 17:
		var q: Vector3 = _path[0].bezier_interpolate(_path[1], _path[2], _path[3], i / 16.0)
		sum += q.distance_to(was); was = q
		_marks[i] = sum


func _along(u: float) -> Vector3:
	var want := u * _marks[16]
	var i := 1
	while i < 16 and _marks[i] < want: i += 1
	var f := (i - 1 + clampf((want - _marks[i - 1]) / maxf(_marks[i] - _marks[i - 1], 0.0001), 0.0, 1.0)) / 16.0
	return _path[0].bezier_interpolate(_path[1], _path[2], _path[3], f)


## The flight that ends on the marked spot.
func _fly(air: bool) -> void:
	var a := global_position
	var b: Vector3 = _perch[0]
	var flat := (b - a) * Vector3(1, 0, 1)
	_hop_dir = flat.normalized() if flat.length() > 0.5 else Vector3(-sin(facing), 0, -cos(facing))
	if _perch[1] == World.P.TRUNK: # land on the side of the trunk, alternating left and right
		var right := _hop_dir.cross(Vector3.UP)
		var out: Vector3 = _perch[4]
		if _perch.size() > 5: _hop_dir = (_hop_dir - out * _hop_dir.dot(out)).normalized(); right = _hop_dir.cross(Vector3.UP) # a wall: he runs in along it
		var want := right.dot(_launch_dir()) if _through else 0.0 # E: the side he wants to go on to
		_hop_side = (-signf(want) if absf(want) > 0.2 else -_hop_side) if out == Vector3.ZERO else (-1.0 if out.dot(right) > 0.0 else 1.0)
		_n = right * -_hop_side if out == Vector3.ZERO else out
		b += _n * (float(_perch[2]) + 0.42) - Vector3.UP * 0.5
	_land_at = b
	var d := a.distance_to(b)
	_path_len = clampf(d / (HOP_SPEED + 3.0 * mini(chain, 5)), 0.14, 0.50 if _via.is_empty() else 0.62) if _through or not _via.is_empty() else clampf(d / Q_SPEED, 0.16, 0.55)
	var v := Vector3(h.x, maxf(velocity.y, -12.0 if air else 0.0), h.z).limit_length(28.0)
	var lift := 0.0 if air else (1.6 + d * 0.14 if _through else 0.8 + d * 0.07) # with nothing to push off, he can only go down
	if not air and _arc <= 0.0 and not _open(a, b): lift += 7.0 # over the ridge in front of him
	_path = [a, a + v * _path_len * 0.30 + Vector3.UP * lift, b - _hop_dir * minf(d * 0.22, 4.0) + Vector3.UP * (0.3 if _perch[1] == World.P.TRUNK else (0.7 if air else 3.4 if _through else 1.8)), b]
	if _arc > 0.0: # the leap goes on: his own speed, a real falling curve
		_path_len = _arc
		var g := 2.0 * (velocity.y * _arc - (b.y - a.y)) / (_arc * _arc)
		var over := (b - a) * Vector3(1, 0, 1) / _arc
		var into := h if _through else over # E: starts with exactly the speed he has and bends evenly
		_path = [a, a + (into + Vector3.UP * velocity.y) * _arc / 3.0, b - (over * 2.0 - into + Vector3.UP * (velocity.y - g * _arc)) * _arc / 3.0, b]
	_measure()
	if _arc <= 0.0: _path_len = maxf(_path_len, _marks[16] / 74.0)
	_via = []
	_flip = 0.0
	_go(S.HOP)
	if _arc > 0.0 and _through and air: _t = get_physics_process_delta_time() # not even one tick of standing still
	h = _hop_dir * minf(d / _path_len, 60.0 if _arc > 0.0 and _through else 34.0)
	velocity = h
	rig.hop_len = _path_len
	rig.hop_tilt = clampf((b - a).normalized().y * 50.0, -50.0, 30.0)
	_lean_into(b - a)


## Feet on the surface: one hard push and he is off to the marked spot.
func _kick_off() -> void:
	velocity = Vector3.ZERO
	if _t < KICK: return
	var n: Vector3 = _via[1]
	var at: Vector3 = global_position + (Vector3.UP * 0.05 if n.y > 0.5 else Vector3.UP * 0.6 - n * 0.38)
	h = _hop_dir * 22.0 + (n * 14.0 if n.y < 0.5 else Vector3.ZERO)
	velocity = h
	var more := not _route.is_empty()
	if more:
		_via = _route.pop_front()
		_dive_to(_via[0])
	else:
		var last := _throw(_perch[0], false) if _through else []
		if last: _arc = last[0]; velocity = last[1]; h = velocity * Vector3(1, 0, 1) # E: off the touch in one real arc
		_fly(false)
	cam.kick(0.35 if more else 0.8) # many touches in a row must not shake the view
	sound.play("leap", 1.18, -8.0 if more else -4.0)
	fx.ring(at, 1.3, 0.30, Color(1, 0.8, 0.45, 0.95), n)


func _touch_down() -> void:
	_on_foot = true
	kicks += 1
	_go(S.KICK)
	var n: Vector3 = _via[1]
	var to: Vector3 = ((_route[0][0] if _route else _perch[0]) - global_position) * Vector3(1, 0, 1)
	if to.length() > 0.5: _hop_dir = to.normalized()
	h = _hop_dir * 20.0 # keeps the camera and scarf moving through the touch
	velocity = Vector3.ZERO
	_peak = global_position.y
	var right := _hop_dir.cross(Vector3.UP)
	rig.side = -1.0 if n.dot(right) > 0.0 else 1.0
	rig.kick_lean = Vector2(0, 0) if n.y > 0.5 else Vector2(absf(n.dot(right)), n.dot(_hop_dir))
	cam.kick(-0.15 if _route else -0.35)
	if _via[2]:
		fx.splash(Vector3(global_position.x, 0, global_position.z), 0.6)
		sound.play("splash", 1.2)
	else:
		fx.dust(global_position + (Vector3.ZERO if n.y > 0.5 else Vector3.UP * 0.6 - n * 0.38), 9, 3.0, _ground_col(), n)
		sound.play("thunk", 1.25, -2.0)


func _hop() -> void:
	var u := clampf(_t / _path_len, 0.0, 1.0)
	var was := global_position
	global_position = _path[0].bezier_interpolate(_path[1], _path[2], _path[3], u) if _arc > 0.0 else _along(lerpf(u, u * u, 0.4 if _via.is_empty() else 0.15))
	if _arc > 0.0: velocity = _path[0].bezier_derivative(_path[1], _path[2], _path[3], u) / _path_len # what the pose follows
	if u > 0.0 and u < 1.0: _hop_v = (global_position - was) / get_physics_process_delta_time()
	if u < 1.0: return
	_reset_air() # he touches something: the one bounce in the air is his again
	if _via: _touch_down(); return
	_go(S.PERCH)
	_pushing = true
	h = Vector3.ZERO; velocity = Vector3.ZERO
	stamina = STAMINA
	_peak = global_position.y
	rig.side = _hop_side
	cam.kick(-0.25 if _through else -0.55)
	sound.play("thunk", randf_range(0.92, 1.08))
	var up := _n if _perch[1] == World.P.TRUNK else Vector3.UP
	_stood = [global_position, up]
	if _perch[1] == World.P.TOP or _perch.size() > 5: fx.dust(global_position, 7, 2.2, Color("d8c9ae"))
	else:
		sound.play("rustle", randf_range(0.9, 1.1))
		_leaves(14, _hop_dir * 3.0)
	var at := global_position + (Vector3.UP * 0.65 - _n * 0.36 if _perch[1] == World.P.TRUNK else Vector3.UP * 0.06)
	fx.ring(at, 0.8 if _perch[1] == World.P.TRUNK else 1.3, 0.34, Color(1, 0.8, 0.45, 0.9), up)


func _leaves(amount: int, push: Vector3) -> void:
	for i in amount:
		var o := Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1))
		fx.puff(global_position + o * 0.7, o * randf_range(1.5, 4.5) + push, randf_range(0.035, 0.075), randf_range(0.5, 1.1), [Color("6f9a3a"), Color("8fb04a"), Color("55803a")].pick_random())


## Waiting on the spot with loaded legs. E launches, Q zips to the next marked spot, jump hops off, roll drops down.
func _hold_perch() -> void:
	velocity = Vector3.ZERO
	h = Vector3.ZERO
	if _through and _t >= LOAD and not _loading(): _leap(); return
	if _next and _t >= TOUCH:
		var e := _next_e
		target = _next; target_t = 9.0
		_start_hop(false)
		if e: _go_on()
		return
	if not locked and _t > 0.03 and (Input.is_action_just_pressed("sprint") or (_sprint and _wish.length() > 0.3 and not _pushing)): _run_off(); return
	_pushing = _wish.length() > 0.3
	if _buffer > 0.0:
		h = _wish * 8.0
		_jump(); return
	if not locked and Input.is_action_just_pressed("roll"):
		h = _n * 2.0 if _perch[1] == World.P.TRUNK else _launch_dir() * 3.0
		velocity = h
		_go(S.AIR)


func _launch_dir() -> Vector3:
	return _wish.normalized() if _wish.length() > 0.2 else Vector3(-sin(cam.yaw), 0, -cos(cam.yaw))


## Bends a launch around whatever stands right in front, so a big jump never dies on a trunk.
func _clear_dir(d: Vector3, up: float) -> Vector3:
	var best := d
	var room := 0.0
	for a: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.15, -1.15, 1.6, -1.6]:
		var c := d.rotated(Vector3.UP, a)
		var side := c.cross(Vector3.UP) * 0.38
		var free := 5.0
		for o: Vector3 in [Vector3.UP * 0.3, Vector3.UP * 1.0 + side, Vector3.UP * 1.0 - side, Vector3.UP * 1.7]:
			var from := global_position + o
			var hit := _ray(from, from + (c * LEAP + Vector3.UP * up * 0.75).normalized() * 5.0)
			if not hit.is_empty(): free = minf(free, from.distance_to(hit.position))
		if free > 4.9: return c
		if free > room + 0.5: room = free; best = c
	return best


func _leap() -> void:
	var d := _launch_dir()
	if _perch[1] == World.P.TRUNK and d.dot(_n) < 0.25: d = (d - _n * d.dot(_n) + _n * 0.25).normalized()
	chain += 1
	var k := mini(chain - 1, 5)
	var up := clampf(LEAP_UP + (cam.pitch + 0.16) * 16.7, 25.0, 37.0)
	d = _clear_dir(d, up)
	_hop_buf = 0.0; _launch_buf = 0.0; _through = false
	var big := charge * charge * (3.0 - 2.0 * charge)
	charge = 0.0; _held = 0.0; _holding = false # one press, one launch
	h = d * (LEAP + 0.95 * k) # a held E leans back: all of it goes into height, so he gets to look around
	velocity = h + Vector3.UP * (up + 20.0 * big)
	_left_y = global_position.y
	_reset_air()
	_double = false # the push came from the spot, there is no second one up in the air
	_go(S.AIR)
	_leaping = true
	_wall_cd = 0.25
	_since_land = 0.0
	_leaps += 1
	rig.leap_style = 0 # no twisting or flipping on the way
	rig.load_up = big; rig.fresh_leap()
	sound.play("leap", 0.95 + 0.04 * k - 0.25 * big, 2.0 * big)
	if k > 0 and sound.music_on: sound.play("chime", [1.0, 1.122, 1.335, 1.498, 1.682, 2.0][k], -11.0)
	cam.kick(maxf(0.8 if k == 0 else 0.25, 0.9 * big)) # the first one is a burst, after that it flows
	var c := global_position + Vector3.UP * 0.4
	if big > 0.4: fx.ring(c, 3.4 * big, 0.5, Color(1, 0.9, 0.7, 0.8), Vector3.UP); fx.dust(global_position, 10, 5.0 * big, _ground_col())
	fx.ring(c, 1.7 + 0.2 * k, 0.36, Color(1, 0.8, 0.45, 0.95), velocity.normalized())
	for i in 12 + 3 * k: fx.ember(c + Vector3(randf_range(-.4, .4), randf_range(-.4, .4), randf_range(-.4, .4)), -d * randf_range(1, 8) + Vector3.UP * randf_range(-3, 1), 0.045, 0.5)
	if _perch[1] == World.P.TOP or _perch.size() > 5: fx.dust(global_position, 8, 3.2, Color("d8c9ae"))
	else: _leaves(18, -d * 4.0)


func _roll(dt: float) -> void:
	h = h.normalized() * maxf(move_toward(h.length(), 11.0, 10.0 * dt), 10.5)
	if _wish.length() > 0.2: h = h.slerp(_wish.normalized() * h.length(), 5.0 * dt)
	velocity = Vector3(h.x, -3.0, h.z)
	if _buffer > 0.0: _jump(); return
	_step_up(dt)
	move_and_slide()
	if not is_on_floor(): _peak = global_position.y; velocity.y = 0.0; _go(S.AIR)
	elif _t > 0.40: _go(S.GROUND)


## Nothing but water under him: no quay, no boat, no beach.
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
	velocity = Vector3(h.x, clampf(-global_position.y * 20.0, 0.0, 2.5), h.z) # comes up out of the shallows instead of sticking to the bottom
	if _buffer > 0.0:
		_water_cd = 0.15; fx.splash(global_position, 0.3); _jump(); return
	_step_up(dt)
	move_and_slide()
	if state != S.WATER: return
	if _obstacle(): return
	var deep := world.height(global_position.x, global_position.z)
	if deep > -0.04: _peak = global_position.y; _go(S.GROUND); return
	if is_on_floor() and deep < -0.25 and global_position.y > -0.02: _peak = global_position.y; _go(S.AIR); return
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


func _land() -> void:
	var drop := _peak - global_position.y
	var hard := clampf((drop - 1.0) / 16.0, 0.0, 1.0)
	_peak = global_position.y
	_since_land = 0.0
	rig.land(hard)
	sound.play("land", 1.15 - hard * 0.45)
	fx.dust(global_position, 5 + int(hard * 12), 1.4 + hard * 4.0, _ground_col())
	if hard > 0.35:
		fx.ring(global_position + Vector3.UP * 0.05, 1.0 + hard * 2.0, 0.4, Color(1, 0.94, 0.8, 0.6))
		cam.kick(-hard)
	if lit and _holding and charge > 0.0 and state != S.WATER: # came down with E held: the ground will do
		_perch = [global_position, World.P.TOP, 0.0, -1, Vector3.ZERO]
		_leap()
		return
	_go(S.GROUND)
	if hard > 0.42 and h.length() > 5.0 and _wish.length() > 0.3: # big drops turn into a roll
		_go(S.ROLL); sound.play("roll")
	elif hard > 0.42: h *= 0.25


func _ground_col() -> Color:
	var p := global_position
	if p.y > world.height(p.x, p.z) + 0.6: return Color("d8c9ae")
	var m := world.mask.get_pixel(clampi(int((p.x + 600) / 3), 0, 400), clampi(int((p.z + 600) / 3), 0, 400))
	return Color("8fae6a") if m.g > 0.5 else Color("cdb48d")


func _on_step(_side: int) -> void:
	var foot: Vector3 = rig.socket("footR" if _side > 0 else "footL")
	match state:
		S.GROUND:
			sound.play("step", randf_range(0.92, 1.1), -10.0 + h.length() * 0.4)
			if h.length() > 11.0: fx.dust(foot - Vector3.UP * 0.05, 2, 1.0, _ground_col())
		S.WATER:
			fx.water_step(Vector3(foot.x, 0, foot.z), h)
			fx.glow_step(Vector3(foot.x, 0, foot.z), Vector3.UP)
			sound.play("splash", randf_range(1.25, 1.7), -7.0)
		S.CLIMB, S.WALLRUN:
			fx.glow_step(foot, _n)
			sound.play("step", randf_range(1.1, 1.3), -5.0)


# ------------------------------------------------------------ drawing
var _lag := 0.0       # how far his body still is behind the way he is facing. Only for show.
var _step := -1.0
var _step_from := 0.0
var _step_by := 0.0
var _step_wait := 0.0
var _step_two := false

## Waiting on a spot he follows the camera like a person: eyes and head first, then the shoulders, and when that is
## not enough he steps round on his feet. Everywhere else the body goes where he is going.
var _under := Vector3.UP

## Over a bump or down a steep hill his feet leave the ground for a moment. That is still running, not falling.
func _still_running() -> bool:
	if not _ran_off or state != S.AIR or _t > 1.6 or _flip > 0.0: return false
	var hit := _ray(shown + Vector3.UP * 0.4, shown - Vector3.UP * 1.1)
	if hit.is_empty() or hit.normal.y < 0.34: return false
	_under = hit.normal
	return true


func _turn_body(want: float, dt: float) -> void:
	var crouched: bool = state == S.PERCH and _perch[1] != World.P.TRUNK and _t > 0.10 and not _through
	if crouched:
		var body := _step_from
		if _step_wait < 0.0: body = facing + _lag; _step_from = body; _step_wait = 0.0
		var rest := wrapf(want - body, -PI, PI)
		if _step >= 0.0:
			_step_by += wrapf(want - _step_from - _step_by, -PI, PI) # he goes on to wherever the camera is by now
			_step += dt / lerpf(0.26, 0.44, clampf(absf(_step_by) / PI, 0.0, 1.0))
			body = _step_from + _step_by * smoothstep(0.0, 1.0, _step)
			if _step > 0.5 and not _step_two: _step_two = true; sound.play("step", randf_range(1.1, 1.3), -13.0)
			if _step >= 1.0: _step = -1.0; _step_from = body; _step_wait = 0.0
		else:
			_step_wait = _step_wait + dt if absf(rest) > 0.30 else 0.0
			if absf(rest) > 0.95 or _step_wait > 1.1:
				_step = 0.0; _step_two = false; _step_from = body; _step_by = rest
				sound.play("step", randf_range(1.0, 1.2), -12.0)
		_lag = wrapf(body - facing, -PI, PI)
		rig.step_dir = signf(_step_by)
	else:
		_step = -1.0; _step_wait = -1.0
		_lag *= exp(-dt * 24.0)
	rig.step_u = _step
	var rise := Vector2.ZERO
	var n := Vector3.ZERO
	if state in [S.GROUND, S.ROLL] and is_on_floor(): n = get_floor_normal()
	elif _still_running(): n = _under
	if n.y > 0.33:
		var a := facing + _lag
		rise = Vector2(-n.dot(Vector3(cos(a), 0, -sin(a))), -n.dot(Vector3(-sin(a), 0, -cos(a)))) / n.y
	rig.slope = rig.slope.lerp(rise.limit_length(1.7), 1.0 - exp(-dt * 11.0))
	if dt > 0.0: rig.swing = lerpf(rig.swing, clampf(wrapf(cam.yaw - _cam_was, -PI, PI) / dt, -7.0, 7.0), 1.0 - exp(-dt * 12.0))
	_cam_was = cam.yaw
	var to := Vector2(rad_to_deg(wrapf(cam.yaw - facing - _lag, -PI, PI)), rad_to_deg(cam.pitch + 0.16))
	if target and target[0].distance_to(shown) > 2.0: # the spot he would go to next
		var d: Vector3 = target[0] - shown - Vector3.UP * 1.3
		to = Vector2(rad_to_deg(wrapf(atan2(-d.x, -d.z) - facing - _lag, -PI, PI)), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))
	if _stands: # the same, seen from somebody who stands on the wall
		var ahead: Vector3 = target[0] - shown if target else Basis(Vector3.UP, cam.yaw) * Basis(Vector3.RIGHT, cam.pitch) * Vector3.FORWARD
		var mine := Basis(Vector3.UP, facing + _lag)
		var own: Vector3 = (mine * Basis(Quaternion(Vector3.UP, mine.inverse() * _n))).inverse() * ahead.normalized()
		to = Vector2(rad_to_deg(atan2(-own.x, -own.z)), maxf(rad_to_deg(asin(clampf(own.y, -1.0, 1.0))), -10.0))
	if absf(to.x) > 115.0: to = Vector2.ZERO # behind him: he does not twist his neck off
	rig.look = Vector2(clampf(to.x, -72.0, 72.0), clampf(to.y, -30.0, 38.0))


func _process(dt: float) -> void:
	shown = _prev.lerp(global_position, Engine.get_physics_interpolation_fraction())
	var sp := h.length()
	var want := facing
	match state:
		S.CLIMB: want = atan2(-_faces.x, -_faces.z) if _stands and _faces else atan2(_n.x, _n.z)
		S.WALLRUN: want = atan2(-_run_dir.x, -_run_dir.z)
		S.VAULT: want = atan2(-_after.x, -_after.z)
		S.HOP, S.KICK:
			want = atan2(-_hop_dir.x, -_hop_dir.z)
			if _arc > 0.0 and state == S.HOP and _path_len - _t > 0.12 and Vector2(velocity.x, velocity.z).length() > 6.0: want = atan2(-velocity.x, -velocity.z) # an arc: he looks along the bend
		S.PERCH:
			var ld := _hop_dir if _perch[1] == World.P.TRUNK else _launch_dir()
			want = atan2(-ld.x, -ld.z)
		_: if sp > 0.4: want = atan2(-h.x, -h.z)
	if state == S.GROUND and _skid > 0.0: want = facing
	facing = lerp_angle(facing, want, 1.0 - exp(-dt * (22.0 if state in [S.CLIMB, S.WALLRUN, S.DASH, S.HOP, S.KICK] else 14.0)))
	var tr := 0.0
	var over := velocity * Vector3(1, 0, 1) if state == S.HOP and _arc > 0.0 else h
	if sp > 3.0 and over.length() > 3.0 and _last_h.length() > 3.0 and dt > 0.0: tr = _last_h.signed_angle_to(over, Vector3.UP) / dt * clampf(sp / SPRINT, 0.2, 1.0)
	_turn = lerpf(_turn, clampf(tr, -4.0, 4.0), 1.0 - exp(-dt * 9.0))
	_accel = lerpf(_accel, clampf((sp - _last_h.length()) / maxf(dt, 0.001), -40.0, 40.0), 1.0 - exp(-dt * 8.0))
	_last_h = over
	_turn_body(want, dt)
	rig.global_position = shown
	rig.rotation = Vector3(0, facing + _lag, 0)
	rig.speed = sp if state != S.CLIMB else _slide.length() if _stands else velocity.y + 5.0
	rig.vy = velocity.y
	rig.turn = _turn
	rig.accel = _accel
	rig.world_vel = velocity if state != S.VAULT else _after
	rig.near = _path_len - _t if state == S.HOP and _arc > 0.0 else 9.0
	if state == S.HOP and _arc > 0.0: # the end of an arc: he points where he is really heading, and tucks right before he lands
		rig.hop_len = minf(rig.hop_len, 0.26); rig.hop_tilt = clampf(velocity.normalized().y * 40.0, -40.0, 30.0)
	match state:
		S.GROUND:
			if _skid > 0.0: rig.set_state("skid", 0.06)
			elif sp > 0.7: rig.set_state("move", 0.10)
			else: rig.set_state("idle", 0.20)
		S.WATER: rig.set_state("move" if sp > 0.7 else "idle", 0.08 if sp > 0.7 else 0.20)
		S.AIR:
			if _ride >= 0.0: rig.set_state("perch", 0.05)
			elif _hug > 0.0 or _hit_t > 0.0: rig.set_state("wallhit", 0.04)
			elif _thrown and _flip <= 0.0 and velocity.y > -16.0: rig.set_state("leap", 0.05)
			elif _still_running() and sp > 0.7: rig.set_state("move", 0.10)
			elif _flip > 0.0: rig.set_state("flip", 0.05)
			elif _leaping and velocity.y > -18.0: rig.set_state("leap", 0.05)
			elif velocity.y > -2.0: rig.set_state("jump", 0.09)
			elif velocity.y < -24.0: rig.set_state("dive", 0.35)
			else: rig.set_state("fall", 0.24)
		S.WALLRUN: rig.set_state("wallrun", 0.10)
		S.CLIMB: rig.set_state("wallhit" if _hit_t > 0.0 else ("climb" if _faces == Vector3.ZERO else "wallrun") if _stands and _slide.length() > 7.0 else "wallstand" if _stands else "climb", 0.10)

		S.DASH: rig.set_state("dash", 0.04)
		S.ROLL: rig.set_state("roll", 0.05)
		S.VAULT: rig.set_state("flip" if _path_flip else "vault", 0.06)
		S.HOP: rig.set_state("leap" if _arc > 0.0 and (_path_len - _t > 0.26 or rig.whole_arc()) else "hop" if _via.is_empty() else "swoop", 0.05 if _arc <= 0.0 else 0.10)
		S.KICK: rig.set_state("kick", 0.03)
		S.PERCH: rig.set_state("trunk" if _perch[1] == World.P.TRUNK else "perch", 0.055)
	rig.over_edge = state == S.VAULT
	rig.wind = _ride >= 0.0; rig.soar = _thrown and _flip <= 0.0 and state == S.AIR
	_hit_t -= dt
	if _ride >= 0.0: var u := _ride / RIDE; rig.brace = sin(PI * clampf(u * 0.9 + 0.1, 0.0, 1.0))
	elif _hit_t > 0.0 or _hug > 0.0: rig.brace = lerpf(rig.brace, 0.35, 1.0 - exp(-dt * 9.0))
	else: rig.brace = lerpf(rig.brace, 0.0, 1.0 - exp(-dt * 14.0))
	rig.hit_n = Basis(Vector3.UP, facing + _lag).inverse() * (_n if _stands else _hit_n)
	var bend := 0.0
	if _through and _perch and _perch[1] != World.P.TRUNK and (state == S.PERCH or state == S.HOP and _arc > 0.0 and _path_len - _t < 0.40):
		var came := _hop_dir if state == S.PERCH else velocity * Vector3(1, 0, 1)
		if came.length() > 0.5: bend = clampf(came.signed_angle_to(_launch_dir(), Vector3.UP) / 1.1, -1.0, 1.0)
	elif state == S.AIR and _leaping: bend = rig.into_next * (1.0 - smoothstep(0.0, 0.25, _t))
	rig.into_next = lerpf(rig.into_next, bend, 1.0 - exp(-dt * 11.0))
	rig.animate(dt)
	_show_twin(dt)
	if _stands: _wall_flames(dt)
	elif state == S.WATER: _water_feet(dt)
	var fast := clampf((sp - 12.0) / 5.0, 0.0, 1.0) if state in [S.GROUND, S.AIR, S.DASH, S.WATER, S.HOP, S.KICK] else 0.0
	var wall := 1.0 if state in [S.WALLRUN, S.CLIMB] and velocity.y > -2.0 or state == S.WATER and sp > 6.0 else 0.0
	fx.trails([rig.socket("handR"), rig.socket("handL"), rig.socket("footR"), rig.socket("footL")], [fast, fast, wall, wall], dt)
	RenderingServer.global_shader_parameter_set("player_pos", shown)
