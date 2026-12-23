class_name Rig
extends Node3D
## The movement skeleton and every animation. All motion is computed from the movement state,
## so poses react to speed, turning and impact instead of playing fixed clips.

signal footstep(side: int)

var THIGH := 0.42
var SHIN := 0.41
var FOOT := 0.075
var HIP_Y := 0.90
var LEG_DROP := 0.02

var pal := {"skin": Color("e2a87e"), "hair": Color("561521"), "jacket": Color("3f5f8c"), "shirt": Color("e7dcc4"), "pants": Color("37323d"), "glove": Color("b5793f"), "sash": Color("d9a441")}
var extra := false             # townsfolk: no loose cloth
var j := {}                    # joint name -> Node3D
var pivot: Node3D              # whole-body rotation around the waist
var state := "idle"
var state_t := 0.0
var phase := 0.0
var speed := 0.0
var vy := 0.0
var side := 1.0                # wall side for wall runs, +1 = wall on the right
var turn := 0.0                # smoothed turning, for leaning into corners
var accel := 0.0
var impact := 0.0              # landing strength 0..1
var idle_t := 0.0
var world_vel := Vector3.ZERO
var jump_style := 0
var leap_style := 0
var hop_len := 0.3
var hop_tilt := 0.0             # nose up or down along the line of flight, degrees
var kick_lean := Vector2.ZERO  # how far the wall is to the side, and behind him
var mirror := false            # left and right swapped, chosen anew for each move
var look := Vector2.ZERO       # where he looks compared to where his body points: to the left, up (degrees)
var wall_gap := 0.42
var load_up := 0.0             # how long E was held for this leap: 0 a tap, 1 fully loaded
var push := 0.0                # the foot this leg of a zip pushes off with: -1 left, 1 right, 0 none
var reach := 1.0               # the foot that touches next
var lean_to := 0.0             # how far the next surface is tipped, degrees: walls and trunks
var near := 9.0                # seconds until a leap comes down
var zip := 0.0                 # which way this leg of a zip goes off: -1 left, 1 right
var swing := 0.0               # how fast the camera is being turned, radians a second: he leans and looks into it
var slope := Vector2.ZERO      # how steeply the ground rises to his right, ahead (metres per metre)
var step_u := -1.0             # 0..1 while he steps round on the spot
var step_dir := 1.0            # +1 = to the left
var _dice := RandomNumberGenerator.new()
const SWAPS := ["leap", "hop", "swoop", "jump", "fall", "dive", "vault", "perch", "skid", "cling"]
var _spring := {}               # joint -> [rotation, angular velocity]
var _start := 0.0

var _from := {}
var _from_hip := Vector3.ZERO
var _from_rot := Quaternion.IDENTITY
var _hip := Vector3.ZERO
var _rot := Quaternion.IDENTITY
var _blend := 1.0
var _blend_len := 0.12
var _strands := []
var _cloth: ImmediateMesh
var _eyes: Array[Node3D] = []
var _blink := 2.0
var _land := 0.0
var _mat: ShaderMaterial


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/character.gdshader")
	var ol := ShaderMaterial.new()
	ol.shader = load("res://shaders/outline.gdshader")
	_mat.next_pass = ol
	_build()


# ------------------------------------------------------------ body
func _joint(n: String, parent: Node3D, p: Vector3) -> Node3D:
	var o := Node3D.new()
	o.name = n
	o.position = p
	parent.add_child(o)
	j[n] = o
	return o


func _put(parent: Node3D, b: MeshBuilder) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh(_mat)
	parent.add_child(mi)
	return mi


func _tf(p := Vector3.ZERO, e := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(e * PI / 180.0), p)


