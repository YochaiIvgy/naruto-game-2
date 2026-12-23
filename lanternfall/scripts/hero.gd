class_name Hero
extends Rig
## Native Storm clips for locomotion, Rig poses for traversal and the original hero.
const Roster := preload("res://scripts/roster.gd")
const BONES := {
	"Hips": "pelvis", "Spine02": "spine", "Spine": "spine1", "neck": "neck", "Head": "head",
	"LeftArm": "l upperarm", "LeftForeArm": "l forearm", "LeftHand": "l hand",
	"RightArm": "r upperarm", "RightForeArm": "r forearm", "RightHand": "r hand",
	"LeftUpLeg": "l thigh", "LeftLeg": "l calf", "LeftFoot": "l foot",
	"RightUpLeg": "r thigh", "RightLeg": "r calf", "RightFoot": "r foot"}
const OP_BONES := {
	"Hips": "OP_Hips", "Spine02": "OP_Spine", "Spine": "OP_Chest", "neck": "OP_Neck", "Head": "OP_Head",
	"LeftArm": "OP_L_Arm", "LeftForeArm": "OP_L_Fore", "LeftHand": "OP_L_Hand",
	"RightArm": "OP_R_Arm", "RightForeArm": "OP_R_Fore", "RightHand": "OP_R_Hand",
	"LeftUpLeg": "OP_L_Thigh", "LeftLeg": "OP_L_Calf", "LeftFoot": "OP_L_Foot",
	"RightUpLeg": "OP_R_Thigh", "RightLeg": "OP_R_Calf", "RightFoot": "OP_R_Foot"}
var code := "2nrt"
var imported: bool:
	get: return code != "original"
var op: bool:
	get: return code.begins_with("op_")
var _scale := 1.0
var _space := Basis.IDENTITY
var _axis := Quaternion.IDENTITY
var _hips_rest: Vector3
var _aliases := {}
var _clips: AnimationPlayer
var _last_clip := ""
var _tip := Quaternion.IDENTITY
var _out := 0.0
var _bank := 0.0
var _zip := 0.0
var _air_t := 0.1
var _bank_v := 0.0             # the lean is a spring: goes in, comes back a touch past upright, settles
var lean_in := 0.0             # -1 to 1: how far he leans into a turn, for his arms and shoulders
var _hill := Quaternion.IDENTITY # his whole body turned with a steep hill
var ground := Vector2.ZERO     # what is left of the slope for his feet
var pair := 0.0                # 1: this leap is with both legs together
var tuck := 0.5                # how far the knees come up on top of it
var arc_u := 0.0               # 0 taking off, 1 coming down
var _new_leap := false
var _off := 0.0; var _in := 0.0 # how much he still pushes off, and how much he already reaches
var _v0 := 15.0                # how fast he went up when this flight began
var _held_for := 1.0           # 0 = the tree jump: leaning into it, arms back, one long stride. 1 = the open jump
var _open := 1.0
var _was_state := ""
const IN_AIR := ["jump", "fall", "leap", "dive", "flip", "vault"]
var _model: Node3D
const Loose := preload("res://scripts/loose.gd")
var loose: Loose
const Cloth := preload("res://scripts/cloth.gd")
var cloth: Cloth
const Vary := preload("res://scripts/vary.gd")
var vary: Vary
const Poses := preload("res://scripts/poses.gd")
var poses: Poses               # standing at ease and the flight after the throw
var calm := 0.0                # 0 his wide stance, 1 standing at ease
var soar := false              # thrown up by the clone
var wind := false              # crouched on its hands
var _soar_w := 0.0
const CALM_AFTER := 2.2        # seconds in the wide stance before he stands up


