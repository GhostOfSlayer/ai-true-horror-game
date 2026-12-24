# ξαναγράφει το APK: όσα ήταν συμπιεσμένα παίρνουν τα bytes του 7z, τα υπόλοιπα μένουν όπως είναι
import sys,zipfile,subprocess,os,shutil
src,dst,tmp=sys.argv[1:4]; shutil.rmtree(tmp,ignore_errors=True); os.makedirs(tmp)
z=zipfile.ZipFile(src); comp=[i.filename for i in z.infolist() if i.compress_type and i.file_size>0]
sto=[i for i in z.infolist() if not i.compress_type and not i.filename.startswith('META-INF/') or i.file_size==0]
lib=[n for n in comp if n.startswith('lib/')]; rest=[n for n in comp if not n.startswith('lib/') and not n.startswith('META-INF/')]
shutil.copy('/tmp/w/lib/t7.zip',dst)
for n in lib:
    assert zipfile.ZipFile('/tmp/w/lib/t7.zip').read(n)==z.read(n),n
for n in rest: z.extract(n,tmp)
if rest: subprocess.run(['7z','a','-tzip','-mx=9','-mfb=258','-mpass=15',os.path.abspath(dst)]+rest,cwd=tmp,check=True,stdout=subprocess.DEVNULL)
have=set(zipfile.ZipFile(dst).namelist()); print('φάκελοι',[n for n in have if n.endswith('/')])
with zipfile.ZipFile(dst,'a') as o:
    for n in [n for n in o.NameToInfo if n.endswith('/')]: o.filelist.remove(o.NameToInfo.pop(n))
    for i in sto:
        if i.filename in have or i.filename.endswith('/') : continue
        o.writestr(zipfile.ZipInfo(i.filename,(2026,1,1,0,0,0)),z.read(i),zipfile.ZIP_STORED)
a={n:z.read(n) for n in z.namelist() if not n.startswith('META-INF/')}; b=zipfile.ZipFile(dst); assert all(b.read(n)==v for n,v in a.items()); print('ίδια περιεχόμενα',len(a),len(b.namelist()))
