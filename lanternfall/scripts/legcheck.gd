extends "res://scripts/chaintest.gd"
## Plays through trees and roofs with the real controls and measures only his legs, on every picture he shows.
var rig: Hero
var wide := {}      # move -> widest his feet were apart sideways, metres
var over := {}      # move -> [pictures with the feet far apart, all pictures]
var lands := 0; var kept := 0; var odd := []
var trunks := 0; var bent := 0; var tall := []
var hold_t := 0.0; var land_t := 9.0; var ahead := 0.0; var from := ""; var was := ""; var prev_ahead := 0.0; var judged := true


func feet() -> Array:
	var s := rig.skel; var out := []
	for k: String in ["RightFoot", "LeftFoot", "Hips"]: out.append(rig.vary._to_body * s.get_bone_global_pose(rig._bone(k)).origin * rig.vary._unit)
	return out


func _look(dt: float) -> void:
	var f := feet(); var st := rig.state
	var x: float = f[0].x - f[1].x; var z: float = f[1].z - f[0].z # more than 0: the right foot is in front
	if st in ["hop", "swoop", "kick", "leap", "perch", "trunk"]:
		wide[st] = maxf(wide.get(st, 0.0), absf(x))
		over[st] = over.get(st, [0, 0]); over[st][1] += 1; over[st][0] += int(absf(x) > 0.45)
	if st != was:
		if st == "perch" and was in ["leap", "hop", "swoop"]: ahead = prev_ahead; from = was; land_t = 0.0; judged = false
		if st == "trunk": land_t = 0.0; judged = true
		was = st
	land_t += dt
	if st == "perch" and not judged and land_t > 0.32:
		judged = true
		if absf(ahead) > 0.12:
			lands += 1; kept += int(signf(ahead) == signf(z))
			if signf(ahead) != signf(z): odd.append("%s %.2f>%.2f" % [from, ahead, z])
	if st == "trunk" and land_t > 0.25 and land_t < 0.25 + dt * 1.5:
		trunks += 1; var reach: float = minf(f[0].distance_to(f[2]), f[1].distance_to(f[2])); bent += int(reach < 0.62); tall.append(snappedf(reach, 0.01))
	prev_ahead = z


func _ready() -> void:
	p = main.player; p.choose_character("2nrt"); main.clock_speed = 0.0
	await ticks(20)
	rig = p.rig
	get_tree().process_frame.connect(func() -> void: _look(get_process_delta_time()))
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var part := 1 if OS.get_cmdline_user_args().has("--part2") else 0
	for start: Array in [[Vector3(14, 3.4, 84), Vector3(40, 3, -125)], [Vector3(-150, 30, 40), Vector3(-230, 14, 60)], [Vector3(-190, 30, 60), Vector3(-60, 10, 160)], [Vector3(-170, 30, 90), Vector3(-260, 10, -80)]].slice(part * 2, part * 2 + 2):
		keys([]); p.place(start[0], 0); turn_to(start[1], 1.0); keys(["fwd"]); await ticks(70)
		for n in 45:
			if n >= 12 and (trunks > 0 or start[0].y < 10.0): break # goes on through the trees until he has been on a trunk
			if n in [22, 34]: keys([]); p.place(start[0], 0); turn_to(start[1] + Vector3(n - 28, 0, 28 - n) * 4.0, 1.0); keys(["fwd"]); await ticks(70)
			main.cam.yaw += rng.randf_range(-0.5, 0.5)
			if n % 2 == 0: press("hop")
			else: Input.action_press("launch"); await ticks([4, 4, 60, 110][rng.randi() % 4]); Input.action_release("launch")
			for k in 230: await ticks(1); if k > 12 and p.state in [Player.S.PERCH, Player.S.GROUND]: break
			await ticks(48) # long enough to see which foot he ends up on
	var bad := []; var all := 0; var far := 0
	for k: String in over:
		if k == "trunk": continue
		far += over[k][0]; all += over[k][1]
		bad.append("%s %.2f m" % [k, wide[k]])
	check("legs stay together", far < all * 0.02, "%d of %d pictures with his feet more than 45 cm apart; widest: %s" % [far, all, bad])
	check("lands with the leg that was in front", lands > 2 and kept >= lands * 0.9, "%d of %d landings %s" % [kept, lands, odd])
	check("crouches on the side of a tree", trunks > 0 and bent >= trunks * 0.9, "%d of %d times, hip to foot %s m" % [bent, trunks, tall])
	keys([]); print("RESULT  %d failed" % fails); get_tree().quit()
