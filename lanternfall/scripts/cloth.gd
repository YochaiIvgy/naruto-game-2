extends RefCounted
## Makes the fabric he wears move. Which parts are fabric comes from the skin's own colours and from the bones that carry them:
## loose at the cuffs, the hem and below the knee, tight at the belt, the collar and the shoulders. Hands, face and feet are left alone.
const LOOSE := {"clavicle": 0.25, "upperarm": 0.45, "arm bone01": 0.45, "arm bone02": 0.55, "arm bone03": 0.70, "arm bone04": 0.80, "arm bone05": 0.95, "arm bone06": 1.0, "forearm": 0.9, "sleeve": 1.0,
	"spine1": 0.30, "spine": 0.45, "wear": 1.0, "pelvis": 0.25, "thigh": 0.45, "foot bone01": 0.55, "foot bone02": 0.75, "foot bone03": 1.0, "foot bone04": 0.8, "hem": 1.0}
static var _made := {}
var mat_on: Array[MeshInstance3D] = []
var _beat := 0.0
var _life := 0.0
var _flow := Vector3.ZERO
var _pull := Vector3.ZERO     # the cloth has weight: it swings past and settles
var _hero: Node3D
var _limbs := []
var _bent := Vector4.ZERO


func _init(hero: Node3D) -> void:
	_hero = hero
	for n: String in ["RightArm RightForeArm", "LeftArm LeftForeArm", "RightUpLeg RightLeg", "LeftUpLeg LeftLeg"]:
		var a: int = hero._bone(n.split(" ")[0]); var b: int = hero._bone(n.split(" ")[1])
		_limbs.append([a, b, hero.skel.get_bone_global_rest(a).basis.orthonormalized().get_rotation_quaternion().inverse() * hero.skel.get_bone_global_rest(b).basis.orthonormalized().get_rotation_quaternion()])
	for mi: MeshInstance3D in hero._model.find_children("*", "MeshInstance3D", true, false):
		if not mi.name.to_lower().ends_with("body"): continue
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as BaseMaterial3D
			if m == null or not m.resource_name.ends_with("body1") or m.albedo_texture == null: continue
			var key: String = "%s%s%d" % [hero.code, mi.name, s]
			if not _made.has(key): _made[key] = [_weave(mi, s, m, hero.skel), _dye(m, hero)]
			mi.mesh = _made[key][0]; mi.set_surface_override_material(s, _made[key][1]); mat_on.append(mi)
			break


func _dye(m: BaseMaterial3D, hero: Node3D) -> ShaderMaterial:
	var out := ShaderMaterial.new(); out.shader = load("res://shaders/cloth.gdshader"); out.resource_name = m.resource_name
	for k: Array in [["tex", m.albedo_texture], ["tint", m.albedo_color], ["rough", m.roughness], ["shine", m.metallic_specular], ["metal", m.metallic]]: out.set_shader_parameter(k[0], k[1])
	var joints := PackedVector3Array()
	for l: Array in _limbs: joints.append(hero.skel.get_bone_global_rest(l[1]).origin)
	out.set_shader_parameter("joints", joints)
	return out


## The same body with two more things on every point: where it is when he stands straight and how loose it hangs, and which way is out.
func _weave(mi: MeshInstance3D, which: int, m: BaseMaterial3D, skel: Skeleton3D) -> ArrayMesh:
	var old: Mesh = mi.mesh; var fresh := ArrayMesh.new()
	var image := m.albedo_texture.get_image()
	if image.is_compressed(): image.decompress()
	var binds: Array[String] = []
	for i in mi.skin.get_bind_count(): binds.append(String(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != &"" else skel.get_bone_name(mi.skin.get_bind_bone(i)))
	var loose := PackedFloat32Array()
	for b in binds:
		var v := 0.0; var best := 0
		if not ("nub" in b or "hand" in b or "finger" in b): for k: String in LOOSE: if b.to_lower().ends_with(k) and k.length() > best: v = LOOSE[k]; best = k.length()
		loose.append(v)
	for s in old.get_surface_count():
		var a := old.surface_get_arrays(s); var flags: int = old.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		if s == which:
			var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var each := bones.size() / p.size()
			var amp := PackedFloat32Array(); amp.resize(p.size())
			var spots := {}
			for i in p.size():
				var c := image.get_pixel(clampi(int(fposmod(uv[i].x, 1.0) * image.get_width()), 0, image.get_width() - 1), clampi(int(fposmod(uv[i].y, 1.0) * image.get_height()), 0, image.get_height() - 1))
				var skin := c.r > 0.6 and c.s < 0.45
				var orange := c.r > 0.6 and c.s >= 0.45
				if not skin and (orange or p[i].y > 0.46): for k in each: amp[i] += w[i * each + k] * loose[bones[i * each + k]]
				var key := Vector3i((p[i] * 5000.0).round())
				if not spots.has(key): spots[key] = [Vector3.ZERO, 1.0]
				spots[key][0] += n[i]; spots[key][1] = minf(spots[key][1], amp[i])
			var one := PackedFloat32Array(); var two := PackedFloat32Array()
			for i in p.size(): # points that lie on each other move together, so no seam opens
				var sp: Array = spots[Vector3i((p[i] * 5000.0).round())]
				var out: Vector3 = (sp[0] as Vector3).normalized() if (sp[0] as Vector3).length() > 0.05 else n[i]
				var tan := Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2]); var bi := n[i].cross(tan) * t[i * 4 + 3]
				one.append_array([p[i].x, p[i].y, p[i].z, sp[1]]); two.append_array([out.dot(tan), out.dot(bi), out.dot(n[i]), 0.0])
			a[Mesh.ARRAY_CUSTOM0] = one; a[Mesh.ARRAY_CUSTOM1] = two
			flags |= (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
		fresh.surface_set_material(s, old.surface_get_material(s))
	return fresh


## speed: how he really moves through the air, metres a second.
func step(dt: float, speed: Vector3, skel: Skeleton3D) -> void:
	if mat_on.is_empty() or dt <= 0.0: return
	var fast := speed.length()
	var goal := smoothstep(1.0, 17.0, fast)
	_life = lerpf(_life, goal, 1.0 - exp(-dt * (9.0 if goal > _life else 3.5))) # the folds die down slowly
	_beat = fmod(_beat + dt * (1.6 + minf(fast, 34.0) * 1.15), TAU * 100.0)
	var to := skel.global_basis.orthonormalized().inverse() * (-speed / maxf(fast, 6.0))
	var left := minf(dt, 0.05)
	while left > 0.0:
		var h := minf(left, 1.0 / 120.0); left -= h
		_pull += ((to - _flow) * 210.0 - _pull * 13.0) * h; _flow += _pull * h
	var bent := Vector4.ZERO
	for i in 4:
		var l: Array = _limbs[i]; var straight: Quaternion = l[2]
		var now := skel.get_bone_global_pose(l[0]).basis.orthonormalized().get_rotation_quaternion().inverse() * skel.get_bone_global_pose(l[1]).basis.orthonormalized().get_rotation_quaternion()
		bent[i] = smoothstep(0.25, 1.9, now.angle_to(straight))
	_bent = _bent.lerp(bent, 1.0 - exp(-dt * 22.0))
	for mi in mat_on:
		mi.set_instance_shader_parameter("flow", _flow); mi.set_instance_shader_parameter("beat", _beat); mi.set_instance_shader_parameter("life", _life); mi.set_instance_shader_parameter("bent", _bent)