const MAP := {
	"Hips": ["hips", ""], "Spine02": ["spine", ""], "Spine01": ["mid", ""], "Spine": ["chest", ""], "neck": ["neck", ""], "Head": ["head", ""],
	"LeftArm": ["armL", "LeftForeArm"], "LeftForeArm": ["foreL", "LeftHand"], "LeftHand": ["handL", "="],
	"RightArm": ["armR", "RightForeArm"], "RightForeArm": ["foreR", "RightHand"], "RightHand": ["handR", "="],
	"LeftUpLeg": ["legL", "LeftLeg"], "LeftLeg": ["shinL", "LeftFoot"], "LeftFoot": ["footL", ""],
	"RightUpLeg": ["legR", "RightLeg"], "RightLeg": ["shinR", "RightFoot"], "RightFoot": ["footR", ""]}
const GROUNDED := ["nut0"]
const FLIP := Quaternion(0, 1, 0, 0) # the model faces +Z, the game faces -Z

var skel: Skeleton3D
var _fix := {}      # bone index -> rotation from its rest direction to straight down
var _rest := []
var _hips := 0


func _bone(key: String) -> int:
	if op: return skel.find_bone(OP_BONES[key])
	return skel.find_bone(code + "00t0 " + BONES[key] if imported else key)


func _build() -> void:
	var model: Node3D = load(Roster.model_path(code)).instantiate()
	_model = model
	model.rotation.y = PI
	model.position.z = -0.034
	add_child(model)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 3.0
		# These are detached skill props and the Eight-Tails transformation.
		if op and ("weapon" in mi.name.to_lower() or mi.name == "zhenguan"): mi.hide()
		if code == "2klb" and mi.name.begins_with("2hcb"): mi.hide()
	for i in skel.get_bone_count(): _rest.append(skel.get_bone_global_rest(i).basis.orthonormalized().get_rotation_quaternion())
	if imported:
		for key: String in BONES: _aliases[_bone(key)] = key
		if not op: _prepare_clips()
		else:
			_space = skel.get_parent().basis
			_axis = _space.orthonormalized().get_rotation_quaternion()
			_scale = 0.73 if code == "op_chopper" else 1.46
			model.scale = Vector3.ONE * _scale
	_hips = _bone("Hips")
	_hips_rest = skel.get_bone_rest(_hips).origin
	var at := func(n: String) -> Vector3:
		var index := _bone(n)
		if index < 0: return Vector3.ZERO
		return _space * skel.get_bone_global_rest(index).origin * (_scale if imported else 0.01)
	HIP_Y = at.call("Hips").y
	THIGH = at.call("LeftUpLeg").distance_to(at.call("LeftLeg"))
	SHIN = at.call("LeftLeg").distance_to(at.call("LeftFoot"))
	FOOT = at.call("LeftFoot").y - 0.015
	LEG_DROP = at.call("Hips").y - at.call("LeftUpLeg").y
	if op and (_bone("LeftUpLeg") < 0 or HIP_Y < 0.35):
		HIP_Y = 0.8
		THIGH = 0.36
		SHIN = 0.36
		FOOT = 0.08
		LEG_DROP = 0.0
	for b: String in MAP:
		if imported and not BONES.has(b): continue
		var to: String = MAP[b][1]
		if to == "": continue
		var i := _bone(b)
		if i < 0: continue
		if to == "=": _fix[i] = _fix.get(skel.get_bone_parent(i), Quaternion.IDENTITY)
		elif _bone(to) < 0: continue
		else: _fix[i] = Quaternion((at.call(to) - at.call(b)).normalized(), Vector3.DOWN)
	# driver joints with this model's proportions
	pivot = Node3D.new()
	pivot.position.y = HIP_Y
	add_child(pivot)
	var hips := _joint("hips", pivot, Vector3.ZERO)
	var spine := _joint("spine", hips, Vector3(0, at.call("Spine02").y - HIP_Y, 0))
	var chest := _joint("chest", spine, Vector3(0, at.call("Spine").y - at.call("Spine02").y, 0))
	var neck := _joint("neck", chest, Vector3(0, at.call("neck").y - at.call("Spine").y, 0))
	_joint("head", neck, Vector3(0, at.call("Head").y - at.call("neck").y, 0))
	for s: float in [-1.0, 1.0]:
		var n := "R" if s > 0 else "L"
		var f := "Right" if s > 0 else "Left"
		var arm := _joint("arm" + n, chest, Vector3(s * absf(at.call(f + "Arm").x), at.call(f + "Arm").y - at.call("Spine").y, 0.03))
		var fore := _joint("fore" + n, arm, Vector3(0, -at.call(f + "Arm").distance_to(at.call(f + "ForeArm")), 0))
		_joint("hand" + n, fore, Vector3(0, -at.call(f + "ForeArm").distance_to(at.call(f + "Hand")), 0))
		var leg := _joint("leg" + n, hips, Vector3(s * 0.108, -LEG_DROP, 0))
		var shin := _joint("shin" + n, leg, Vector3(0, -THIGH, 0))
		_joint("foot" + n, shin, Vector3(0, -SHIN, 0))
	extra = imported
	_gear()
	loose = Loose.new(skel, _bone("Head"), _bone("neck"), _bone("Hips"))
	vary = Vary.new(self)
	if code == "2nrt": cloth = Cloth.new(self)
	if _clips and _clips.has_animation("movement/nut0") and vary.ready(): poses = Poses.new(self)


