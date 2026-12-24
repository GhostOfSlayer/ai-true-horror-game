"""Η μάσκα αερίου: λεπτομερής και ελαφριά εκδοχή. Κοινή για όλους."""
from gear import *
def build():
    import pickle; q=f'{TMP}/mask.pkl'
    if os.path.exists(q): return pickle.load(open(q,'rb'))
    v,t=grid(mask,*MB,.00115); c,u=grid(can,*CB,.0009); t=orient(v,t); u=orient(c,u); r=dict(hi=(v,t),hc=(c,u),lo=simp(v,t,3400),lc=simp(c,u,560)); r['hi']=simp(v,t,420000); r['hc']=simp(c,u,120000); pickle.dump(r,open(q,'wb')); return r