func _build() -> void:
	var skin: Color = pal.skin
	var hair: Color = pal.hair
	var jacket: Color = pal.jacket
	var jacket_d: Color = pal.jacket.darkened(0.3)
	var shirt: Color = pal.shirt
	var pants: Color = pal.pants
	var glove: Color = pal.glove
	var sash: Color = pal.sash
	var boot := Color("4a332b")
	pivot = Node3D.new()
	pivot.position.y = HIP_Y
	add_child(pivot)
	var hips := _joint("hips", pivot, Vector3.ZERO)
	var spine := _joint("spine", hips, Vector3(0, 0.07, 0))
	var chest := _joint("chest", spine, Vector3(0, 0.15, 0))
	var neck := _joint("neck", chest, Vector3(0, 0.25, 0.01))
	var head := _joint("head", neck, Vector3(0, 0.06, 0))
	# pelvis and sash
	var b := MeshBuilder.new()
	b.lathe(_tf(), [Vector4(-0.12, 0.09, 0.08, 0), Vector4(-0.06, 0.145, 0.115, 0), Vector4(0.03, 0.140, 0.105, 0), Vector4(0.09, 0.122, 0.09, 0)], 16, pants)
	b.lathe(_tf(), [Vector4(0.025, 0.146, 0.112, 0), Vector4(0.05, 0.152, 0.118, 0), Vector4(0.10, 0.146, 0.112, 0), Vector4(0.12, 0.134, 0.10, 0)], 16, sash)
	b.ball(_tf(Vector3(0.10, 0.07, 0.09)), Vector3(0.045, 0.04, 0.035), sash.darkened(0.12))
	_put(hips, b)
	b = MeshBuilder.new()
	b.lathe(_tf(), [Vector4(-0.01, 0.125, 0.095, 0), Vector4(0.08, 0.128, 0.098, 0), Vector4(0.18, 0.145, 0.108, 0)], 16, shirt)
	_put(spine, b)
	# chest and open jacket
	b = MeshBuilder.new()
	b.lathe(_tf(), [Vector4(-0.02, 0.140, 0.104, 0), Vector4(0.08, 0.160, 0.116, 0), Vector4(0.17, 0.158, 0.108, 0), Vector4(0.23, 0.095, 0.075, 0), Vector4(0.26, 0.055, 0.055, 0)], 18, shirt)
	for s: float in [-1.0, 1.0]:
		b.lathe(_tf(Vector3(s * 0.052, 0, 0.012), Vector3(0, 0, -s * 3.0)), [Vector4(-0.20, 0.108, 0.120, 0.0), Vector4(-0.05, 0.116, 0.124, 0), Vector4(0.10, 0.128, 0.128, 0), Vector4(0.18, 0.118, 0.114, 0), Vector4(0.235, 0.050, 0.075, 0.01)], 16, jacket)
		b.ball(_tf(Vector3(s * 0.165, 0.175, 0.005)), Vector3(0.072, 0.068, 0.072), jacket, 0, false, 12, 8)
		b.box(_tf(Vector3(s * 0.066, 0.255, 0.035), Vector3(14, s * 34.0, s * 10)), Vector3(0.018, 0.105, 0.13), jacket_d)
	b.box(_tf(Vector3(0, 0.262, 0.092), Vector3(16, 0, 0)), Vector3(0.115, 0.10, 0.018), jacket_d)
	# lantern mark on the back
	b.lathe(_tf(Vector3(0, 0.075, 0.137), Vector3(94, 0, 0)), [Vector4(0, 0.052, 0.052, 0), Vector4(0.006, 0.048, 0.048, 0)], 6, sash)
	b.box(_tf(Vector3(0, 0.075, 0.146), Vector3(4, 0, 0)), Vector3(0.014, 0.066, 0.006), jacket_d)
	_put(chest, b)
	b = MeshBuilder.new()
	b.lathe(_tf(), [Vector4(-0.04, 0.05, 0.05, 0), Vector4(0.08, 0.043, 0.045, 0)], 12, skin)
	_put(neck, b)
	# head
	b = MeshBuilder.new()
	b.lathe(_tf(Vector3(0, 0.0, -0.008)), [Vector4(-0.012, 0.018, 0.022, -0.045), Vector4(0.005, 0.050, 0.056, -0.030), Vector4(0.035, 0.082, 0.088, -0.012), Vector4(0.075, 0.104, 0.106, 0), Vector4(0.120, 0.112, 0.114, 0.004), Vector4(0.175, 0.108, 0.114, 0.008), Vector4(0.220, 0.082, 0.090, 0.01), Vector4(0.245, 0.04, 0.045, 0.01)], 20, skin)
	for s: float in [-1.0, 1.0]:
		b.ball(_tf(Vector3(s * 0.112, 0.088, 0.008), Vector3(0, 0, s * 10)), Vector3(0.016, 0.032, 0.022), skin.darkened(0.06), 0, false, 8, 6)
	b.ball(_tf(Vector3(0, 0.066, -0.120)), Vector3(0.008, 0.011, 0.012), skin.darkened(0.05), 0, false, 8, 5)
	b.box(_tf(Vector3(0.004, 0.030, -0.103), Vector3(-14, 0, -5)), Vector3(0.036, 0.006, 0.008), Color("7c3b34"))
	b.box(_tf(Vector3(-0.030, 0.053, -0.108), Vector3(0, 14, -16)), Vector3(0.036, 0.013, 0.006), Color("f3ead8")) # plaster on his cheek
	_put(head, b)
	for s: float in [-1.0, 1.0]:
		var e := Node3D.new()
		e.position = Vector3(s * 0.044, 0.092, -0.107)
		e.rotation.y = -s * 0.36
		head.add_child(e)
		b = MeshBuilder.new()
		b.ball(_tf(), Vector3(0.024, 0.026, 0.008), Color("fbf7ef"), 0, false, 12, 8)
		b.ball(_tf(Vector3(-s * 0.002, -0.001, -0.005)), Vector3(0.0145, 0.0205, 0.006), Color("3f7f5f"), 0, false, 12, 8)
		b.ball(_tf(Vector3(-s * 0.002, -0.001, -0.008)), Vector3(0.0075, 0.012, 0.005), Color("14201c"), 0, false, 10, 6)
		b.ball(_tf(Vector3(-0.006, 0.009, -0.012)), Vector3(0.0045, 0.0055, 0.003), Color(1, 1, 1), 0, false, 8, 5)
		b.box(_tf(Vector3(0, 0.026, -0.004), Vector3(0, 0, -s * 7)), Vector3(0.052, 0.008, 0.010), Color("2a1216"))
		var em := _put(e, b)
		em.set_surface_override_material(0, _plain())
		_eyes.append(e)
		b = MeshBuilder.new()
		b.box(_tf(Vector3(s * 0.045, 0.140, -0.112), Vector3(-8, -s * 20, s * 15)), Vector3(0.050, 0.012, 0.012), hair.darkened(0.25))
		_put(head, b)
	# hair: cap plus swept-back tufts
	b = MeshBuilder.new()
	b.lathe(_tf(Vector3(0, 0, 0.016)), [Vector4(0.035, 0.085, 0.080, 0.040), Vector4(0.085, 0.115, 0.108, 0.018), Vector4(0.150, 0.124, 0.122, 0.006), Vector4(0.215, 0.105, 0.108, 0.0), Vector4(0.262, 0.050, 0.055, 0.0)], 18, hair)
	for t: Array in [
		[0.0, 0.232, -0.060, -62, 0, 0.050, 0.17], [0.055, 0.225, -0.055, -70, -28, 0.045, 0.15], [-0.055, 0.225, -0.055, -66, 30, 0.047, 0.16],
		[0.095, 0.185, -0.045, -140, -22, 0.034, 0.12], [-0.095, 0.185, -0.045, -140, 22, 0.034, 0.12],
		[0.0, 0.245, 0.010, 40, 0, 0.056, 0.20], [0.065, 0.230, 0.005, 46, -30, 0.052, 0.19], [-0.065, 0.230, 0.007, 43, 28, 0.052, 0.20],
		[0.0, 0.215, 0.085, 58, 0, 0.056, 0.21], [0.072, 0.200, 0.070, 60, -40, 0.052, 0.19], [-0.072, 0.200, 0.070, 56, 42, 0.052, 0.20],
		[0.045, 0.140, 0.110, 88, -18, 0.052, 0.17], [-0.045, 0.140, 0.110, 92, 20, 0.052, 0.18], [0.0, 0.085, 0.105, 112, 0, 0.050, 0.14],
		[0.108, 0.120, 0.035, 95, -78, 0.040, 0.12], [-0.108, 0.120, 0.035, 95, 78, 0.040, 0.12]]:
		var ln: float = t[6]
		var rr: float = t[5]
		b.lathe(_tf(Vector3(t[0], t[1], t[2]), Vector3(t[3], 0, 0)) * _tf(Vector3.ZERO, Vector3(0, 0, t[4])), [Vector4(-0.03, rr * 0.75, rr * 0.6, 0), Vector4(ln * 0.25, rr, rr * 0.66, 0), Vector4(ln * 0.62, rr * 0.62, rr * 0.42, 0.012), Vector4(ln, 0.003, 0.003, 0.034)], 8, hair, 0, false, hair.lightened(0.10))
	_put(head, b)
	# arms
	for s: float in [-1.0, 1.0]:
		var n := "R" if s > 0 else "L"
		var arm := _joint("arm" + n, chest, Vector3(s * 0.180, 0.175, 0.005))
		var fore := _joint("fore" + n, arm, Vector3(0, -0.245, 0))
		var hand := _joint("hand" + n, fore, Vector3(0, -0.225, 0))
		b = MeshBuilder.new()
		b.lathe(_tf(), [Vector4(-0.265, 0.047, 0.049, 0), Vector4(-0.18, 0.056, 0.058, 0), Vector4(-0.05, 0.063, 0.065, 0), Vector4(0.035, 0.050, 0.052, 0)], 12, jacket)
		_put(arm, b)
		b = MeshBuilder.new()
		b.ball(_tf(), Vector3(0.044, 0.044, 0.044), skin, 0, false, 10, 7)
		b.lathe(_tf(), [Vector4(-0.20, 0.034, 0.034, 0), Vector4(-0.08, 0.043, 0.043, 0), Vector4(0.0, 0.041, 0.041, 0)], 12, skin)
		b.lathe(_tf(), [Vector4(-0.055, 0.066, 0.068, 0), Vector4(-0.03, 0.067, 0.069, 0), Vector4(0.035, 0.058, 0.060, 0)], 12, jacket_d)
		b.lathe(_tf(), [Vector4(-0.225, 0.043, 0.043, 0), Vector4(-0.15, 0.063, 0.063, 0), Vector4(-0.125, 0.069, 0.069, 0), Vector4(-0.110, 0.062, 0.062, 0)], 12, glove)
		b.lathe(_tf(), [Vector4(-0.142, 0.068, 0.068, 0), Vector4(-0.126, 0.073, 0.073, 0)], 12, sash)
		_put(fore, b)
		b = MeshBuilder.new()
		b.ball(_tf(Vector3(0, -0.052, 0)), Vector3(0.036, 0.062, 0.054), glove, 0, false, 12, 8)
		for f in 4:
			b.lathe(_tf(Vector3(0, -0.088, -0.034 + f * 0.0225), Vector3(8, 0, -s * 12)), [Vector4(-0.062 + absf(f - 1.4) * 0.007, 0.0105, 0.0105, 0), Vector4(0.02, 0.0145, 0.0135, 0)], 7, skin if f != 9 else glove)
		b.lathe(_tf(Vector3(0, -0.045, -0.050), Vector3(38, 0, 0)), [Vector4(-0.050, 0.010, 0.010, 0), Vector4(0.015, 0.016, 0.016, 0)], 7, glove)
		_put(hand, b)
	# legs
	for s: float in [-1.0, 1.0]:
		var n := "R" if s > 0 else "L"
		var leg := _joint("leg" + n, hips, Vector3(s * 0.078, -0.02, 0))
		var shin := _joint("shin" + n, leg, Vector3(0, -THIGH, 0))
		var foot := _joint("foot" + n, shin, Vector3(0, -SHIN, 0))
		b = MeshBuilder.new()
		b.lathe(_tf(), [Vector4(-0.44, 0.066, 0.070, 0), Vector4(-0.34, 0.080, 0.084, 0), Vector4(-0.14, 0.092, 0.098, 0), Vector4(0.0, 0.086, 0.095, 0), Vector4(0.05, 0.06, 0.07, 0)], 14, pants)
		_put(leg, b)
		b = MeshBuilder.new()
		b.lathe(_tf(), [Vector4(-0.215, 0.064, 0.068, 0.006), Vector4(-0.17, 0.082, 0.086, 0.006), Vector4(-0.05, 0.076, 0.080, 0.002), Vector4(0.03, 0.062, 0.066, 0)], 14, pants)
		b.lathe(_tf(), [Vector4(-0.40, 0.040, 0.044, 0.004), Vector4(-0.30, 0.052, 0.056, 0.010), Vector4(-0.20, 0.057, 0.062, 0.010)], 12, boot)
		for k in 3:
			b.lathe(_tf(), [Vector4(-0.375 + k * 0.055, 0.050 + k * 0.004, 0.054 + k * 0.004, 0.006), Vector4(-0.350 + k * 0.055, 0.052 + k * 0.004, 0.056 + k * 0.004, 0.006)], 12, sash.darkened(0.1))
		_put(shin, b)
		b = MeshBuilder.new()
		b.ball(_tf(Vector3(0, -0.022, 0.004)), Vector3(0.044, 0.048, 0.052), boot, 0, false, 12, 7)
		b.ball(_tf(Vector3(0, -0.036, -0.068)), Vector3(0.048, 0.034, 0.105), boot, 0, false, 14, 8)
		b.box(_tf(Vector3(0, -0.064, -0.050)), Vector3(0.090, 0.020, 0.225), Color("241a18"))
		_put(foot, b)
	if extra: return
	# cloth: two torn jacket tails and the sash ends
	_cloth = ImmediateMesh.new()
	var cm := MeshInstance3D.new()
	cm.mesh = _cloth
	cm.top_level = true
	cm.material_override = _plain()
	cm.extra_cull_margin = 5.0
	add_child(cm)
	for d: Array in [
		["spine", Vector3(-0.075, 0.03, 0.118), 7, 0.068, 0.150, jacket, 1.0], ["spine", Vector3(0.075, 0.03, 0.118), 7, 0.072, 0.150, jacket, 1.0],
		["hips", Vector3(0.105, 0.06, 0.105), 9, 0.075, 0.055, sash, 1.6], ["hips", Vector3(0.080, 0.05, 0.115), 8, 0.070, 0.050, sash, 1.5]]:
		var pts := []
		for i in int(d[2]): pts.append(Vector3(0, 100, 0))
		_strands.append({"joint": d[0], "at": d[1], "p": pts, "o": pts.duplicate(), "len": d[3], "w": d[4], "col": d[5], "loose": d[6], "fresh": true})


