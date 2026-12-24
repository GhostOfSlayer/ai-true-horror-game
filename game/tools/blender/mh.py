"""Ανθρώπινο σώμα, ρούχα και μαλλιά από τα βασικά στοιχεία του MakeHuman (CC0). Το κατεβάζει το fetch.sh στον φάκελο MH."""
import json,glob,os
import numpy as np
ROOT=os.environ.get('MH','/tmp/mh'); D=ROOT+'/n_makehuman-data-0.0.2/package/public/data/'; A=np.array
_T=None
def targets():
    global _T
    if _T is None: _T=np.load(ROOT+'/x/makehuman/data/targets.npz')
    return _T
def polys(j):
    f=j['faces']; i=0; F=[]; U=[]; M=[]; uv=A(j['uvs'][0],float).reshape(-1,2)
    while i<len(f):
        t=f[i]; n=4 if t&1 else 3; i+=1; F.append(f[i:i+n]); i+=n
        if t&2: M.append(f[i]); i+=1
        else: M.append(0)
        if t&4: i+=1
        if t&8: U.append(f[i:i+n]); i+=n
        if t&16: i+=1
        if t&32: i+=n
        if t&64: i+=1
        if t&128: i+=n
    return F,U,A(M),uv
_B=None
def base():
    global _B
    if _B is None:
        j=json.load(open(D+'models/human_full_size.json')); F,U,M,uv=polys(j); v=A(j['vertices'],float).reshape(-1,3)
        n=len(v); si=A(j['skinIndices']).reshape(-1,4); sw=A(j['skinWeights'],float).reshape(-1,4)
        _B=dict(v=v,F=F,U=U,M=M,uv=uv,si=si,sw=sw,bones=[b['name'] for b in j['bones']],names=[m['DbgName'] for m in j['materials']],joints=j['metadata']['joint_pos_idxs'])
    return _B
def morph(v,name,k):
    T=targets(); p='targets/'+name
    if k: v[T[p+'.index']]+=T[p+'.vector']*(k*1e-3)
def body(S):
    """S: g φύλο, ages {young:.., old:..}, mu/we μείγμα μυών και βάρους, extra [(στόχος, ποσό)]"""
    v=base()['v'].copy()
    for a,ka in S['ages'].items():
        morph(v,f"macrodetails/caucasian-{S['g']}-{a}",ka)
        for m,km in S['mu'].items():
            for w,kw in S['we'].items(): morph(v,f"macrodetails/universal-{S['g']}-{a}-{m}muscle-{w}weight",ka*km*kw)
    for n,k in S.get('extra',[]): morph(v,n,k)
    return v
def joint(v,n): return v[base()['joints'][n]].mean(0)
def proxy(path,v):
    """Ρούχο ή μαλλιά εφαρμοσμένα στο σώμα v. Δίνει κορυφές, έδρες, uv και βάρη οστών."""
    n=os.path.basename(path); j=json.load(open(D+f'proxies/{path}/{n}.json')); m=j['metadata']; r=A(j.get('ref_vIdxs') or m['ref_vIdxs']); w=A(m['weights'],float); o=A(j.get('offsets') or m['offsets'],float)
    p=(v[r]*w[...,None]).sum(1)+o; F,U,_,uv=polys(j); return p,F,U,uv,r,np.clip(w,0,None),[i for i,x in enumerate(m['deleteVerts']) if x]
