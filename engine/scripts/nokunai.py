import sys,re,os
R=sys.argv[1]
def rd(f):
    b=open(R+'/'+f,'rb').read(); return b.decode('utf8').replace('\r\n','\n'), b'\r\n' in b
def wr(f,s,cr): open(R+'/'+f,'wb').write((s.replace('\n','\r\n') if cr else s).encode('utf8'))
def cut(s,a,b,new=''):
    assert s.count(a)==1,(s.count(a),a); i=s.index(a); j=s.index(b,i); return s[:i]+new+s[j:]
def sub(s,o,n):
    assert s.count(o)==1,(s.count(o),o[:80]); return s.replace(o,n)
s,cr=rd('player.gd')
s=sub(s,'var wire: Wire                 # the kunai he throws when nothing else could take him down that fast\n','')
s=sub(s,'	wire = Wire.new(); add_child(wire)\n','')
s=cut(s,'## Up in the air there is nothing to push off. Falling is fine','## An edge can be taken from its side as well')
s=sub(s,'var _air_h := Vector3.ZERO     # how he was flying when he pressed\n\n','')
s=sub(s,'	_air_h = h\n','')
s=sub(s,'	var first := _via.duplicate()\n','')
s=cut(s,'	var hauled := air and _needs_wire','	if not through and not hauled:')
s=sub(s,'	if not through and not hauled:','	if not through:')
s=cut(s,'	var on_it: bool = wire.state in','	rig.over_edge') if 'rig.over_edge' in s else cut(s,'	var on_it: bool = wire.state in','	rig.animate(dt)\n')
s=sub(s,'	wire.step(dt, rig.socket("handR"), velocity)\n','')
s=sub(s,'fast * (1.0 - rig.wire), fast','fast, fast')
s=sub(s,'	rig.animate(dt)\n	var fast','	rig.over_edge = state == S.VAULT\n	rig.animate(dt)\n	var fast')
assert 'wire' not in s.lower(), [l for l in s.split('\n') if 'wire' in l.lower()]
wr('player.gd',s,cr)
s,cr=rd('rig.gd')
s=cut(s,'var wire_at := Vector3.ZERO','\nfunc animate' if '\nfunc animate' in s[s.index('var wire_at'):] else 'func ') if False else s
s=re.sub(r'var wire_at := .*\nvar wire := .*\nvar wire_u := .*\n','var over_edge := false          # up a wall and over the roof edge: the tucked flip, or the vault on a plain ledge\n',s)
assert 'wire' not in s; wr('rig.gd',s,cr)
s,cr=rd('vary.gd'); s=cut(s,'	if hero.wire > 0.01','	if _touch > 0.01 or hand > 0.01:'); assert 'wire' not in s; wr('vary.gd',s,cr)
s,cr=rd('hero.gd'); s=sub(s,'func _motion() -> String:\n','func _motion() -> String:\n	if over_edge and state in ["flip", "vault"]: return "" # the coded move, with its full turn\n'); wr('hero.gd',s,cr)
s,cr=rd('main.gd'); s=s.replace('--wirecheck','--edgecheck').replace('wirecheck.gd','edgecheck.gd'); wr('main.gd',s,cr)
# the check keeps only the parts about edges
src=open(os.path.dirname(os.path.abspath(__file__))+'/flip1.py',encoding='utf8').read()
eaves=src[src.index("## Running straight up houses"):src.index("'''.replace('\\n',nl)")]
s,cr=rd('wirecheck.gd'); sides=s[s.index('## E landing on walls below an edge'):].replace('bits.size() == 4: Input','bits.size() == 6: Input').replace('to - go * 4.0 + nn * 2.6 + Vector3.UP * 0.8','to - go * 2.6 + nn * 3.6 + Vector3.UP * 0.9')
head='''extends "res://scripts/chaintest.gd"
## Roof edges: the flip over them when he runs up a wall, and E landing on the wall below them.
var rig: Hero
var c: Camera3D


func _ready() -> void:
	p = main.player; main.clock_speed = 0.0; await ticks(20); rig = p.rig
	var filming := DisplayServer.get_name() != "headless"
	if OS.get_cmdline_user_args().has("--sides"): await _sides(); print("sides film done"); get_tree().quit()
	else: await _eaves(filming)


'''
wr('edgecheck.gd',head+eaves.rstrip('\n')+'\n\n\n'+sides,cr)
for f in ['wirecheck.gd','wire.gd']: os.remove(R+'/'+f)