func _plain() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _mat.shader
	return m


# ------------------------------------------------------------ poses
func set_state(s: String, blend := 0.12) -> void:
	if s == state: return
	_snapshot()
	if s in SWAPS and (state not in SWAPS or state in ["perch", "skid", "cling"]): mirror = _dice.randf() < 0.5
	state = s
	state_t = 0.0
	_blend = 0.0
	_blend_len = blend


func _snapshot() -> void:
	for n: String in j: _from[n] = j[n].quaternion
	_from_hip = _hip
	_from_rot = _rot


func land(strength: float) -> void:
	impact = clampf(strength, 0.0, 1.0)
	_land = 1.0


## Running cycle. k = 0 walk, 1 run, 2 sprint.
func _cycle(k: float) -> Dictionary:
	var pick := func(a: float, b: float, c: float) -> float:
		return lerpf(a, b, k) if k < 1.0 else lerpf(b, c, k - 1.0)
	var amp: float = pick.call(24, 42, 54)
	var off: float = pick.call(4, 10, 20)
	var k0: float = pick.call(5, 14, 16)
	var k1: float = pick.call(48, 82, 104)
	var lean: float = pick.call(3, 15, 58)
	var swing: float = pick.call(22, 46, 0)
	var elbow: float = pick.call(14, 78, 7)
	var back := clampf(k - 1.0, 0.0, 1.0)
	var p := {}
	for s: float in [-1.0, 1.0]:
		var n := "R" if s > 0 else "L"
		var ph := phase + (0.0 if s > 0 else PI)
		var th := off + amp * sin(ph)
		var kn := -(k0 + k1 * pow(maxf(0.0, cos(ph + 0.30)), 1.2))
		p["leg" + n] = Vector3(th, 0, s * 1.5)
		p["shin" + n] = Vector3(kn, 0, 0)
		p["foot" + n] = Vector3(clampf(-(th + kn) * 0.35 - 34.0 * maxf(0.0, -sin(ph)) + 10.0 * maxf(0.0, sin(ph)), -45, 30), 0, 0)
		# arms: normal swing for a jog, swept back and nearly still for the sprint
		var jit := sin(phase * 2.0 + s) * 2.5
		p["arm" + n] = Vector3(lerpf(-swing * sin(ph) - 6.0, -31.0 + jit, back), lerpf(0.0, -s * 10.0, back), s * lerpf(pick.call(6, 11, 11), 15.0 + jit * 0.4, back))
		p["fore" + n] = Vector3(lerpf(elbow + 12.0 * sin(-ph), 6.0, back), 0, 0)
		p["hand" + n] = Vector3(lerpf(0.0, -16.0, back), 0, 0)
	var tw := sin(phase)
	p["hips"] = Vector3(-lean * 0.18, tw * pick.call(5, 9, 10), cos(phase) * pick.call(2.5, 3, 2))
	p["spine"] = Vector3(-lean * 0.38, -tw * pick.call(4, 7, 6), 0)
	p["chest"] = Vector3(-lean * 0.44, -tw * pick.call(5, 10, 7), 0)
	p["neck"] = Vector3(lean * 0.42, tw * 3.0, 0)
	p["head"] = Vector3(lean * 0.40, 0, 0)
	for n in ["R", "L"]: p["leg" + n].x += lean * 0.18
	p["_hop"] = pick.call(0.012, 0.045, 0.05) * -cos(phase * 2.0) - pick.call(0.0, 0.035, 0.12)
	p["_ground"] = true
	return p


