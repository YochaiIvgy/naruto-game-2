import sys
R=sys.argv[1]
p=R+'/vary.gd'; s=open(p,encoding='utf8',newline='').read()
o='		above[k] = skel.get_bone_global_pose(skel.get_bone_parent(_id[k])).basis\n'
assert s.count(o)==1
s=s.replace(o,'		var parent := skel.get_bone_parent(_id[k])\n		above[k] = skel.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY\n')
open(p,'w',encoding='utf8',newline='').write(s)
