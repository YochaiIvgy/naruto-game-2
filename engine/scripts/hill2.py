import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
('_t > 0.45 or _flip > 0.0: return false','_t > 1.6 or _flip > 0.0: return false'),
('	if hit.is_empty() or hit.normal.y < 0.45: return false\n','	if hit.is_empty() or hit.normal.y < 0.34: return false\n'),
('	if n.y > 0.45:\n','	if n.y > 0.33:\n'),
])
ed('hero.gd',[('* (0.62 if state == "move" else 0.25)','* (lerpf(0.62, 0.74, clampf(-slope.y, 0.0, 1.0)) if state == "move" else 0.25)')])
ed('vary.gd',[('	if s in CLIMBING or planted:\n		v["lR"]','	if hero.pair > 0.0 and s in ["leap", "fall", "dive"]: # he looks where he is going, not at the ground\n		v["h"].x += 24.0 * hero.pair; v["c"].x += 9.0 * hero.pair\n	if s in CLIMBING or planted:\n		v["lR"]')])
ed('hillfilm.gd',[
('	for w in WAYS.size():\n','	if OS.get_cmdline_user_args().has("--turns"): await _turns(c); return\n	for w in WAYS.size():\n'),
('func _ready() -> void:\n','''## Running on flat ground while the mouse swings: from behind, as he is seen in the game.
func _turns(c: Camera3D) -> void:
	var rows: Array[Image] = []
	var lean := 0.0; var after := 0.0
	for way in 3: # slow curves, quick flicks, one hard turn
		keys([]); p.place(Vector3(-332, main.world.height(-332, -184) + 0.1, -184), 0); main.cam.yaw = 0.0; main.cam.pitch = -0.16; main.cam.snap(); await ticks(20)
		keys(["fwd", "sprint"]); await ticks(90)
		var bits: Array[Image] = []; var said := []
		for f in 80:
			var dt := get_process_delta_time(); var t := f / 60.0
			main.cam.yaw += [cos(t * 4.7) * 2.2, signf(sin(t * 9.4)) * 3.2 * float(fmod(t, 0.334) < 0.17), 5.0 * float(t > 0.15 and t < 0.50)][way] / 60.0
			var back := Vector3(sin(p.facing), 0, cos(p.facing)); var to: Vector3 = p.shown + Vector3.UP * 0.9
			c.global_position = to + back * 7.0 + Vector3.UP * 1.0; c.look_at(to); c.make_current()
			await get_tree().process_frame
			lean = maxf(lean, absf(rad_to_deg(rig._bank))); if way == 2 and t > 0.55: after = minf(after, rad_to_deg(rig._bank))
			if f % 8 == 0 and bits.size() < 10:
				said.append("%d/%d" % [rad_to_deg(rig._bank), rad_to_deg(rig.swing)])
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var s := im.get_height()
					im = im.get_region(Rect2i((im.get_width() - s * 6 / 10) / 2, s * 20 / 100, s * 6 / 10, s * 6 / 10)); im.resize(168, 168); bits.append(im)
		print(["curves", "flicks", "one turn"][way], " lean/mouse degrees: ", said)
		var row := Image.create(1680, 168, false, Image.FORMAT_RGB8)
		for i in bits.size(): row.blit_rect(bits[i], Rect2i(0, 0, 168, 168), Vector2i(i * 168, 0))
		rows.append(row)
	print("leans up to %d degrees, swings %d degrees past upright after a turn" % [lean, -after])
	if DisplayServer.get_name() != "headless":
		var out := Image.create(1680, 168 * rows.size(), false, Image.FORMAT_RGB8)
		for i in rows.size(): out.blit_rect(rows[i], Rect2i(0, 0, 1680, 168), Vector2i(0, i * 168))
		out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/turns.jpg"), 0.9)
	keys([]); print("turns done"); get_tree().quit()


func _ready() -> void:
'''),
])