func _swapped(p: Dictionary) -> Dictionary:
	var out := {}
	for k: String in p:
		var to := k
		if not k.begins_with("_") and k[-1] in ["R", "L"]: to = k.left(-1) + ("L" if k[-1] == "R" else "R")
		if p[k] is Vector3: out[to] = Vector3(p[k].x, -p[k].y, -p[k].z)
		else: out[to] = -p[k] if k in ["_yaw", "_roll"] else p[k]
	return out


## Turning in the crouch: the foot on the inside goes first, the other one follows, the arms keep the balance.
func _step_round(p: Dictionary) -> void:
	var a := sin(PI * clampf(step_u / 0.56, 0.0, 1.0))
	var b := sin(PI * clampf((step_u - 0.44) / 0.56, 0.0, 1.0))
	var one := "L" if step_dir > 0.0 else "R"
	var two := "R" if step_dir > 0.0 else "L"
	var all := sin(PI * clampf(step_u, 0.0, 1.0))
	for n: String in ["R", "L"]: # up a little, so there is room to step
		p["leg" + n] *= Vector3(1.0 - 0.16 * all, 1, 1); p["shin" + n] *= Vector3(1.0 - 0.16 * all, 1, 1)
	for d: Array in [[one, a], [two, b]]:
		var out := 1.0 if d[0] == "R" else -1.0
		p["leg" + d[0]] += Vector3(17 * d[1], 0, out * 13 * d[1]); p["shin" + d[0]] += Vector3(-24 * d[1], 0, 0); p["foot" + d[0]] += Vector3(-14 * d[1], 0, 0)
	p["hips"] += Vector3(0, 0, step_dir * (b - a) * 5.0)
	p["spine"] += Vector3(5 * all, step_dir * 9.0 * all, 0)
	p["chest"] += Vector3(5 * all, step_dir * 8.0 * all, 0)
	p["armR"] = p["armR"].lerp(Vector3(12, 0, 50), all * 0.75); p["armL"] = p["armL"].lerp(Vector3(12, 0, -50), all * 0.75)


func _both(p: Dictionary, n: String, v: Vector3) -> void:
	p[n + "R"] = v
	p[n + "L"] = Vector3(v.x, -v.y, -v.z)


