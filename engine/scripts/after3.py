import sys
p=sys.argv[1]+'/afterstand.gd'; s=open(p,encoding='utf8').read()
i=s.index('				var near: Array = seen[0][k][7][0]'); j=s.index('				sum += worst\n',i)
s=s[:i]+'''				var near: Array = []; var next: Array = [] # the pictures just before and just after that moment, the swing in between worked out
				for b: Array in seen[0][k][7]:
					if b[0] <= a[0] and (near.is_empty() or b[0] > near[0]): near = b
					if b[0] >= a[0] and (next.is_empty() or b[0] < next[0]): next = b
				if near.is_empty() or next.is_empty() or next[0] - near[0] > 0.03: continue
				off[1] += 1; var worst := 0.0; var u: float = clampf((a[0] - near[0]) / maxf(next[0] - near[0], 0.0001), 0.0, 1.0)
				for i in a[1].size(): worst = maxf(worst, rad_to_deg((a[1][i] as Quaternion).angle_to((near[1][i] as Quaternion).slerp(next[1][i], u))))
'''+s[j:]
open(p,'w',encoding='utf8',newline='\n').write(s)
