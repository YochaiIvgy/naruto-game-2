import sys
f=sys.argv[1]+'/looktest.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
for o,n in [
("	main.hud.visible = false; main.clock_speed = 0.0\n","	main.clock_speed = 0.0\n	if args.has(\"--seen\"): await _seen(p); get_tree().quit(); return\n	main.hud.visible = false\n"),
("func _dots(p: Player)","""## What the player sees standing there, marks and all.
func _seen(p: Player) -> void:
	var sheet := Image.create(1600 * 2, 900 * 2, false, Image.FORMAT_RGB8)
	for i in 4:
		var at: Vector3 = VIEWS[i][0]; at.y = maxf(at.y, main.world.height(at.x, at.z))
		p.place(at, 0.0); main.cam.yaw = 0.0; main.cam.pitch = [0.05, -0.12, 0.12, 0.0][i]; main.cam.snap()
		await get_tree().create_timer(3.0).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(1600, 900)
		sheet.blit_rect(im, Rect2i(0, 0, 1600, 900), Vector2i(i % 2 * 1600, i / 2 * 900))
		print("others ", p.others.size(), " target ", p.target)
	sheet.save_jpg(ProjectSettings.globalize_path("res://../test_shots/look_seen.jpg"), 0.92)
	print("look saved seen")


func _dots(p: Player)"""),
]:
    assert s.count(o)==1,o; s=s.replace(o,n)
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
