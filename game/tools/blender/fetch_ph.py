"""Κατεβάζει CC0 υλικά από το Poly Haven: ph.py tex|model φάκελος ανάλυση όνομα..."""
import sys,json,os,urllib.request,concurrent.futures as F
kind,out,res=sys.argv[1:4]; UA={'User-Agent':'asset-fetch/1.0'}
def get(u,p=None):
    d=urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=90).read()
    if p: os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(d)
    return d
def one(n):
    try:
        f=json.loads(get('https://api.polyhaven.com/files/'+n)); L=[]
        if kind=='model':
            g=f['gltf'][res]['gltf']; L=[(g['url'],n+'.gltf')]+[(v['url'],k) for k,v in g['include'].items()]
        elif kind=='diff': L=[(f['Diffuse'][res]['jpg']['url'],n+'.jpg')]
        else:
            for k,s in(('Diffuse','d'),('nor_gl','n'),('Rough','r'),('Displacement','h'),('AO','ao')):
                if k in f and res in f[k]: L.append((f[k][res]['jpg']['url'],s+'.jpg'))
        for u,p in L:
            q=os.path.join(out,n,p) if kind!='diff' else os.path.join(out,p)
            if '..' in p: continue
            if not os.path.exists(q): get(u,q)
        return n,len(L)
    except Exception as e: return n,repr(e)
with F.ThreadPoolExecutor(8) as ex:
    for r in ex.map(one,sys.argv[4:]): print(*r)
