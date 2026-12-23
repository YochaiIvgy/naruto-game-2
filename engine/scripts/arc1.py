import sys
R=sys.argv[1]
def ed(f,reps):
    b=open(R+'/'+f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
    for o,n in reps:
        assert s.count(o)==1,(f,s.count(o),o[:90]); s=s.replace(o,n)
    open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
ed('player.gd',[
("const LEAP := 29.0 ","const LEAP := 21.0 "),("const LEAP_UP := 12.0\n","const LEAP_UP := 19.0\n"),
("g = 22.0 if velocity.y > 4.0 else 10.5 if velocity.y > -4.0 else 27.0 # the hang at the top is where he picks the next spot","g = 30.0 if absf(velocity.y) > 4.5 else 19.0 # one round arc, same way up as down, a touch lighter over the top"),
("	if _leaping and h.length() > 23.0: h = h.move_toward(h.normalized() * 23.0, 6.0 * dt)\n",""),
("(cam.pitch + 0.16) * 14.0, 9.0, 19.0)","(cam.pitch + 0.16) * 14.0, 16.0, 25.0)"),
("(0.3 + d * 0.025 if _through else 0.8 + d * 0.07) # with nothing","(1.6 + d * 0.14 if _through else 0.8 + d * 0.07) # with nothing"),
("(0.7 if air else 1.8)), b]","(0.7 if air else 3.4 if _through else 1.8)), b]"),
])
ed('rig.gd',[("clampf(-48.0 + vy * 1.6, -72.0, -28.0)","clampf(-46.0 + vy * 1.5, -76.0, -18.0)")])
ed('hud.gd',[
# calmer: smaller, no snapping
("			var snap := 1.0 if locked else 1.0 + 0.7 * maxf(1.0 - player.target_t / 0.12, 0.0) # closes on a new spot\n",""),
("(8.0 if locked else 21.0) * k * snap - out","(4.0 if locked else 11.0) * k - out"),
("out * ((26.0 if locked else 13.0) * k + fat * 1.3)","out * ((9.0 if locked else 6.5) * k + fat * 1.3)"),
("((15.0 if locked else 17.0) * k + fat * 0.7)","((5.5 if locked else 8.0) * k + fat * 0.7)"),
("ink, 8.0 * k + fat * 0.9, true)","ink, 3.6 * k + fat * 0.9, true)"),
("if not locked: c.draw_circle(s, 6.0 * k + fat * 0.5, ink)","if not locked: c.draw_circle(s, 2.6 * k + fat * 0.5, ink)"),
("		var fat := 5.0 * k if pass_i == 0 else 0.0\n","		var fat := 3.0 * k if pass_i == 0 else 0.0\n"),
("			var r := 17.0 * k + fat * 0.75\n			c.draw_arc(s, 29.0 * k, 0.0, TAU, 40, ink, 4.0 * k + fat, true)\n","			var r := 7.0 * k + fat * 0.75\n			c.draw_arc(s, 13.0 * k, 0.0, TAU, 32, ink, 2.0 * k + fat, true)\n"),
("c.draw_circle(s, 4.5 * k + fat * 0.5, ink)","c.draw_circle(s, 3.0 * k + fat * 0.5, ink)"),
("var tip := s + d * 25.0 * k","var tip := s + d * 16.0 * k"),
("var arm := 10.0 * k + (1.8 * k if pass_i == 0 else 0.0)","var arm := 6.0 * k + (1.0 * k if pass_i == 0 else 0.0)"),
("tip - d * arm - side * arm]), ink, 4.0 * k + fat, true)","tip - d * arm - side * arm]), ink, 2.6 * k + fat, true)"),
("	c.draw_circle(s, 11.0 * k, Color(0.04, 0.02, 0.07, 0.8))\n	c.draw_circle(s, 7.5 * k, VIOLET)","	c.draw_circle(s, 4.6 * k, Color(0.04, 0.02, 0.07, 0.45))\n	c.draw_circle(s, 3.0 * k, Color(VIOLET, 0.65))"),
])
ed('chaintest.gd',[("p.h.length() > 24.0 and p.h.length() < 34.0 and p.velocity.y > 7.0,","p.h.length() > 17.0 and p.h.length() < 26.0 and p.velocity.y > 14.0,")])

open(R+'/loose.gd','w',newline='\n').write('''extends RefCounted
## Real physics for whatever hangs loose on a skeleton: hair and headband tails.
## Every bone chain is a string of weights with gravity, air, its own weight lagging behind the body,
## a fixed length (so nothing ever stretches) and the head and back in its way.
const STEP := 1.0 / 120.0
const TAILS := ["ponytail", "ribbon", "muffler"]
#                 pull to rest shape, how far a joint bends, air grip, flutter, gravity, slowing down
const HAIR := {"pull": 0.050, "bend": 0.38, "air": 0.62, "flutter": 0.20, "fall": 1.5, "slow": 11.0, "lag": 0.45}
const TAIL := {"pull": 0.0012, "bend": 1.25, "air": 2.0, "flutter": 1.30, "fall": 9.8, "slow": 3.2, "lag": 0.55}

var skel: Skeleton3D
var chains: Array[Dictionary] = []
var _head := -1
var _hips := -1
var _neck := -1
var _speed := Vector3.ZERO
var _was := Vector3.INF
var _left := 0.0
var _time := 0.0


func _init(s: Skeleton3D, head: int, neck: int, hips: int) -> void:
	skel = s; _head = head; _neck = neck; _hips = hips
	for i in skel.get_bone_count():
		if _kind(i) != "" and (skel.get_bone_parent(i) < 0 or _kind(skel.get_bone_parent(i)) == ""): _grow(i)


func _kind(i: int) -> String:
	var n := skel.get_bone_name(i).to_lower()
	for t: String in TAILS: if t in n: return "tail"
	return "hair" if "hair" in n else ""


func _grow(i: int) -> void:
	var kids: Array = Array(skel.get_bone_children(i)).filter(func(k: int) -> bool: return _kind(k) != "")
	if kids.size() > 1: # a knot: it stays put, what hangs from it moves
		for k: int in kids: _grow(k)
		return
	var bones: Array[int] = []
	var tip := Vector3.ZERO
	var at := i
	while true:
		bones.append(at)
		var next: Array = Array(skel.get_bone_children(at)).filter(func(k: int) -> bool: return _kind(k) != "")
		if next.is_empty(): break
		if skel.get_bone_name(next[0]).to_lower().ends_with("nub"): tip = skel.get_bone_rest(next[0]).origin; break
		at = next[0]
	var kind := _kind(i)
	if tip.length() < 0.0001:
		var last := skel.get_bone_global_rest(at)
		if bones.size() > 1: tip = last.basis.inverse() * (last.origin - skel.get_bone_global_rest(bones[-2]).origin)
		elif _head >= 0: # a single spike points away from the middle of the head
			var size := skel.global_basis.get_scale().y
			var middle := skel.get_bone_global_rest(_head).origin + skel.global_basis.inverse() * Vector3.UP * 0.10 
			tip = last.basis.inverse() * ((last.origin - middle).normalized() * 0.10 / maxf(size, 0.0001))
	if tip.length() < 0.0001: return
	chains.append({"bones": bones, "tip": tip, "tail": kind == "tail", "set": TAIL if kind == "tail" else HAIR, "p": [], "o": [], "seed": chains.size() * 2.39})


## Before the body is posed: lets an animation set these bones again, or puts them back in their own shape.
func begin() -> void:
	for c in chains:
		for b: int in c.bones: skel.set_bone_pose_rotation(b, skel.get_bone_rest(b).basis.get_rotation_quaternion())


func step(dt: float) -> void:
	if chains.is_empty() or dt <= 0.0: return
	var world := skel.global_transform
	var here := (world * skel.get_bone_global_pose(maxi(_head, 0))).origin
	var fresh := _was == Vector3.INF or here.distance_to(_was) > 4.0 or dt > 0.12
	var moved := Vector3.ZERO if fresh else here - _was
	_was = here
	var before := _speed
	_speed = Vector3.ZERO if fresh else _speed.lerp(moved / dt, 1.0 - exp(-dt * 20.0))
	var jolt := ((_speed - before) / dt).limit_length(70.0)
	_left = minf(_left + dt, 0.05)
	var steps := int(_left / STEP)
	_left -= steps * STEP
	var wind := -_speed + Vector3(sin(_time * 0.7), 0.0, cos(_time * 0.53)) * (1.2 + 0.8 * sin(_time * 0.31))
	wind = wind.normalized() * minf(wind.length(), 24.0)
	var side := wind.cross(Vector3.UP).normalized() if absf(wind.normalized().y) < 0.95 else Vector3.RIGHT
	var lift := side.cross(wind).normalized()
	var skull := here + world.basis.orthonormalized() * Vector3.UP * 0.09
	var spine: Array[Vector3] = []
	for b: int in [_neck, _hips]: spine.append((world * skel.get_bone_global_pose(maxi(b, 0))).origin)
	# read everything first, write afterwards: every write makes the skeleton work out its pose again
	var parents: Array[Transform3D] = []
	for c in chains: parents.append(world * skel.get_bone_global_pose(skel.get_bone_parent(c.bones[0])))
	for n in chains.size():
		var c := chains[n]
		var base := parents[n]
		var bones: Array[int] = c.bones
		var count := bones.size()
		var shape: Array[Quaternion] = []; var local: Array[Vector3] = []
		for i in count:
			shape.append(skel.get_bone_pose_rotation(bones[i]))
			local.append(skel.get_bone_pose_position(bones[i + 1]) if i < count - 1 else c.tip)
		var root := base * skel.get_bone_pose_position(bones[0])
		var turn := base.basis.orthonormalized().get_rotation_quaternion()
		var size := world.basis.get_scale().y
		var p: Array = c.p; var o: Array = c.o
		if fresh or p.size() != count + 1:
			p.clear(); o.clear()
			var q := turn; var at := root
			p.append(at)
			for i in count: q = q * shape[i]; at += q * local[i] * size; p.append(at)
			o.assign(p)
		else:
			var shift: Vector3 = root - p[0]
			for i in p.size(): p[i] += shift; o[i] += shift # rides along; the lag comes back in as weight below
		var s: Dictionary = c.set
		var keep := exp(-STEP * float(s.slow))
		var push: Vector3 = Vector3.DOWN * float(s.fall) + wind * float(s.air) - jolt * float(s.lag)
		var reach := minf(0.105, root.distance_to(skull) * 0.94)
		for k in steps:
			_time += STEP / chains.size()
			var q := turn
			for i in count:
				var beat: float = _time * 1.0 * (15.0 + wind.length() * 0.9) - i * 1.5 + float(c.seed)
				var wave: Vector3 = (side * sin(beat) + lift * 0.7 * sin(beat * 0.73 + 1.3)) * wind.length() * float(s.flutter)
				var now: Vector3 = p[i + 1]
				var to: Vector3 = now + (now - o[i + 1]) * keep + (push + wave) * STEP * STEP
				o[i + 1] = now
				q = q * shape[i]
				var rest: Vector3 = q * local[i]
				var length := rest.length() * size
				rest = rest.normalized()
				to = to.lerp(p[i] + rest * length, float(s.pull))
				if c.tail: # not through the head or the back
					var out := to - skull
					if out.length() < reach: to = skull + out.normalized() * reach
					var line := spine[1] - spine[0]
					var foot: Vector3 = spine[0] + line * clampf((to - spine[0]).dot(line) / maxf(line.length_squared(), 0.0001), 0.0, 1.0)
					out = to - foot
					if out.length() < 0.135: to = foot + out.normalized() * 0.135
				var dir: Vector3 = (to - p[i]).normalized()
				var angle := rest.angle_to(dir)
				if angle > float(s.bend) and angle < 3.1: dir = rest.slerp(dir, float(s.bend) / angle).normalized()
				p[i + 1] = p[i] + dir * length
				if rest.dot(dir) > -0.999: q = Quaternion(rest, dir) * q
		# turn the bones so they follow the string
		var g := turn
		for i in count:
			var mine := g * shape[i]
			var rest := (mine * local[i]).normalized()
			var dir: Vector3 = (p[i + 1] - p[i]).normalized()
			var aimed := (Quaternion(rest, dir) * mine if rest.dot(dir) > -0.999 else mine).normalized()
			skel.set_bone_pose_rotation(bones[i], (g.inverse() * aimed).normalized())
			g = aimed
''')
ed('hero.gd',[
("var _model: Node3D\n",'var _model: Node3D\nconst Loose := preload("res://scripts/loose.gd")\nvar loose: Loose\n'),
("	extra = imported\n	_gear()\n","	extra = imported\n	_gear()\n	loose = Loose.new(skel, _bone(\"Head\"), _bone(\"neck\"), _bone(\"Hips\"))\n"),
("func animate(dt: float) -> void:\n	super(dt)\n","func animate(dt: float) -> void:\n	loose.begin()\n	_animate_body(dt)\n	loose.step(dt)\n\n\nfunc _animate_body(dt: float) -> void:\n	super.animate(dt)\n"),
])
open(R+'/loosetest.gd','w',newline='\n').write('''extends Node
const Loose := preload("res://scripts/loose.gd")
## Numbers for the loose hair and tails of whichever models are installed: do they hang, stream, swing and keep their length?
var main: Node3D


func _tails(l: Loose) -> Array:
	var out := []
	for c in l.chains: if c.tail: out.append((c.p[-1] - c.p[0]).normalized())
	return out


func _ready() -> void:
	var p: Player = main.player
	var fails := 0
	main.clock_speed = 0.0
	var codes := ["original", "2nrt"]
	for a in OS.get_cmdline_user_args(): if a.begins_with("--who="): codes = Array(a.substr(6).split(","))
	for code: String in codes:
		p.choose_character(code)
		var l: Loose = p.rig.loose
		var tails := l.chains.filter(func(c: Dictionary) -> bool: return c.tail).size()
		if l.chains.is_empty(): print("PASS  %s has nothing loose" % code); continue
		p.place(Vector3(14, 3.4, 84), 0.0); main.cam.yaw = 0.0; main.cam.snap()
		await get_tree().create_timer(2.0).timeout
		var hang := 0.0
		for d: Vector3 in _tails(l): hang += d.dot(Vector3.DOWN) / maxf(tails, 1)
		var swing := 0.0; var sway := 0.0; var bent := 0.0; var stream := 0.0; var seen := 0; var sound_ok := true; var stretch := 0.0; var was := []; var before := _dirs(l)
		var lens := _lens(l)
		Input.action_press("fwd"); Input.action_press("sprint")
		for i in 150:
			await get_tree().process_frame
			await get_tree().physics_frame
			var t := _tails(l)
			if i > 90:
				for d: Vector3 in t: stream += d.dot(-p.h.normalized()); seen += 1
				for k in was.size(): sway = maxf(sway, rad_to_deg((was[k] as Vector3).angle_to(t[k])))
			if i % 6 == 0: was = t
			var now := _dirs(l)
			for k in now.size(): if not l.chains[k].tail: bent = maxf(bent, rad_to_deg((p.rig.global_basis.inverse() * now[k]).angle_to(before[k])))
			var ln := _lens(l)
			for k in ln.size(): stretch = maxf(stretch, absf(ln[k] / lens[k] - 1.0)); sound_ok = sound_ok and is_finite(ln[k])
		Input.action_release("fwd"); Input.action_release("sprint")
		var a0 := _tails(l)
		for i in 40:
			await get_tree().process_frame
			var t := _tails(l)
			for k in t.size(): swing = maxf(swing, rad_to_deg((a0[k] as Vector3).angle_to(t[k])))
		var t0 := Time.get_ticks_usec()
		for i in 60: l.begin(); l.step(1.0 / 60.0)
		var ms := (Time.get_ticks_usec() - t0) / 60000.0
		stream /= maxf(seen, 1)
		var ok := sound_ok and stretch < 0.01 and ms < 1.5 and (tails == 0 or (hang > 0.75 and stream > 0.5 and sway > 3.0 and swing > 20.0))
		fails += int(not ok)
		print("%s  %s  %d hair, %d tails | standing: hangs down %.2f | sprinting: streams back %.2f, ripples %.0f deg, hair moves %.0f deg | stopping: swings %.0f deg | stretch %.4f, %.2f ms a frame" % ["PASS" if ok else "FAIL", code, l.chains.size() - tails, tails, hang, stream, sway, bent, swing, stretch, ms])
	print("RESULT  %d failed" % fails)
	get_tree().quit()


func _dirs(l: Loose) -> Array:
	var out := []
	for c in l.chains: out.append(main.player.rig.global_basis.inverse() * (c.p[-1] - c.p[0]).normalized())
	return out


func _lens(l: Loose) -> Array:
	var out := []
	for c in l.chains:
		for i in c.p.size() - 1: out.append(c.p[i].distance_to(c.p[i + 1]))
	return out
''')
f=R+'/loosetest.gd'; s=open(f).read()
s=s.replace("(p.rig.global_basis.inverse() * now[k]).angle_to(before[k])","(now[k] as Vector3).angle_to(before[k])"); open(f,'w',newline='\n').write(s)
ed('main.gd',[('	elif args.has("--look"):\n','	elif args.has("--loose"):\n		var t: Node = load("res://scripts/loosetest.gd").new()\n		t.main = self\n		add_child(t)\n	elif args.has("--look"):\n')])
