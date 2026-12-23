extends Node
## Close side pictures of the head while standing, running, stopping and leaping.
var main: Node3D


func _ready() -> void:
	var p: Player = main.player
	p.choose_character("2nrt"); main.hud.visible = false; main.clock_speed = 0.0
	var c := Camera3D.new(); c.fov = 40; add_child(c); c.current = true
	var out := Image.create(480 * 4, 400 * 4, false, Image.FORMAT_RGB8)
	p.place(Vector3(14, 3.4, 84), 0.0); main.cam.yaw = 0.0; main.cam.snap()
	await get_tree().create_timer(1.5).timeout
	var n := 0
	for row in 4:
		if row == 1: Input.action_press("fwd"); Input.action_press("sprint")
		if row == 1: await get_tree().create_timer(1.2).timeout
		if row == 2: Input.action_release("fwd"); Input.action_release("sprint")
		if row == 3:
			await get_tree().create_timer(0.6).timeout
			Input.action_press("jump"); await get_tree().create_timer(0.1).timeout; Input.action_release("jump")
		for col in 4:
			for k in 5:
				await get_tree().process_frame
				var head := p.rig.skel.global_transform * p.rig.skel.get_bone_global_pose(p.rig._bone("Head")).origin
				c.global_position = head + p.rig.global_basis * Vector3(1.9, 0.25, 0.75); c.look_at(head + p.rig.global_basis * Vector3(0, -0.05, 0.22))
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			im = im.get_region(Rect2i(im.get_width() / 2 - im.get_height() * 3 / 5, 0, im.get_height() * 6 / 5, im.get_height()))
			im.resize(480, 400, Image.INTERPOLATE_LANCZOS)
			out.blit_rect(im, Rect2i(0, 0, 480, 400), Vector2i(col * 480, row * 400))
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/hair.jpg"), 0.92)
	print("hair saved")
	get_tree().quit()
