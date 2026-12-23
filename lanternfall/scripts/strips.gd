extends Node
## Films moves from the side as frame strips, for judging the animation.
var main: Node
func _ready() -> void:
	var p: Player = main.player
	main.clock_speed = 0.0
	main.hud.visible = false
	var c := Camera3D.new()
	c.fov = 32
	add_child(c)
	var out := Image.create(300 * 9, 330 * 5, false, Image.FORMAT_RGB8)
	var plan := [["run", ["fwd"], 0.9, 0.045, Vector3(14, 3.3, 80)], ["sprint", ["fwd", "sprint"], 1.3, 0.033, Vector3(14, 3.3, 80)], ["jump", ["fwd", "sprint"], 0.9, 0.085, Vector3(14, 3.3, 80)], ["double", ["fwd", "sprint"], 0.7, 0.07, Vector3(14, 3.3, 80)], ["stop", ["fwd", "sprint"], 1.2, 0.055, Vector3(14, 3.3, 80)]]
	for r in plan.size():
		var q: Array = plan[r]
		for a in ["fwd", "sprint", "jump"]: Input.action_release(a)
		p.place(q[4], 0); main.cam.yaw = 0.0
		c.current = false; main.cam.cam.current = true
		await get_tree().create_timer(0.4).timeout
		for a in q[1]: Input.action_press(a)
		await get_tree().create_timer(q[2]).timeout
		if q[0] in ["jump", "double"]: Input.action_press("jump")
		if q[0] == "double":
			await get_tree().create_timer(0.3).timeout
			Input.action_release("jump"); await get_tree().physics_frame; Input.action_press("jump")
		if q[0] == "stop":
			for a in q[1]: Input.action_release(a)
		c.current = true
		var t := 0.0
		for f in 9:
			while t < f * q[3]:
				await get_tree().process_frame
				t += get_process_delta_time()
			var look := p.shown + Vector3.UP * 0.95
			c.global_position = look + Vector3(-5.2, 0.25, -1.2)
			c.look_at(look)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var s := im.get_height()
			var part := im.get_region(Rect2i(im.get_width() / 2 - int(s * 0.455), 0, int(s * 0.91), s))
			part.resize(300, 330)
			out.blit_rect(part, Rect2i(0, 0, 300, 330), Vector2i(f * 300, r * 330))
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/strips.jpg"), 0.88)
	print("strips saved")
	get_tree().quit()
