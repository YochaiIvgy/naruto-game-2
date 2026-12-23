import json,os,sys,hashlib,subprocess,concurrent.futures as cf
A='../lanternfall/assets'
TEX={'leafy_grass':'grass','forrest_ground_01':'forest','rock_face_03':'cliff','monastery_stone_floor':'paving','clay_roof_tiles_02':'roof','grey_plaster':'plaster','weathered_brown_planks':'wood','bark_brown_02':'bark','rough_block_wall':'blocks','rocky_trail':'path','coast_sand_rocks_02':'shore'}
MOD='wine_barrel_01 fern_02 shrub_sorrel_01 rock_moss_set_01 rock_moss_set_02 wooden_crate_01 wooden_crate_02 potted_plant_04 wooden_bucket_02 wicker_basket_01 antique_ceramic_vase_01 food_apple_01'.split()
def api(k):
    p=f'download/ph_files/{k}.json'
    if not os.path.exists(p):
        open(p,'wb').write(subprocess.run(['curl','-s','-A','asset-fetch/1.0','https://api.polyhaven.com/files/'+k],capture_output=True).stdout)
    return json.load(open(p,encoding='utf8'))
jobs=[]
for k,n in TEX.items():
    f=api(k)
    for kind,s in (('Diffuse','c'),('nor_gl','n'),('Rough','r')):
        if kind in f: d=f[kind]['2k' if kind!='Rough' else '1k']['jpg']; jobs.append((d['url'],d['md5'],f'{A}/tex/{n}_{s}.jpg'))
        else: print('missing',k,kind,[x for x in f][:9])
for k in MOD:
    g=api(k)['gltf']['1k']['gltf']; jobs.append((g['url'],g['md5'],f'{A}/props/{k}/{k}.gltf'))
    for p,d in g['include'].items():
        assert '..' not in p; jobs.append((d['url'],d['md5'],f'{A}/props/{k}/{p}'))
def get(j):
    u,m,o=j; assert u.startswith('https://dl.polyhaven.org/'),u
    os.makedirs(os.path.dirname(o),exist_ok=True)
    if not (os.path.exists(o) and hashlib.md5(open(o,'rb').read()).hexdigest()==m):
        subprocess.run(['curl','-s','-f','--retry','2','-A','asset-fetch/1.0','-o',o,u])
    return os.path.exists(o) and hashlib.md5(open(o,'rb').read()).hexdigest()==m,o,os.path.getsize(o) if os.path.exists(o) else 0
with cf.ThreadPoolExecutor(6) as ex: r=list(ex.map(get,jobs))
print(sum(x[0] for x in r),'of',len(r),'verified,',round(sum(x[2] for x in r)/1e6),'MB'); [print('BAD',x[1]) for x in r if not x[0]]