func _gear() -> void:
	var red := Color("a83a26")
	if imported: return
	_cloth = ImmediateMesh.new()
	var cm := MeshInstance3D.new()
	cm.mesh = _cloth
	cm.top_level = true
	cm.material_override = _plain()
	cm.extra_cull_margin = 5.0
	add_child(cm)
	for d: Array in [[-0.05, 11, 0.085, 1.7], [0.045, 9, 0.080, 1.5]]:
		var pts := []
		for i in int(d[1]): pts.append(Vector3(0, 100, 0))
		_strands.append({"joint": "chest", "at": Vector3(d[0], 0.07, 0.115), "p": pts, "o": pts.duplicate(), "len": 0.085, "w": d[2], "col": red, "loose": d[3], "fresh": true})


func land(strength: float) -> void:
	super.land(strength)
	vary.landed(strength)


func animate(dt: float) -> void:
	loose.begin()
	vary.undo()
	if poses: poses.undo()
	if state == "wallstand": calm = 1.0
	elif state == "idle" and state_t > CALM_AFTER and _land <= 0.0 and brace < 0.01 and lift_w < 0.01: calm = minf(1.0, calm + dt / 1.15)
	else: calm = 0.0
	_soar_w = lerpf(_soar_w, 1.0 if soar or wind else 0.0, 1.0 - exp(-dt * (24.0 if wind else 14.0)))
	if not _animate_body(dt):
		_was_state = state
		vary.source(dt, state + ":", 0.0 if vary.playing in ["", state + ":"] or not _clips else 0.12, false)
		vary.pose(dt, false)
	loose.step(dt)
	if cloth: cloth.step(dt, loose._speed, skel)


## True when one of his own clips is playing, which gets its differences right there.
func _animate_body(dt: float) -> bool:
	super.animate(dt)
	if _clips:
		var clip := _motion()
		if clip != "" and _clips.has_animation("movement/" + clip):
			_play_motion(clip, dt)
			return true
		if _last_clip != "":
			_clips.stop()
			vary.keep_tip(_tip)
			skel.reset_bone_poses()
			_tip = Quaternion.IDENTITY
			_model.quaternion = Quaternion(Vector3.UP, PI)
			_model.position = Vector3(0, 0, -0.034)
			_last_clip = ""
	_coded_bones()
	return false


