extends "res://scripts/standfilm.gd"
## Every character in the stance that came with it, next to each other, with the numbers: who simply stands there?


func _ready() -> void:
	p = main.player; main.clock_speed = 0.0; await ticks(30)
	filming = DisplayServer.get_name() != "headless"
	if filming: c = Camera3D.new(); c.fov = 34; main.hud.hide(); add_child(c)
	var rows := [[], []]; var names := []
	for code: String in ["2itc", "2ssk", "2kks", "2fou", "2jry", "2gar", "2nej", "2pea", "2hdn", "2ksm", "2orc", "2ddr", "2tob", "2kbt", "2sgt", "3mfn", "9ind", "2roc", "2guy", "2nrt"]:
		p.choose_character(code); rig = p.rig; keys([]); p.place(Vector3(14, 3.4, 84), 0); main.cam.yaw = PI; main.cam.snap(); p.facing = PI; await ticks(110)
		if not rig._clips.has_animation("movement/nut0"): print(code, " has no stance"); continue
		var at := func(n: String) -> Vector3: return (rig.skel.global_transform * rig.skel.get_bone_global_pose(rig._bone(n)).origin) - p.shown
		var leg: float = rig.THIGH + rig.SHIN; var v := Basis(Vector3.UP, p.facing).inverse()
		var r: Vector3 = v * at.call("RightFoot"); var l: Vector3 = v * at.call("LeftFoot"); var hr: Vector3 = v * at.call("RightHand"); var hl: Vector3 = v * at.call("LeftHand"); var hips: Vector3 = v * at.call("Hips")
		print("%s  hips %.2f of standing, feet apart %.2f side %.2f front, hands R %s L %s, lasts %.2f s, bones %d calm %.1f" % [code, hips.y / rig.HIP_Y, absf(r.x - l.x) / leg, absf(r.z - l.z) / leg, ((hr - hips) / leg).snapped(Vector3.ONE * 0.01), ((hl - hips) / leg).snapped(Vector3.ONE * 0.01), rig._clips.get_animation("movement/nut0").length, rig.skel.get_bone_count(), rig.calm])
		if filming:
			var to: Vector3 = p.shown + Vector3.UP * rig.HIP_Y * 0.98; var w := Basis(Vector3.UP, p.facing)
			rows[0].append(await big(to + w * Vector3(-0.8, 0.1, -3.6), to)); rows[1].append(await big(to + w * Vector3(3.7, 0.1, 0), to))
	if filming: strip(rows, "standpick")
	print("RESULT  0 failed"); get_tree().quit()
