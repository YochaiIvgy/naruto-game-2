import sys
R=sys.argv[1]
open(R+'/looktest.gd','w',newline='\n').write('''extends Node
## Fixed views of the world with GPU timings, to compare the light before and after a change.
var main: Node3D
const VIEWS := [
	[Vector3(14, 3.4, 60), 0.0, Vector3(3.2, 2.3, 6.5), Vector3(-1, 1.6, -9)],        # street
	[Vector3(20.6, 14.7, 46), 0.0, Vector3(-3.5, 2.6, 6.0), Vector3(-2, -1.0, -12)],  # over the roofs
	[Vector3(-190, 0, 40), 0.0, Vector3(2.6, 1.6, 5.5), Vector3(-2, 2.6, -10)],       # forest
	[Vector3(-332, 0, -184), 0.0, Vector3(2.2, 1.8, 5.5), Vector3(-3, 2.0, -12)],     # meadow
	[Vector3(4, 0.6, 226), 0.0, Vector3(9.0, 3.0, 14.0), Vector3(0, 3.0, -10)],       # lake
	[Vector3(14, 3.4, 20), PI, Vector3(-0.9, 1.5, -2.3), Vector3(0, 1.25, 0)],        # close on the hero
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := "now"
	for a in args: if a.begins_with("--tag="): tag = a.substr(6)
	var p: Player = main.player
	p.choose_character("original"); main.hud.visible = false; main.clock_speed = 0.0
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var c := Camera3D.new(); c.fov = 62; add_child(c)
	var out := Image.create(960 * 2, 540 * 3, false, Image.FORMAT_RGB8)
	var sum := 0.0; var said := ""
	for i in VIEWS.size():
		var v: Array = VIEWS[i]
		var at: Vector3 = v[0]
		at.y = maxf(at.y, main.world.height(at.x, at.z))
		p.place(at, v[1]); p.locked = true; main.cam.yaw = v[1]; main.cam.snap()
		await get_tree().create_timer(0.8).timeout
		c.global_position = p.shown + v[2]; c.look_at(p.shown + v[3]); c.current = true
		await get_tree().create_timer(2.6).timeout
		var gpu := 0.0
		for k in 20:
			await RenderingServer.frame_post_draw
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 20.0
		sum += gpu; said += " %.1f" % gpu
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(i % 2 * 960, i / 2 * 540))
	out.save_jpg(ProjectSettings.globalize_path("res://../test_shots/look_%s.jpg" % tag), 0.92)
	print("look saved ", tag, " at ", get_viewport().get_visible_rect().size, " GPU ms per view:", said, "  average %.1f" % (sum / VIEWS.size()))
	get_tree().quit()
''')
f=R+'/main.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode().replace('\r\n','\n')
o='''	elif args.has("--strips"):
'''; assert s.count(o)==1
s=s.replace(o,'''	elif args.has("--look"):
		var t: Node = load("res://scripts/looktest.gd").new()
		t.main = self
		add_child(t)
'''+o)
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode())