## Puts the coded pose on his bones.
func _coded_bones() -> void:
	var inv := global_basis.get_rotation_quaternion().inverse()
	var done := []
	done.resize(skel.get_bone_count())
	var mid: Quaternion = (j["spine"].global_basis.get_rotation_quaternion()).slerp(j["chest"].global_basis.get_rotation_quaternion(), 0.5)
	for i in skel.get_bone_count():
		var par := skel.get_bone_parent(i)
		var pg: Quaternion = done[par] if par >= 0 else Quaternion.IDENTITY
		var n: String = _aliases.get(i, "") if imported else skel.get_bone_name(i)
		if MAP.has(n):
			var k: String = MAP[n][0]
			var w: Quaternion = mid if k == "mid" else j[k].global_basis.get_rotation_quaternion()
			var d: Quaternion = FLIP.inverse() * (inv * w) * FLIP
			var delta: Quaternion = d * _fix.get(i, Quaternion.IDENTITY)
			var g: Quaternion = (_axis.inverse() * delta * _axis * _rest[i]).normalized()
			done[i] = g
			skel.set_bone_pose_rotation(i, (pg.inverse() * g).normalized())
		else:
			done[i] = pg * skel.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
	if imported:
		var offset := _space.inverse() * (FLIP * (pivot.position - Vector3.UP * HIP_Y)) / _scale
		var parent := skel.get_bone_parent(_hips)
		if parent >= 0: offset = skel.get_bone_global_rest(parent).basis.inverse() * offset
		skel.set_bone_pose_position(_hips, _hips_rest + offset)
	else:
		var p := pivot.position * 100.0
		skel.set_bone_pose_position(_hips, Vector3(-p.x, p.y, -p.z + 2.225))


func _prepare_clips() -> void:
	var source := _model
	var bank := code
	if code == "9ind":
		bank = "2ssk"
		source = load(Roster.model_path(bank)).instantiate()
	_clips = AnimationPlayer.new()
	_model.add_child(_clips)
	var players := source.find_children("*", "AnimationPlayer", true, false)
	var original: AnimationPlayer = players[0]
	var prefix := bank + ("awa" if code in ["2ssv", "2nrv"] else "")
	_clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Separate library so the source assets stay untouched for other actors.
	var library := AnimationLibrary.new()
	for suffix: String in ["nut0", "run1", "jmp0", "jmp1", "lan0", "dsh0s", "dsh0l"]:
		var key := prefix + suffix
		if not original.has_animation(key): key = prefix + "_c" + suffix
		if not original.has_animation(key): continue
		var clip: Animation = original.get_animation(key).duplicate()
		for i in range(clip.get_track_count() - 1, -1, -1):
			var bone := clip.track_get_path(i).get_concatenated_subnames()
			if code != bank:
				bone = String(bone).replace(bank, code)
				if skel.find_bone(bone) < 0:
					clip.remove_track(i)
					continue
				clip.track_set_path(i, NodePath(str(_model.get_path_to(skel)) + ":" + bone))
			if String(bone) in [code + "00t0", code + "00t0 trall"] and clip.track_get_type(i) in [Animation.TYPE_POSITION_3D, Animation.TYPE_SCALE_3D]:
				# On the spot the body sways over planted feet, so that stays. Clips that travel are held still instead.
				if clip.track_get_type(i) == Animation.TYPE_POSITION_3D and suffix in GROUNDED: continue
				if clip.track_get_type(i) == Animation.TYPE_SCALE_3D: clip.remove_track(i); continue
				var still := skel.get_bone_rest(skel.find_bone(bone)).origin
				for k in clip.track_get_key_count(i): clip.track_set_key_value(i, k, still)
		if suffix not in ["jmp0", "lan0", "dsh0s"]: clip.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(suffix, clip)
	if source != _model: source.free()
	_clips.add_animation_library("movement", library)


## Every move is made of his own clips. The falling clip (jmp1) is a full spin, so it is never used:
## going up and coming down are both the jump, held at the moment that fits the arc.
func _motion() -> String:
	if over_edge and state in ["flip", "vault"]: return "" # the coded move, with its full turn
	match state:
		"climb", "wallrun": return "run1" # the normal run, leaned onto the wall
		"idle", "move":
			if _land > 0.0 and speed < 3.0: return "nut0"
			return "run1" if state == "move" else "nut0"
		"skid": return "nut0"
		"jump", "fall", "leap", "dive", "flip", "vault": return "jmp0"
		"hop", "swoop": return "dsh0l"
		"perch", "wallhit", "wallstand": return "nut0"
		"kick": return "run1"
		"dash": return "dsh0s" if state_t <= 0.075 else "dsh0l"
	return ""