func _pose() -> Dictionary:
	var t := state_t
	var p := {}
	match state:
		"idle", "wallstand":
			var br := sin(idle_t * 1.9)
			var sh := sin(idle_t * 0.5)
			p = {"hips": Vector3(0, 6, sh * 1.8), "spine": Vector3(-2 + br * 0.9, -3, -sh * 1.5), "chest": Vector3(-1 + br * 1.4, -3, -sh * 0.8), "neck": Vector3(1, 2, 0), "head": Vector3(-br * 0.8, sin(idle_t * 0.37) * 12.0, sh * 2.0)}
			p["armR"] = Vector3(-4 + br * 1.5, 0, 13 + br); p["armL"] = Vector3(4 + br * 1.5, 0, -13 - br)
			_both(p, "fore", Vector3(20, 0, 0)); _both(p, "hand", Vector3(6, 0, 0))
			p["legR"] = Vector3(7, -10, 5); p["shinR"] = Vector3(-10, 0, 0); p["footR"] = Vector3(3, 0, -3)
			p["legL"] = Vector3(-3, 12, -6); p["shinL"] = Vector3(-6, 0, 0); p["footL"] = Vector3(9, 0, 3)
			var fid := fmod(idle_t, 14.0) - 8.0
			if fid > 0.0 and fid < 3.4 and state == "idle": # stretches his arms over his head
				var w := smoothstep(0.0, 0.7, fid) * (1.0 - smoothstep(2.5, 3.4, fid))
				p["armR"] = p["armR"].lerp(Vector3(165, 0, 18), w); p["armL"] = p["armL"].lerp(Vector3(165, 0, -18), w)
				p["foreR"] = p["foreR"].lerp(Vector3(35, 0, 22), w); p["foreL"] = p["foreL"].lerp(Vector3(35, 0, -22), w)
				p["chest"] += Vector3(12 * w, 0, sin(fid * 2.4) * 9 * w); p["head"] = p["head"].lerp(Vector3(14, 0, 6), w)
			p["_ground"] = true
		"move":
			var k := 0.0
			if speed < 8.5: k = clampf((speed - 2.5) / 5.0, 0.0, 1.0)
			else: k = 1.0 + clampf((speed - 9.0) / 4.5, 0.0, 1.0)
			p = _cycle(k)
		"jump":
			var u := clampf(1.0 - vy / 11.0, 0.0, 1.0)
			p = {"hips": Vector3(-6, 0, 0), "spine": Vector3(-10 + 8 * u, 0, 0), "chest": Vector3(-14 + 10 * u, 8, 0), "neck": Vector3(10, 0, 0), "head": Vector3(12, -6, 0),
				"legR": Vector3(lerpf(88, 62, u), 0, 4), "shinR": Vector3(lerpf(-112, -84, u), 0, 0), "footR": Vector3(-25, 0, 0),
				"legL": Vector3(lerpf(-22, 8, u), 0, -4), "shinL": Vector3(lerpf(-20, -62, u), 0, 0), "footL": Vector3(-38, 0, 0)}
			p["armR"] = Vector3(lerpf(-58, -24, u), 0, lerpf(18, 48, u)); p["armL"] = Vector3(lerpf(-48, -10, u), 0, -lerpf(22, 56, u))
			_both(p, "fore", Vector3(lerpf(12, 34, u), 0, 0)); _both(p, "hand", Vector3(-10, 0, 0))
			if jump_style == 1: # long stride leap
				p["legR"] = Vector3(lerpf(80, 70, u), 0, 6); p["shinR"] = Vector3(lerpf(-60, -34, u), 0, 0)
				p["legL"] = Vector3(lerpf(-38, -30, u), 0, -6); p["shinL"] = Vector3(lerpf(-24, -50, u), 0, 0)
				p["armL"] = Vector3(lerpf(60, 44, u), 0, -26); p["armR"] = Vector3(-58, 0, 30); p["chest"] += Vector3(0, -16, 0)
			elif jump_style == 2: # half twist with the knees tucked
				p["_yaw"] = 360.0 * smoothstep(0.02, 0.52, t)
				p["legR"] = Vector3(74, 0, 4); p["shinR"] = Vector3(-104, 0, 0); p["legL"] = Vector3(56, 0, -4); p["shinL"] = Vector3(-92, 0, 0)
				p["armR"] = Vector3(34, 0, 22); p["armL"] = Vector3(34, 0, -22); _both(p, "fore", Vector3(84, 0, 0))
		"hop", "swoop": # stretched out like an arrow, then the legs swing through to catch the spot
			var a := smoothstep(0.50, 0.95, t / hop_len)
			p = {"hips": Vector3(lerpf(-6, -14, a), 0, 0), "spine": Vector3(lerpf(4, -20, a), 0, 0), "chest": Vector3(lerpf(6, -20, a), 0, 0), "neck": Vector3(lerpf(20, 14, a), 0, 0), "head": Vector3(20, 0, 0),
				"legR": Vector3(lerpf(-14, 86, a), 0, 5), "shinR": Vector3(lerpf(-12, -74, a), 0, 0), "legL": Vector3(lerpf(26, 66, a), 0, -5), "shinL": Vector3(lerpf(-74, -86, a), 0, 0)}
			_both(p, "foot", Vector3(lerpf(-42, 14, a), 0, 0)); _both(p, "arm", Vector3(lerpf(-40, 34, a), 0, lerpf(12, 52, a))); _both(p, "fore", Vector3(lerpf(5, 30, a), 0, 0)); _both(p, "hand", Vector3(-14, 0, 0))
			p["_pitch"] = lerpf(-52 + hop_tilt, 12, a)
			if state == "swoop": # one leg reaches for the surface, the other stays loaded
				p["legL"] = p["legL"].lerp(Vector3(18, 0, -8), a); p["shinL"] = p["shinL"].lerp(Vector3(-30, 0, 0), a)
		"kick": # one deep crouch against the surface, body already leaning at the goal
			var c := 1.0 - 0.35 * smoothstep(0.02, 0.05, t)
			p = {"hips": Vector3(-14, 0, 0), "spine": Vector3(-22 * c, 0, 0), "chest": Vector3(-16 * c, 0, 0), "neck": Vector3(22, 0, 0), "head": Vector3(24, 0, 0),
				"legR": Vector3(104 * c, 0, 10), "shinR": Vector3(-122 * c, 0, 0), "footR": Vector3(30, 0, 0), "legL": Vector3(58 * c, 0, -14), "shinL": Vector3(-112 * c, 0, 0), "footL": Vector3(26, 0, 0)}
			_both(p, "arm", Vector3(-52, 0, 26)); _both(p, "fore", Vector3(8, 0, 0)); _both(p, "hand", Vector3(-14, 0, 0))
			p["_roll"] = 60.0 * side * kick_lean.x
			p["_pitch"] = -16.0 - 48.0 * maxf(kick_lean.y, 0.0)
			if kick_lean == Vector2.ZERO: p["_ground"] = true
		"perch", "trunk": # sinks into the crouch, then keeps winding up while he waits
			var c := 1.0 - 0.22 * exp(-t * 9.0) * cos(t * 26.0) + 0.05 * sin(idle_t * 2.4)
			p = {"hips": Vector3(-20 * c, 0, 0), "spine": Vector3(-26 * c, 5, 0), "chest": Vector3(-22 * c, 7, 0), "neck": Vector3(26, -4, 0), "head": Vector3(28, -8, 0),
				"legR": Vector3(108 * c, 0, 15), "shinR": Vector3(-126 * c, 0, 0), "footR": Vector3(36, 0, -6), "legL": Vector3(84 * c, 0, -17), "shinL": Vector3(-132 * c, 0, 0), "footL": Vector3(22, 0, 6),
				"armR": Vector3(66, 0, 8), "foreR": Vector3(10, 0, 0), "handR": Vector3(26, 0, 0), "armL": Vector3(-34, 0, -30), "foreL": Vector3(12, 0, 0), "handL": Vector3(-14, 0, 0)}
			if state == "perch": p["_ground"] = true
			else:
				p["_roll"] = 56.0 * side
				var hn := "R" if side > 0 else "L"
				var far := "L" if side > 0 else "R"
				p["arm" + hn] = Vector3(46, 0, side * 34.0); p["fore" + hn] = Vector3(16, 0, 0); p["hand" + hn] = Vector3(24, 0, 0)
				p["arm" + far] = Vector3(-38, 0, side * -34.0); p["fore" + far] = Vector3(12, 0, 0)
		"leap":
			var a := smoothstep(0.10, 0.34, t) # full extension off the feet, then the travelling shape
			p = {"hips": Vector3(lerpf(4, -8, a), 0, 0), "spine": Vector3(lerpf(8, -6, a), 0, 0), "chest": Vector3(lerpf(10, -6, a), lerpf(0, 10, a), 0), "neck": Vector3(18, 0, 0), "head": Vector3(18, lerpf(0, -8, a), 0),
				"legR": Vector3(lerpf(-10, 72, a), 0, 4), "shinR": Vector3(lerpf(-4, -92, a), 0, 0), "legL": Vector3(lerpf(-22, -26, a), 0, -4), "shinL": Vector3(lerpf(-6, -26, a), 0, 0)}
			_both(p, "foot", Vector3(-40, 0, 0)); _both(p, "arm", Vector3(-44 + sin(idle_t * 14.0) * 2.0, 0, lerpf(8, 20, a))); _both(p, "fore", Vector3(6, 0, 0)); _both(p, "hand", Vector3(-16, 0, 0))
			p["_pitch"] = lerpf(-30.0, clampf(-46.0 + vy * 1.2, -76.0, -16.0), a) # follows the curve: up, over, down
			var u := clampf((t - 0.16) / 0.50, 0.0, 1.0)
			var tuck := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.70, 1.0, u))
			if leap_style == 1: # tucked front flip
				p["_spin"] = -TAU * (u * u * (3.0 - 2.0 * u))
				p["_pitch"] = lerpf(p["_pitch"], 0.0, tuck)
				for n in ["R", "L"]:
					p["leg" + n] = p["leg" + n].lerp(Vector3(120, 0, 5 if n == "R" else -5), tuck); p["shin" + n] = p["shin" + n].lerp(Vector3(-124, 0, 0), tuck)
					p["arm" + n] = p["arm" + n].lerp(Vector3(60, 0, 12 if n == "R" else -12), tuck); p["fore" + n] = p["fore" + n].lerp(Vector3(88, 0, 0), tuck)
				p["spine"] += Vector3(-30 * tuck, 0, 0); p["chest"] += Vector3(-26 * tuck, 0, 0)
			elif leap_style == 2: # corkscrew along the line of flight
				p["_yaw"] = 360.0 * (u * u * (3.0 - 2.0 * u)) * side
				p["_pitch"] = lerpf(p["_pitch"], -72.0, tuck)
				_both(p, "leg", p["legR"].lerp(Vector3(-4, 0, 3), tuck)); _both(p, "shin", p["shinR"].lerp(Vector3(-14, 0, 0), tuck))
				_both(p, "arm", p["armR"].lerp(Vector3(24, 0, 10), tuck)); _both(p, "fore", p["foreR"].lerp(Vector3(96, 0, 0), tuck))
		"dive":
			var w := sin(idle_t * 15.0) * 3.0
			p = {"hips": Vector3(-6, 0, 0), "spine": Vector3(8, 0, 0), "chest": Vector3(12, 0, 0), "neck": Vector3(18, 0, 0), "head": Vector3(20, 0, 0),
				"legR": Vector3(-12, 0, 10), "shinR": Vector3(-30 + w, 0, 0), "legL": Vector3(-4, 0, -10), "shinL": Vector3(-44 - w, 0, 0)}
			_both(p, "foot", Vector3(-36, 0, 0)); _both(p, "arm", Vector3(-26 + w, 0, 52)); _both(p, "fore", Vector3(18, 0, 0))
			p["_pitch"] = -58.0
		"fall":
			var w := sin(idle_t * 13.0) * 4.0
			var q := clampf((-vy - 4.0) / 22.0, 0.0, 1.0)
			p = {"hips": Vector3(-8, 0, 0), "spine": Vector3(-8 - 10 * q, 0, 0), "chest": Vector3(-6 - 10 * q, 0, 0), "neck": Vector3(-4 + 12 * q, 0, 0), "head": Vector3(-6 + 12 * q, 0, 0),
				"legR": Vector3(46, 0, 8), "shinR": Vector3(-74 + w, 0, 0), "footR": Vector3(-16, 0, 0), "legL": Vector3(14, 0, -10), "shinL": Vector3(-46 - w, 0, 0), "footL": Vector3(-26, 0, 0)}
			_both(p, "arm", Vector3(-20 + w, 0, 78 + 22 * q + w)); _both(p, "fore", Vector3(26, 0, 10))
		"flip", "roll":
			var len := 0.46 if state == "flip" else 0.42
			var u := clampf(t / len, 0.0, 1.0)
			var tuck := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.72, 1.0, u))
			p = {"spine": Vector3(-34 * tuck - 6, 0, 0), "chest": Vector3(-34 * tuck - 6, 0, 0), "neck": Vector3(-22 * tuck, 0, 0), "head": Vector3(-18 * tuck, 0, 0)}
			_both(p, "leg", Vector3(26 + 96 * tuck, 0, 5)); _both(p, "shin", Vector3(-34 - 92 * tuck, 0, 0)); _both(p, "foot", Vector3(-20, 0, 0))
			_both(p, "arm", Vector3(10 + 52 * tuck, 0, 26 - 14 * tuck)); _both(p, "fore", Vector3(20 + 72 * tuck, 0, 0))
			p["_spin"] = -TAU * (u * u * (3.0 - 2.0 * u))
			if state == "roll": p["_drop"] = -0.50 * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.75, 1.0, u))
		"dash":
			p = {"hips": Vector3(-26, 0, 0), "spine": Vector3(-20, 6, 0), "chest": Vector3(-20, 6, 0), "neck": Vector3(26, 0, 0), "head": Vector3(26, -6, 0),
				"legR": Vector3(78, 0, 3), "shinR": Vector3(-96, 0, 0), "footR": Vector3(-20, 0, 0), "legL": Vector3(-14, 0, -3), "shinL": Vector3(-10, 0, 0), "footL": Vector3(-42, 0, 0)}
			_both(p, "arm", Vector3(-34, -8, 12)); _both(p, "fore", Vector3(4, 0, 0)); _both(p, "hand", Vector3(-14, 0, 0))
			p["_drop"] = -0.12
		"climb":
			p = _cycle(2.0)
			p["_pitch"] = 56.0
			p.erase("_ground")
		"wallrun":
			p = _cycle(2.0)
			p["_roll"] = 34.0 * side
			p.erase("_ground")
		"cling", "wallhit":
			p = {"spine": Vector3(-14, 0, 0), "chest": Vector3(-10, 14, 0), "neck": Vector3(16, 0, 0), "head": Vector3(18, -16, 0),
				"legR": Vector3(82, 0, 12), "shinR": Vector3(-104, 0, 0), "footR": Vector3(38, 0, 0), "legL": Vector3(34, 0, -10), "shinL": Vector3(-66, 0, 0), "footL": Vector3(44, 0, 0),
				"armR": Vector3(136, 0, 16), "foreR": Vector3(34, 0, 0), "handR": Vector3(32, 0, 0), "armL": Vector3(62, 0, -20), "foreL": Vector3(58, 0, 0), "handL": Vector3(-34, 0, 0)}
		"vault":
			var u := clampf(t / 0.42, 0.0, 1.0)
			var tk := sin(u * PI)
			p = {"hips": Vector3(-10 - 18 * tk, 0, 0), "spine": Vector3(-22 * tk, 0, 0), "chest": Vector3(-18 * tk, 0, 0), "head": Vector3(24 * tk, 0, 0)}
			p["legR"] = Vector3(40 + 74 * tk, 0, 10); p["shinR"] = Vector3(-50 - 76 * tk, 0, 0); p["legL"] = Vector3(20 + 60 * tk, 0, -12); p["shinL"] = Vector3(-40 - 60 * tk, 0, 0)
			_both(p, "foot", Vector3(-22, 0, 0))
			_both(p, "arm", Vector3(lerpf(120, -30, smoothstep(0.1, 0.7, u)), 0, 16)); _both(p, "fore", Vector3(24, 0, 0)); _both(p, "hand", Vector3(30, 0, 0))
		"skid":
			p = {"hips": Vector3(14, 26, 0), "spine": Vector3(-14, -8, 0), "chest": Vector3(-16, -10, 0), "neck": Vector3(6, -4, 0), "head": Vector3(6, -6, 0),
				"legR": Vector3(54, 0, 14), "shinR": Vector3(-22, 0, 0), "footR": Vector3(8, 0, 0), "legL": Vector3(12, 0, -16), "shinL": Vector3(-84, 0, 0), "footL": Vector3(34, 0, 0),
				"armR": Vector3(-46, 0, 44), "foreR": Vector3(16, 0, 0), "armL": Vector3(44, 0, -46), "foreL": Vector3(40, 0, 0), "_ground": true}
		"swim":
			var c := sin(idle_t * 4.2)
			var pull := 0.5 + 0.5 * c
			p = {"spine": Vector3(4, 0, 0), "chest": Vector3(8, 0, 0), "neck": Vector3(26, 0, 0), "head": Vector3(24, 0, 0)}
			_both(p, "arm", Vector3(lerpf(158, 62, pull), 0, lerpf(8, 52, pull))); _both(p, "fore", Vector3(lerpf(8, 54, pull), 0, 0))
			_both(p, "leg", Vector3(lerpf(4, 46, pull), 0, lerpf(4, 26, pull))); _both(p, "shin", Vector3(lerpf(-8, -86, pull), 0, 0)); _both(p, "foot", Vector3(-30, 0, 0))
			p["_pitch"] = -62.0 * clampf(speed / 3.0, 0.15, 1.0)
	return p


