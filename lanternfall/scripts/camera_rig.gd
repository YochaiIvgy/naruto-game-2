class_name CameraRig
extends Node3D
## Low, close chase camera that opens up with speed.

var player: Player
var cam: Camera3D
var yaw := 0.0
var pitch := -0.16
var sensitivity := 0.0024
var _focus := Vector3.ZERO
var _dist := 4.2
var _hit := 9.0
var _fov := 64.0
var _roll := 0.0
var _kick := 0.0
var _dip := 0.0
var _still := 0.0
var _flow := 0.0 # speed as the view feels it: a touch between two leaps does not stop it
var speed_mat: ShaderMaterial


func _ready() -> void:
	cam = Camera3D.new()
	cam.far = 1700.0
	cam.near = 0.08
	add_child(cam)
	cam.current = true
	var ink := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var im := ShaderMaterial.new()
	im.shader = load("res://shaders/ink.gdshader")
	im.render_priority = -100
	q.material = im
	ink.mesh = q
	ink.extra_cull_margin = 16000.0
	ink.position.z = -1
	cam.add_child(ink)


func world_3d_ready(p: Player) -> void:
	player = p


func snap() -> void:
	_focus = player.shown + Vector3.UP * 1.25


func kick(v: float) -> void:
	if v > 0.0: _kick = v
	else: _dip = -v


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * sensitivity
		pitch = clampf(pitch - e.relative.y * sensitivity, -1.25, 1.0)
		_still = 0.0


func update(dt: float) -> void:
	var look := Input.get_vector("look_l", "look_r", "look_u", "look_d", 0.15)
	if look.length() > 0.01:
		yaw -= look.x * absf(look.x) * 3.4 * dt
		pitch = clampf(pitch - look.y * absf(look.y) * 2.4 * dt, -1.25, 1.0)
		_still = 0.0
	_still += dt
	var sp := player.h.length()
	_flow = maxf(sp, move_toward(_flow, 0.0, dt * 9.0)) if player.lit else sp
	sp = _flow
	var climbing: bool = player.state == Player.S.CLIMB
	if _still > 0.9 and sp > 4.0 and not climbing: # drift in behind the hero
		var off := angle_difference(yaw, atan2(-player.h.x, -player.h.z))
		if absf(off) < 2.4: yaw += off * minf(1.0, dt * 1.1) * clampf(sp / 14.0, 0.3, 1.0)
	var fast := clampf((sp - 7.0) / 11.0, 0.0, 1.0)
	_kick = move_toward(_kick, 0.0, dt * 2.8)
	_dip = move_toward(_dip, 0.0, dt * 3.2)
	var goal := player.shown + Vector3.UP * (1.30 - 0.18 * fast) + player.h * 0.045
	var k := 1.0 - exp(-dt * 16.0)
	_focus.x = lerpf(_focus.x, goal.x, k)
	_focus.z = lerpf(_focus.z, goal.z, k)
	_focus.y = lerpf(_focus.y, goal.y, 1.0 - exp(-dt * (11.0 if absf(goal.y - _focus.y) < 1.6 else 20.0)))
	var want := 3.05 + 0.75 * fast + (1.3 if climbing else 0.0) + (0.5 if player._leaping or player.state in [Player.S.HOP, Player.S.KICK, Player.S.PERCH] else 0.0) + _kick * 0.7
	_dist = lerpf(_dist, want, 1.0 - exp(-dt * 4.0))
	var tilt := 0.0
	if player.state == Player.S.WALLRUN: tilt = player.rig.side * 0.10
	_roll = lerpf(_roll, tilt + clampf(player._turn, -3, 3) * 0.010, 1.0 - exp(-dt * 6.0))
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var f := _focus - Vector3.UP * _dip * 0.45
	var dir := b.z
	f += b.x * 0.22 * (1.0 - fast)
	var sh := SphereShape3D.new()
	sh.radius = 0.24
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.transform = Transform3D(Basis.IDENTITY, f)
	q.motion = dir * _dist
	q.exclude = [player.get_rid()]
	if player._leaping or player.state in [Player.S.HOP, Player.S.KICK, Player.S.PERCH]: q.collision_mask = 1
	var fr := get_world_3d().direct_space_state.cast_motion(q)
	var room := _dist * fr[0]
	if player.state == Player.S.VAULT: room = maxf(room, minf(_hit, _dist)) # an eave passing by must not shove the view into his back
	_hit = room if room < _hit else lerpf(_hit, room, 1.0 - exp(-dt * 5.0))
	cam.global_transform = Transform3D(b * Basis(Vector3.BACK, _roll), f + dir * maxf(minf(_hit, _dist), 0.5))
	var floor_y := maxf(player.world.height(cam.global_position.x, cam.global_position.z), 0.0) + 0.25
	if player.shown.y > -0.5 and cam.global_position.y < floor_y: cam.global_position.y = floor_y
	_fov = lerpf(_fov, 60.0 + 13.0 * fast + (5.0 if player._leaping or player.state in [Player.S.HOP, Player.S.KICK] else 0.0) + 10.0 * _kick, 1.0 - exp(-dt * 7.0))
	cam.fov = _fov
	if speed_mat: speed_mat.set_shader_parameter("amount", clampf((sp - 14.5) / 6.0, 0.0, 0.55) + _kick * 0.8)
