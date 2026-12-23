extends "res://scripts/standfilm.gd"
## Every move has to look the same whether he stood still before it or not: nothing of the standing may stay on him.


func _ready() -> void:
	p = main.player; main.clock_speed = 0.0; await ticks(30); rig = p.rig
	filming = DisplayServer.get_name() != "headless"
	if filming: c = Camera3D.new(); c.fov = 42; main.hud.hide(); add_child(c)
	var rows := []; var seen := []
	for before: String in ["nothing", "standing still", "a throw", "nothing again"]:
		var wait := 640 if before == "standing still" else 6
		var row := []; var m := {}
		for keys_on: Array in [["fwd"], ["fwd", "sprint"]]:
			keys([]); p.place(Vector3(14, 3.4, 84), 0); main.cam.yaw = PI; main.cam.snap(); p.facing = PI; await ticks(wait)
			if wait > 100: print("stood: calm %.2f" % rig.calm)
			if before == "a throw":
				Input.action_press("jump"); await ticks(150); Input.action_release("jump"); var soared := 0
				for k in 1500:
					await ticks(1); soared += int(rig.soar)
					if p.state == Player.S.GROUND and k > 60: break
				print("threw: in the pose for %d steps" % soared); p.place(Vector3(14, 3.4, 84), 0); main.cam.yaw = PI; main.cam.snap(); p.facing = PI; await ticks(6)
			keys(keys_on); await ticks(34)
			var bones := []
			var low := []; var hips := []; var legs := []
			for f in 40:
				await get_tree().process_frame
				var y: Array = _feet().map(func(v: Vector3) -> float: return v.y - p.shown.y)
				low.append(minf(y[0], y[1])); hips.append(rig.skel.to_global(rig.skel.get_bone_global_pose(rig._hips).origin).y - p.shown.y); legs.append(absf(_feet()[0].distance_to(_feet()[1])))
				var turns := []
				for n: String in ["Hips", "Spine", "RightUpLeg", "RightLeg", "RightFoot", "LeftUpLeg", "LeftLeg", "LeftFoot"]: if rig._bone(n) >= 0: turns.append(rig.skel.get_bone_global_pose(rig._bone(n)).basis.orthonormalized().get_rotation_quaternion())
				bones.append([rig._clips.current_animation_position, turns])
				if filming and f % 12 == 0:
					var to: Vector3 = p.shown + Vector3.UP * 0.85; var v := Basis(Vector3.UP, p.facing)
					row.append(await big(to + v * Vector3(3.4, 0.1, 0), to))
			for a: Array in [low, hips, legs]: a.sort()
			m[" ".join(keys_on)] = [low[0], low[20], hips[0], hips[20], hips[-1], legs[20], legs[-1], bones]
		seen.append(m); rows.append(row)
	if filming: strip(rows, "afterstand")
	for r in range(1, seen.size()):
		for k: String in seen[0]:
			var off: Array = [0.0, 0]; var sum := 0.0
			for a: Array in seen[r][k][7]: # the same moment of the run, bone by bone
				var near: Array = []; var next: Array = [] # the pictures just before and just after that moment, the swing in between worked out
				for b: Array in seen[0][k][7]:
					if b[0] <= a[0] and (near.is_empty() or b[0] > near[0]): near = b
					if b[0] >= a[0] and (next.is_empty() or b[0] < next[0]): next = b
				if near.is_empty() or next.is_empty() or next[0] - near[0] > 0.03: continue
				off[1] += 1; var worst := 0.0; var u: float = clampf((a[0] - near[0]) / maxf(next[0] - near[0], 0.0001), 0.0, 1.0)
				for i in a[1].size(): worst = maxf(worst, rad_to_deg((a[1][i] as Quaternion).angle_to((near[1][i] as Quaternion).slerp(next[1][i], u))))
				sum += worst
			var mean: float = sum / maxf(off[1], 1.0)
			check("runs the same after %s: %s" % [["", "standing still", "a throw", "nothing again"][r], k], off[1] > 20 and mean < 9.0, "bones off by %.1f degrees over %d pictures" % [mean, off[1]])
	print("RESULT  %d failed" % fails); get_tree().quit()
