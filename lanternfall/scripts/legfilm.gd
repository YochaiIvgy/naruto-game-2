extends Node
## Prints where his feet and hips are through a clip, in his own space (x right, y up, z ahead), in metres.
var main: Node


func _ready() -> void:
	main.player.set_physics_process(false); main.player.set_process(false)
	var h := Hero.new(); h.code = "2nrt"; add_child(h); h.global_position = Vector3(0, 400, 0)
	h.set_state("idle", 0.01); h.animate(0.016)
	var s := h.skel
	h._model.quaternion = Quaternion(Vector3.UP, PI); h._model.position = Vector3.ZERO
	var at := func(k: String) -> Vector3:
		var p: Vector3 = h.to_local(s.to_global(s.get_bone_global_pose(h._bone(k)).origin)); return Vector3(p.x, p.y, -p.z)
	for what: Array in [["run1", 17], ["dsh0l", 15], ["nut0", 3], ["lan0", 9], ["dsh0s", 4], ["jmp0", 9]]:
		h._clips.play("movement/" + what[0], 0.0); var len: float = h._clips.current_animation_length
		print("== %s %.3f s" % [what[0], len])
		for i in what[1]:
			var t: float = len * i / (what[1] - 1); h._clips.seek(clampf(t, 0.001, len - 0.001), true)
			var hip: Vector3 = at.call("Hips"); var r: Vector3 = at.call("RightFoot"); var l: Vector3 = at.call("LeftFoot"); var n: Vector3 = at.call("neck")
			print("%.3f hip %.2f | R x%.2f y%.2f z%.2f | L x%.2f y%.2f z%.2f | neck x%.2f z%.2f" % [t, hip.y, r.x, r.y, r.z - hip.z, l.x, l.y, l.z - hip.z, n.x, n.z - hip.z])
	print("DONE"); get_tree().quit()