## The moment of the clip to show, or -1 to let it run by itself.
func _moment(dt: float) -> float:
	match state:
		"jump", "fall", "leap", "dive", "flip", "vault":
			var to := lerpf(0.31, 0.18, clampf(vy / 15.0, 0.0, 1.0)) if vy > 0.0 else lerpf(0.31, 0.37, clampf(-vy / 24.0, 0.0, 1.0)) # later on his hands come up in front of his face
			_air_t += clampf((to + sin(idle_t * 2.3) * 0.018 - _air_t) * 9.0, -1.2, 1.9) * dt
			return _air_t
		"hop", "swoop", "kick": return 0.14 # see _zip_pose
	return -1.0


func whole_arc() -> bool: return _clips != null


func fresh_leap() -> void: _new_leap = true


## Shows one moment of a clip, mixed into what he shows now.
func _add(clip: String, t: float, much: float) -> void:
	if much < 0.01: return
	var bones: Array[int] = vary._bones
	var was: Array[Quaternion] = []
	if much < 0.99: for b in bones: was.append(skel.get_bone_pose_rotation(b))
	var hips := skel.get_bone_pose_position(_hips)
	_clips.play("movement/" + clip, 0.0); _clips.seek(t, true)
	if much < 0.99:
		for i in bones.size(): skel.set_bone_pose_rotation(bones[i], was[i].slerp(skel.get_bone_pose_rotation(bones[i]), much))
		skel.set_bone_pose_position(_hips, hips.lerp(skel.get_bone_pose_position(_hips), much))


const WALL_TIP := 1.50 # nearly straight out from the wall
const STRIKE_L := 0.004; const STRIKE_R := 0.2205 # the moments of his run in which the left and the right foot come down

## A zip is one bound of his run: pushes off with one foot and stretches it out behind him, flies with his body leaning the
## way he goes, and brings the next foot forward for the touch.
func _zip_pose(clip: String) -> void:
	var next: float = STRIKE_R if reach > 0.0 else STRIKE_L
	if state == "kick":
		_off = 0.0; _in = 1.0
		_add("run1", next + lerpf(0.03, 0.115, clampf(state_t / 0.045, 0.0, 1.0)), 1.0)
	else:
		_off = 0.0 if push == 0.0 else 1.0 - smoothstep(0.045, clampf(hop_len * 0.6, 0.09, 0.19), state_t)
		_in = 1.0 - smoothstep(0.015, clampf(hop_len * 0.5, 0.06, 0.15), hop_len - state_t)
		var turning := smoothstep(0.05, 0.55, absf(zip)) # leaning is for a change of direction, straight ahead he simply leaps
		_zip = lerpf(_zip, clampf(zip * 1.6, -1.0, 1.0), 0.45)
		_add("dsh0l", 0.143, 1.0)
		_add("dsh0l", 0.343, 0.5 - 0.5 * _zip)
		_add("run1", (STRIKE_L if next == STRIKE_R else STRIKE_R) + 0.172 + 0.030 * clampf(state_t / maxf(hop_len, 0.1), 0.0, 1.0), 1.0 - turning)
		if push != 0.0: _add("run1", (STRIKE_R if push > 0.0 else STRIKE_L) + 0.172, _off)
		_add("run1", next, _in)
	_clips.play("movement/" + clip, 0.0)