func _reach(p: Dictionary) -> float:
	var best := 0.0
	var hp: float = p.get("hips", Vector3.ZERO).x
	for n in ["R", "L"]:
		var a := deg_to_rad(p.get("leg" + n, Vector3.ZERO).x + hp)
		var k := a + deg_to_rad(p.get("shin" + n, Vector3.ZERO).x)
		best = maxf(best, LEG_DROP + THIGH * cos(a) + SHIN * cos(k))
	return best + FOOT


## A new leap starts here.
func fresh_leap() -> void: pass


var hit_n := Vector3.BACK      # the wall he ran into, as he sees it: the way it pushes him
var hit_gap := 0.34
var brace := 0.0               # knees giving in: a hard touch, or loading for a throw
var lift_w := 0.0              # holds both hands up under somebody's feet
var lift_at := [Vector3.ZERO, Vector3.ZERO] # right, left
var into_next := 0.0           # E: how much he turns on the next spot, + is left. He comes down leaning that way already
var over_edge := false          # up a wall and over the roof edge: the tucked flip, or the vault on a plain ledge


## True when the leap itself also shows how he comes down.
func whole_arc() -> bool: return false


func animate(dt: float) -> void:
	state_t += dt
	idle_t += dt
	if state in ["move", "climb", "wallrun"]:
		var cyc := 1.0
		if speed < 8.5: cyc = lerpf(1.0, 2.75, clampf((speed - 1.5) / 7.0, 0.0, 1.0))
		else: cyc = lerpf(2.75, 3.7, clampf((speed - 8.5) / 9.0, 0.0, 1.0))
		var was := phase
		phase += dt * cyc * TAU
		for s in 2:
			var mark := PI * 0.5 + s * PI
			if floorf((phase - mark) / TAU) > floorf((was - mark) / TAU): footstep.emit(1 if s == 0 else -1)
	var p := _pose()
	if mirror and state in SWAPS: p = _swapped(p)
	if step_u >= 0.0 and state == "perch": _step_round(p)
	# landing compression layered over whatever comes next
	_land = maxf(0.0, _land - dt / lerpf(0.16, 0.42, impact))
	var sq := _land * _land * (0.25 + 0.75 * impact)
	if sq > 0.001 and p.has("_ground"):
		for n in ["R", "L"]:
			p["leg" + n] = p["leg" + n] + Vector3(62 * sq, 0, (8 if n == "R" else -8) * sq)
			p["shin" + n] = p["shin" + n] + Vector3(-112 * sq, 0, 0)
			p["foot" + n] = p["foot" + n] + Vector3(48 * sq, 0, 0)
		p["spine"] = p["spine"] + Vector3(-26 * sq, 0, 0)
		p["chest"] = p["chest"] + Vector3(-18 * sq, 0, 0)
		p["armR"] = p["armR"] + Vector3(26 * sq, 0, 16 * sq)
		p["armL"] = p["armL"] + Vector3(-34 * sq, 0, -30 * sq)
	_blend = minf(1.0, _blend + dt / maxf(_blend_len, 0.001))
	var w := _blend * _blend * (3.0 - 2.0 * _blend)
	var hip := Vector3.ZERO
	if p.has("_ground"):
		hip.y = _reach(p) - HIP_Y
		if state == "move": hip.y = maxf(hip.y, float(p["_hop"]) - 0.01) if _land <= 0.0 else hip.y
	hip.y += p.get("_drop", 0.0)
	var rot := Quaternion.from_euler(Vector3(deg_to_rad(p.get("_pitch", 0.0)), 0, deg_to_rad(p.get("_roll", 0.0))))
	if state in ["move", "skid"]:
		rot = Quaternion.from_euler(Vector3(clampf(-accel * 0.011, -0.30, 0.34) - (0.13 * clampf((speed - 10.0) / 6.0, 0.0, 1.0) if state == "move" else 0.0), 0, clampf(turn * 0.17, -0.5, 0.5)))
	_hip = _from_hip.lerp(hip, w)
	_rot = _from_rot.slerp(rot, w)
	pivot.position = Vector3(0, HIP_Y, 0) + _hip
	pivot.quaternion = _rot * Quaternion(Vector3.UP, deg_to_rad(p.get("_yaw", 0.0))) * Quaternion(Vector3.RIGHT, p.get("_spin", 0.0))
	for n: String in j:
		var e: Vector3 = p.get(n, Vector3.ZERO) * PI / 180.0
		var q := Quaternion.from_euler(e)
		q = _from[n].slerp(q, w) if w < 1.0 and _from.has(n) else q
		j[n].quaternion = _follow(n, q, dt)
	# blinking
	_blink -= dt
	if _blink < 0.0: _blink = randf_range(1.8, 4.5)
	for e in _eyes: e.scale.y = 0.12 if _blink < 0.10 else 1.0
	if not extra: _simulate_cloth(minf(dt, 0.033))


