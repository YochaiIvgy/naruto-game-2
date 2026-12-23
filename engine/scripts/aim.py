import sys
f=sys.argv[1]+'/hud.gd'; b=open(f,'rb').read(); cr=b'\r\n' in b; s=b.decode('utf8').replace('\r\n','\n')
def sub(o,n):
    global s
    assert s.count(o)==1,(s.count(o),o[:80]); s=s.replace(o,n)
sub('	var col := Color("ffc25a")\n','	var col := Color("ffffff")\n')
sub('		col = Color("8fe39a")\n','		col = Color("7dff9a")\n')
i=s.index("		# four corner ticks around a dot"); j=s.index("	if player.chain > 1:",i)
s=s[:i]+'''		# white with a thick dark edge: nothing in the world is both, so it reads on leaves, roofs and sky
		var k := maxf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6)
		for pass_i in 2:
			var ink := Color(0.04, 0.02, 0.07, 0.92) if pass_i == 0 else col
			var fat := 5.0 * k if pass_i == 0 else 0.0
			c.draw_circle(s, 4.5 * k + fat * 0.5, ink)
			for q in 4:
				var d := Vector2.from_angle(PI * 0.5 * q)
				var side := d.orthogonal()
				var tip := s + d * 25.0 * k
				var ext := 1.8 * k if pass_i == 0 else 0.0
				c.draw_polyline(PackedVector2Array([tip - d * (10.0 * k + ext) + side * (10.0 * k + ext), tip, tip - d * (10.0 * k + ext) - side * (10.0 * k + ext)]), ink, 4.0 * k + fat, true)
'''+s[j:]
open(f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