## Every angle of an arc has its own look. A tapped E is the run carried through the air: pushes off in full stride, gathers
## the legs over the top, reaches ahead coming down. The longer E was held the more it opens up into the jump, and coming
## down fast he always dives with his arms back.
func _fly_pose(dt: float, fresh: bool) -> void:
	if _new_leap and state == "leap": # one leg after the other; both only when he goes nearly straight up
		_new_leap = false
		var steep := rad_to_deg(atan2(vy, maxf(Vector2(world_vel.x, world_vel.z).length(), 4.0)))
		pair = maxf(smoothstep(61.0, 63.0, steep), smoothstep(52.5, 55.0, vy)) if pair <= 0.0 else 0.0 # nearly straight up or as high as he can, and never twice in a row
		tuck = vary._rng.randf()
	elif fresh and state != "leap": pair = 0.0
	if state == "leap": _held_for = pair
	elif state in ["jump", "flip", "vault"] or fresh: _held_for = 1.0
	if fresh or _was_state != "leap" and state == "leap": _v0 = maxf(vy, 12.0)
	var to := _held_for * (1.0 - 0.8 * smoothstep(9.0, 30.0, -vy) * (1.0 if pair <= 0.0 else 0.0))
	_open = to if fresh else lerpf(_open, to, 1.0 - exp(-dt * 9.0))
	var down := 1.0 - smoothstep(0.03, 0.30, near) # the last moment before he comes down: the front leg goes for the spot
	if _open > 0.985 and down <= 0.0 and pair <= 0.0: return
	var bones: Array[int] = vary._bones
	var jump: Array[Quaternion] = []
	if pair > 0.0: _clips.seek(0.105, true) # straight, not open
	for b in bones: jump.append(skel.get_bone_pose_rotation(b))
	var hips := skel.get_bone_pose_position(_hips)
	var u := smoothstep(0.0, 1.0, clampf((_v0 - vy) / (2.0 * _v0), 0.0, 1.0))
	arc_u = maxf(u, down)
	_clips.play("movement/run1", 0.0); _clips.seek(lerpf(0.004 + 0.205 * u, 0.236, down), true)
	if pair > 0.0: # the arms stay back, as in the run
		for i in bones.size(): if vary.is_arm(bones[i]): jump[i] = skel.get_bone_pose_rotation(bones[i])
	for i in bones.size(): skel.set_bone_pose_rotation(bones[i], skel.get_bone_pose_rotation(bones[i]).slerp(jump[i], _open))
	skel.set_bone_pose_position(_hips, skel.get_bone_pose_position(_hips).lerp(hips, _open))
	if down * _held_for > 0.01 and pair <= 0.0: # after a big jump both legs come down, nearly side by side
		var now: Array[Quaternion] = []
		for b in bones: now.append(skel.get_bone_pose_rotation(b))
		var at := skel.get_bone_pose_position(_hips)
		_clips.play("movement/jmp0", 0.0); _clips.seek(0.635, true)
		for i in bones.size(): skel.set_bone_pose_rotation(bones[i], now[i].slerp(skel.get_bone_pose_rotation(bones[i]), down * _held_for) if vary.is_leg(bones[i]) else now[i])
		skel.set_bone_pose_position(_hips, at)
	_clips.play("movement/jmp0", 0.0)


## How long one move melts into the next. Only the picture: the controls never wait for it.
func _melt(was: String, clip: String) -> float:
	var from := was.get_slice(":", 0)
	if from == "" or from == state and was.get_slice(":", 1) == clip: return 0.0
	match state:
		"idle": return 0.34 if from in ["move", "skid"] else (0.22 if from in ["perch", "idle"] else 0.08)
		"skid": return 0.14
		"move": return 0.16 if from in ["idle", "perch"] else 0.12
		"jump", "leap", "flip": return 0.12
		"kick": return 0.03
		"dash": return 0.04
		"hop", "swoop": return 0.06 if from in ["kick", "hop", "swoop"] else 0.07
		"perch": return 0.08
		"wallhit": return 0.05
		"wallstand": return 0.26
	return 0.13