## Upper body joints chase their pose on a spring, so they overshoot and settle.
const FOLLOW := {"spine": [15.0, 0.62], "chest": [13.0, 0.55], "neck": [11.0, 0.55], "head": [10.0, 0.55], "armL": [12.0, 0.50], "armR": [12.0, 0.50], "foreL": [10.0, 0.48], "foreR": [10.0, 0.48], "handL": [9.0, 0.45], "handR": [9.0, 0.45]}

func _follow(n: String, goal: Quaternion, dt: float) -> Quaternion:
	if not FOLLOW.has(n) or dt <= 0.0: return goal
	if not _spring.has(n) or dt > 0.1:
		_spring[n] = [goal, Vector3.ZERO]
		return goal
	var s: Array = _spring[n]
	var fast := 1.7 if state in ["move", "climb", "wallrun"] else (2.4 if state in ["flip", "roll", "dash", "hop", "swoop", "kick", "perch", "trunk", "leap"] else 1.0)
	var k: float = FOLLOW[n][0] * fast
	var z: float = FOLLOW[n][1]
	var steps := maxi(1, ceili(dt / 0.008))
	var sd := dt / steps
	for i in steps:
		var e: Quaternion = goal * (s[0] as Quaternion).inverse()
		if e.w < 0.0: e = -e
		var ang := e.get_angle()
		var err := e.get_axis() * ang if ang > 0.0001 else Vector3.ZERO
		s[1] += (err * k * k - s[1] * 2.0 * z * k) * sd
		var dv: Vector3 = s[1] * sd
		if dv.length() > 0.00001: s[0] = (Quaternion(dv.normalized(), dv.length()) * s[0]).normalized()
	return s[0]


