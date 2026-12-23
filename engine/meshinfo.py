import json,struct,sys
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n])
acc=g['accessors']; nodes=g['nodes']
for m in g['meshes']:
    for p in m['primitives']:
        a=p['attributes']; mat=g['materials'][p['material']] if 'material' in p else {}
        print(m['name'],'verts',acc[a['POSITION']]['count'],'min',[round(x,2) for x in acc[a['POSITION']]['min']],'max',[round(x,2) for x in acc[a['POSITION']]['max']],sorted(a),mat.get('name'),list(mat.get('pbrMetallicRoughness',{}).keys()),list(mat.get('extensions',{}).keys()))
print([x.get('name') for x in g.get('images',[])], len(g['skins'][0]['joints']))
print([nodes[j]['name'] for j in g['skins'][0]['joints']])
