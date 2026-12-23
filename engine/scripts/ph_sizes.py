import json,sys,concurrent.futures as cf,subprocess
def files(k):
    r=subprocess.run(['curl','-s','-A','asset-fetch/1.0','https://api.polyhaven.com/files/'+k],capture_output=True)
    open(f'download/ph_files/{k}.json','wb').write(r.stdout); return k,json.loads(r.stdout)
m=json.load(open('download/ph_models.json',encoding='utf8'))
want=sys.argv[1:]
with cf.ThreadPoolExecutor(4) as ex:
    for k,f in ex.map(files,want):
        g=f.get('gltf',{}).get('1k',{}).get('gltf',{})
        mb=(g.get('size',0)+sum(i['size'] for i in g.get('include',{}).values()))/1e6
        print(f"{k:28s} {mb:6.1f} MB  polys {m.get(k,{}).get('polycount','?')}  {m.get(k,{}).get('dimensions','')}")