func _play_motion(clip: String, dt: float) -> void:
	var fresh: bool = state in IN_AIR and _was_state not in IN_AIR
	if fresh: _air_t = 0.07
	elif state == "flip" and _was_state != "flip": _air_t = 0.09
	if clip != _last_clip:
		if _last_clip == "": skel.reset_bone_poses()
		_clips.play("movement/" + clip, 0.0)
		if clip == "run1" and state == "move" and _was_state != "idle": _clips.seek(STRIKE_R if vary.lead() > 0.0 else STRIKE_L, true) # runs on with the foot that is in front
		_last_clip = clip
	var rate := 1.0
	if clip == "dsh0s": rate = _clips.current_animation_length / 0.075
	if clip == "dsh0l": rate = _clips.current_animation_length / 0.115
	if clip == "run1": rate = clampf(speed / 8.0, 0.55, 1.6)
	if clip == "lan0": rate = 0.43 / lerpf(0.16, 0.42, impact)
	var at := _moment(dt)
	if at >= 0.0: _clips.seek(clampf(at, 0.001, _clips.current_animation_length - 0.001), true)
	else: _clips.advance(dt * rate)
	if clip == "jmp0": _fly_pose(dt, fresh)
	if poses and calm > 0.0 and not poses.upright: poses.stand(dt, calm)
	if poses and _soar_w > 0.01 and (wind and state == "perch" or state in ["leap", "fall", "dive", "jump"]): poses.soar(dt, vy, wind, _soar_w)
	if state in ["hop", "swoop", "kick"]: _zip_pose(clip)
	_was_state = state
	_face_hill(dt)
	vary.source(dt, state + ":" + clip, _melt(vary.playing, clip), true)
	# Removing Storm root travel also removes crouch height. Restore sole contact.
	var lift := 0.0
	if state in ["idle", "move", "skid", "perch", "wallhit", "wallstand"]:
		lift = INF
		for side_name: String in ["l", "r"]:
			var prefix := code + "00t0 " + side_name
			lift = minf(lift, skel.get_bone_global_pose(skel.find_bone(prefix + " toe0")).origin.y - 0.04)
			lift = minf(lift, skel.get_bone_global_pose(skel.find_bone(prefix + " foot")).origin.y - 0.105)
		if clip == "run1": lift = minf(lift, 0.13)
	vary.pose(dt, true)
	_lean(dt, -lift)


## A steep hill turns his whole body with it, the way a wall does, and only what is left goes to his feet.
func _face_hill(dt: float) -> void:
	var goal := Quaternion.IDENTITY
	var normal := Vector3(-slope.x, 1.0, slope.y).normalized()
	if state in ["move", "idle", "skid"] and slope.length() > 0.05:
		var much := smoothstep(0.20, 1.10, slope.length()) * (lerpf(0.62, 0.74, clampf(-slope.y, 0.0, 1.0)) if state == "move" else 0.25)
		goal = Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, normal), much)
	_hill = _hill.slerp(goal, 1.0 - exp(-dt * 13.0))
	var rest := _hill.inverse() * normal
	ground = Vector2(-rest.x, rest.z) / maxf(rest.y, 0.3) if state in ["move", "idle", "skid"] else Vector2.ZERO


## On a slope the round bottom of what carries him touches beside him, so he stands higher than the ground right below.
func _sunk() -> float:
	return 0.32 * (sqrt(1.0 + slope.length_squared()) - 1.0) if state in ["move", "idle", "skid"] else 0.0


