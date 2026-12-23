import json,sys
g=json.load(open(sys.argv[1])); acc=g['accessors']
print([(a['name'],round(max(acc[s['input']]['max'][0] for s in a['samplers']),2)) for a in g['animations']]); print([n['name'] for n in g['nodes']][:80])
