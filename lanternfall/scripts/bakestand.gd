extends SceneTree
## Copies how one character stands into assets/idle.json, bone by bone, so that another one can stand like that.
## Run: godot --headless --path lanternfall -s res://scripts/bakestand.gd
const FROM := "2itc"
const TO := "2nrt"
const FRAMES := 54


func _initialize() -> void:
	var a: Node3D = load("res://assets/roster/%s.glb" % FROM).instantiate(); var b: Node3D = load("res://assets/%s.glb" % TO).instantiate()
	root.add_child(a); root.add_child(b); await process_frame; await process_frame
	var sa: Skeleton3D = a.find_children("*", "Skeleton3D", true, false)[0]; var sb: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = a.find_children("*", "AnimationPlayer", true, false)[0]
	var key := FROM + "nut0"; var clip := player.get_animation(key)
	var pairs := {}; var apart := []
	for i in sb.get_bone_count():
		var n := sb.get_bone_name(i)
		if not n.begins_with(TO + "00t0 "): continue
		var suffix := n.trim_prefix(TO + "00t0 "); var j := sa.find_bone(FROM + "00t0 " + suffix)
		if j < 0 or "hair" in suffix or "sleeve" in suffix or "wear" in suffix or "hem" in suffix or "nub" in suffix: continue
		pairs[suffix] = [i, j]
		var off := rad_to_deg(sb.get_bone_global_rest(i).basis.orthonormalized().get_rotation_quaternion().angle_to(sa.get_bone_global_rest(j).basis.orthonormalized().get_rotation_quaternion()))
		if off > 3.0: apart.append("%s %.0f" % [suffix, off])
	print("bones in both: ", pairs.size(), "  built differently: ", apart)
	player.play(key)
	var out := {"from": FROM + " nut0", "length": clip.length, "bones": {}, "hips": []}; var at := []; var move := {}
	for s: String in pairs: out.bones[s] = []
	for f in FRAMES:
		player.seek(clip.length * f / FRAMES, true)
		for s: String in pairs:
			var j: int = pairs[s][1]
			var q := (sa.get_bone_global_pose(j).basis.orthonormalized().get_rotation_quaternion() * sa.get_bone_global_rest(j).basis.orthonormalized().get_rotation_quaternion().inverse()).normalized()
			var all: Array = out.bones[s]
			if not all.is_empty():
				var last: Array = all[-1]
				if q.dot(Quaternion(last[0], last[1], last[2], last[3])) < 0.0: q = -q
			all.append([snappedf(q.x, 0.00001), snappedf(q.y, 0.00001), snappedf(q.z, 0.00001), snappedf(q.w, 0.00001)])
		at.append(sa.get_bone_global_pose(pairs["pelvis"][1]).origin)
		for s: String in ["r hand", "l hand", "head", "r foot", "l foot"]: move[s] = move.get(s, []) + [sa.get_bone_global_pose(pairs[s][1]).origin]
	var middle := Vector3.ZERO
	for v: Vector3 in at: middle += v / FRAMES
	var leg := sa.get_bone_global_rest(pairs["r thigh"][1]).origin.distance_to(sa.get_bone_global_rest(pairs["r calf"][1]).origin) + sa.get_bone_global_rest(pairs["r calf"][1]).origin.distance_to(sa.get_bone_global_rest(pairs["r foot"][1]).origin)
	for v: Vector3 in at: var w := (v - middle) / leg; out.hips.append([snappedf(w.x, 0.00001), snappedf(w.y, 0.00001), snappedf(w.z, 0.00001)])
	for s: String in move:
		var box := AABB(move[s][0], Vector3.ZERO)
		for v: Vector3 in move[s]: box = box.expand(v)
		print(s, " moves ", (box.size * 100.0).snapped(Vector3.ONE * 0.1), " cm")
	print("leg ", leg, "  length ", clip.length)
	FileAccess.open("res://assets/idle.json", FileAccess.WRITE).store_string(JSON.stringify(out, "", false)); print("written"); quit()