## Tips the whole body onto the wall, so the run itself stays the same one.
func _lean(dt: float, up: float) -> void:
	var goal := Quaternion.IDENTITY
	var out := 0.0 # moves him along his own upright, so the soles rest on whatever he stands on
	match state:
		"wallrun": goal = Quaternion(Vector3.BACK, deg_to_rad(34.0 * side))
		"climb": goal = Quaternion(Vector3.RIGHT, deg_to_rad(62.0))
		"cling": goal = Quaternion(Vector3.RIGHT, deg_to_rad(66.0)); out = 0.30
		"trunk": goal = Quaternion(Vector3.BACK, deg_to_rad(56.0 * side)); out = 0.39
		"wallhit": # feet on the wall, from whatever side it comes
			goal = Quaternion(Vector3.UP.cross(hit_n).normalized(), deg_to_rad(58.0))
			out = clampf((HIP_Y * 0.848 - hit_gap + 0.10) / 0.848, -0.1, 0.65) # one foot is in front of the other, so it would go into the wall
		"wallstand": # simply stands, only that the wall is his floor
			goal = Quaternion(Vector3.UP.cross(hit_n).normalized(), WALL_TIP)
			out = clampf(HIP_Y - hit_gap / sin(WALL_TIP), -0.1, 0.65)
		"kick":
			goal = Quaternion.from_euler(Vector3(deg_to_rad(-34.0 * maxf(kick_lean.y, 0.0)), 0, deg_to_rad(58.0 * side * kick_lean.x)))
			out = lerpf(-0.25, 0.05, clampf(maxf(absf(kick_lean.x), kick_lean.y), 0.0, 1.0))
		"leap", "dive", "fall", "jump":
			var path := rad_to_deg(atan2(vy, maxf(Vector2(world_vel.x, world_vel.z).length(), 6.0)))
			var open := clampf(-15.0 - vy * 0.45, -30.0, -8.0) if state in ["leap", "dive"] else 0.0
			goal = Quaternion(Vector3.RIGHT, deg_to_rad(lerpf(clampf(path * 0.55, -30.0, 26.0), open, _open))) # along the curve: up, over, down
			if pair > 0.0: goal = goal.slerp(Quaternion(Vector3.RIGHT, deg_to_rad(lerpf(-20.0, -32.0, arc_u * 2.0) if arc_u < 0.5 else lerpf(-32.0, -6.0, arc_u * 2.0 - 1.0))), pair)
			if _soar_w > 0.01: goal = goal.slerp(Quaternion(Vector3.RIGHT, deg_to_rad(-5.0 - 13.0 * clampf(Vector2(world_vel.x, world_vel.z).length() / 16.0, 0.0, 1.0) * (1.0 - smoothstep(4.0, 26.0, -vy)))), _soar_w)
			goal = Quaternion(Vector3.BACK, clampf(turn * 0.11, -0.38, 0.38)) * goal # leans into a bend of the arc
			var down := 1.0 - smoothstep(0.03, 0.26, near)
			if down > 0.0: goal = Quaternion.IDENTITY.slerp(goal, 1.0 - 0.75 * down); goal = Quaternion(Vector3.BACK, deg_to_rad(lean_to * 0.8 * down)) * goal
		"hop", "swoop":
			goal = Quaternion(Vector3.BACK, deg_to_rad(-17.0 * _zip * (1.0 - _in) + lean_to * 0.7 * _in)) * Quaternion(Vector3.RIGHT, deg_to_rad(clampf(hop_tilt * 0.8, -38.0, 38.0) * (1.0 - 0.6 * maxf(_in, _off))))
			out = lerpf(0.30, -0.10, maxf(_in, _off))
	if absf(into_next) > 0.02 and state in ["leap", "perch"]: goal = Quaternion(Vector3.BACK, deg_to_rad(19.0 * into_next)) * goal
	var f := 1.0 - exp(-dt * (34.0 if state in ["hop", "swoop", "kick", "wallhit"] else 20.0))
	_tip = _tip.slerp(goal, f)
	_out = lerpf(_out, out, f)
	# leans into a turn, with his feet staying where they are
	var bank := clampf(turn * 0.075 + swing * 0.045, -0.40, 0.40) * clampf((speed - 3.0) / 6.0, 0.0, 1.0) if state == "move" else 0.0
	for k in 2:
		_bank_v += ((bank - _bank) * 120.0 - _bank_v * 13.0) * minf(dt, 0.05) * 0.5
		_bank += _bank_v * minf(dt, 0.05) * 0.5
	lean_in = clampf(_bank / 0.36, -1.1, 1.1)
	var into := _hill * Quaternion(Vector3.BACK, _bank)
	into = into.normalized()
	var hip := Vector3.UP * HIP_Y
	_model.quaternion = into * _tip * Quaternion(Vector3.UP, PI)
	_model.position = Vector3.DOWN * _sunk() + into * (hip + _tip * (Vector3(0, up + _out, -0.034) - hip) + Vector3(0, 0, 0.24) * maxf(_tip.x, 0.0) * float(state in ["climb", "cling"]))


func socket(key: String) -> Vector3:
	if not imported: return j[key].global_position
	var limb := "Right" if key.ends_with("R") else "Left"
	limb += "Hand" if key.begins_with("hand") else "Foot"
	if _bone(limb) < 0: return j[key].global_position
	return skel.to_global(skel.get_bone_global_pose(_bone(limb)).origin)