func _simulate_cloth(dt: float) -> void:
	_cloth.clear_surfaces()
	if dt <= 0.0: return
	var back := global_basis.z.normalized()
	var core: Vector3 = j["spine"].global_position
	for s: Dictionary in _strands:
		var jn: Node3D = j[s.joint]
		var root: Vector3 = jn.global_transform * s.at
		var pts: Array = s.p
		var old: Array = s.o
		if s.fresh or pts[0].distance_to(root) > 3.0:
			for i in pts.size():
				pts[i] = root + Vector3.DOWN * s.len * i
				old[i] = pts[i]
			s.fresh = false
		var wind := Vector3(sin(idle_t * 1.7), 0.15 * sin(idle_t * 5.0), cos(idle_t * 1.3)) * 1.4
		for i in range(1, pts.size()):
			var v: Vector3 = (pts[i] - old[i]) * pow(0.90, dt * 60.0)
			var flut := sin(idle_t * 17.0 + i * 0.9 + s.w * 90.0) * minf(world_vel.length() * 0.9, 12.0)
			old[i] = pts[i]
			pts[i] += v + (Vector3(0, -15.0 / s.loose, 0) + wind + back * 2.0 + global_basis.x * flut * 0.45 + Vector3.UP * flut * 0.35 - world_vel * 1.5 * s.loose) * dt * dt
		pts[0] = root
		for it in 5:
			for i in range(1, pts.size()):
				var d: Vector3 = pts[i] - pts[i - 1]
				var fix: Vector3 = d * (1.0 - float(s.len) / maxf(d.length(), 0.0001))
				if i == 1: pts[i] -= fix
				else:
					pts[i - 1] += fix * 0.5
					pts[i] -= fix * 0.5
			for i in range(1, pts.size()): # keep it outside the body
				var rel: Vector3 = pts[i] - core
				var h := rel - Vector3.UP * rel.y
				var depth := h.dot(back)
				if depth < 0.12 and absf(rel.y) < 0.75: pts[i] += back * (0.12 - depth) * 0.6
		_cloth.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var u := float(i) / (pts.size() - 1)
			var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var across: Vector3 = jn.global_basis.x.normalized()
			across = (across - dir * across.dot(dir)).normalized()
			var nn := across.cross(dir).normalized()
			var hw: float = s.w * 0.5 * (1.0 + 0.15 * u)
			if s.loose < 1.2 and i == pts.size() - 1: hw *= 0.45
			var c: Color = s.col.lerp(s.col.darkened(0.35), u * 0.7)
			for sg: float in [-1.0, 1.0]:
				_cloth.surface_set_normal(nn)
				_cloth.surface_set_color(c)
				_cloth.surface_add_vertex(pts[i] + across * hw * sg + (dir * 0.05 if s.loose < 1.2 and sg > 0 and i == pts.size() - 1 else Vector3.ZERO))
		_cloth.surface_end()
