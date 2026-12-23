import sys, json, struct
for p in sys.argv[1:]:
    try:
        with open(p,'rb') as f:
            f.read(12); n,_=struct.unpack('<II',f.read(8)); j=json.loads(f.read(n))
        a=j.get('asset',{})
        print('##',p); print('  asset:',{k:v for k,v in a.items() if k!='extras'}, a.get('extras',''))
        print('  meshes:',[m.get('name') for m in j.get('meshes',[])][:8],' materials:',[m.get('name') for m in j.get('materials',[])][:8])
        print('  images:',[i.get('name') for i in j.get('images',[])][:6],' joints:',[len(s['joints']) for s in j.get('skins',[])][:3])
        print('  joint names:',[j['nodes'][x].get('name') for s in j.get('skins',[])[:1] for x in s['joints'][:10]])
        an=[x.get('name') for x in j.get('animations',[])]; print('  anims',len(an),an[:45])
    except Exception as e: print(p,'ERR',e)
