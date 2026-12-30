"""Κινήσεις στο Blender: σκελετός με αντίστροφη κινηματική, πατούσες που δεν γλιστρούν, ψημένες σε στροφές ανά οστό.
Κάθε οστό έχει ουδέτερη στάση χωρίς στροφή, άρα η έξοδος είναι στροφή στον χώρο του γονιού. python3 anim.py <φάκελος people>"""
import sys,os,json,struct,zlib,math; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,bpy,bl
from mathutils import Vector,Matrix,Quaternion,Euler
A=np.array; TAU=2*math.pi
def zu(v): return Vector((v[0],-v[2],v[1]))
class Rig:
    """Οστά από την αρχή ως το τέλος τους, στόχοι για χέρια και πόδια."""
    def __init__(s,names,up,rest,tip,chains):
        s.names=names; s.up=up; d=bpy.data.armatures.new('a'); s.o=bpy.data.objects.new('rig',d); bpy.context.scene.collection.objects.link(s.o); bpy.context.view_layer.objects.active=s.o; bpy.ops.object.mode_set(mode='EDIT')
        for n,h,t in zip(names,rest,tip): b=d.edit_bones.new(n); b.head=zu(h); b.tail=zu(t); b.roll=0
        for i,n in enumerate(names):
            if up[i]>=0: d.edit_bones[n].parent=d.edit_bones[names[up[i]]]
        bpy.ops.object.mode_set(mode='POSE'); s.T={}
        for end,(pole,ang) in chains.items():
            e=bpy.data.objects.new('t_'+end,None); q=bpy.data.objects.new('p_'+end,None); [bpy.context.scene.collection.objects.link(x) for x in(e,q)]; c=s.o.pose.bones[end].constraints.new('IK'); c.target=e; c.pole_target=q; c.pole_angle=ang; c.chain_count=2; s.T[end]=(e,q,c)
        s.rest={n:d.bones[n].matrix_local.copy() for n in names}; s.free={}
        for i,n in enumerate(names):
            if up[i]>=0 and (names[up[i]] in chains or s.free.get(names[up[i]])): s.free[n]=True      # παιδιά πατούσας και χεριού
        s.calibrate()
    def calibrate(s):
        """Βρίσκει τη γωνία πόλου που στέλνει γόνατα και αγκώνες προς τον πόλο."""
        for n,(e,q,c) in s.T.items():
            b=s.o.pose.bones[n]; h=s.rest[s.names[s.up[s.names.index(n)]]].translation; tl=s.o.data.bones[n].tail_local; best=(9,0); d=tl-h; side=d.cross(Vector((1,0,0))) if abs(d.normalized().x)<.6 else d.cross(Vector((0,1,0))); e.location=h+d*.82; q.location=h+d*.5+side.normalized()*2; c.influence=1
            for k in range(72):
                c.pole_angle=math.radians(k*5-180); bpy.context.view_layer.update(); m=s.o.evaluated_get(bpy.context.evaluated_depsgraph_get()).pose.bones[n].head; x=(m-(h+d*.41)).angle(side) 
                if x<best[0]: best=(x,c.pole_angle)
            c.pole_angle=best[1]; c.influence=0
    def pose(s,R,T,root=(0,0,0),G={}):
        """R: {οστό: στροφή Euler στους άξονες του παιχνιδιού}, T: {οστό: (στόχος, πόλος)}"""
        s.loc={}
        for n in s.names:
            b=s.o.pose.bones[n]; b.rotation_mode='QUATERNION'; e=R.get(n,(0,0,0)); q=Euler((e[0],e[1],e[2]),'YXZ').to_quaternion() if not isinstance(e,Quaternion) else e; q=Quaternion((q.w,q.x,-q.z,q.y)); s.loc[n]=q; m=s.rest[n].to_quaternion(); b.rotation_quaternion=m.inverted()@q@m; b.location=(0,0,0)
        h=s.o.pose.bones[s.names[0]]; h.location=s.rest[s.names[0]].to_3x3().inverted()@zu(root)
        for n,(e,q,c) in s.T.items():
            if n in T: e.location=zu(T[n][0]); q.location=zu(T[n][1]); c.influence=T[n][2] if len(T[n])>2 else 1
            else: c.influence=0
        bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); o=s.o.evaluated_get(dg); W={}; out=[]
        for i,n in enumerate(s.names):
            w=(lambda g:Quaternion((g.w,g.x,-g.z,g.y)))(G[n]) if n in G else o.pose.bones[n].matrix.to_quaternion()@s.rest[n].to_quaternion().inverted(); w=w if n in G or not s.free.get(n) else W[s.names[s.up[i]]]@s.loc[n]; W[n]=w; l=W[s.names[s.up[i]]].inverted()@w if s.up[i]>=0 else w; out.append((l.x,l.z,-l.y,l.w))
        p=o.pose.bones[s.names[0]].head-s.rest[s.names[0]].translation; return A(out),A((p.x,p.z,-p.y))
def pack(clips):
    """clips: {όνομα: (διάρκεια σε μέτρα ή δευτερόλεπτα, [(στροφές, θέση)...])}"""
    raw=b''; L=[]
    for n,(d,fr) in clips.items():
        Q=A([f[0] for f in fr])
        for i in range(1,len(Q)): s=(Q[i]*Q[i-1]).sum(-1)<0; Q[i][s]*=-1
        P=A([f[1] for f in fr]); L.append([n,d,len(fr)]); raw+=np.round(Q*16384).astype('<f4').__truediv__(16384).astype('<f4').tobytes()+np.round(P,4).astype('<f4').tobytes()
    return L,raw

def arc(a,b): return Vector(a).normalized().rotation_difference(Vector(b).normalized())
def ease(t): return t*t*(3-2*t)
def ex(x=0,y=0,z=0): return Euler((x,y,z),'YXZ').to_quaternion()
def people(path):
    d=open(path,'rb').read(); raw=zlib.decompress(d[4:]) if d[4]==0x78 else __import__('brotli').decompress(d[4:]); n=struct.unpack('<I',raw[:4])[0]; H=json.loads(raw[4:4+n]); body=raw[4+n:]
    if 'clips' in H: body=body[:H['anim_at']]
    N=H['bones']; J={b:A(p) for b,p in zip(N,H['rest'])}; TP={b:A(p) for b,p in zip(N,H['tip'])}; bl.clear(); k=os.path.basename(path)[:-4]
    # το οστό του κορμού δείχνει στο παιδί του, ώστε η αλυσίδα του ποδιού να είναι σωστή
    rig=Rig(N,H['up'],H['rest'],H['tip'],{'shinL':(0,0),'shinR':(0,0)}); leg=np.linalg.norm(J['shinL']-J['legL'])+np.linalg.norm(J['footL']-J['shinL']); sc=leg/.80; wide={'vergou':.10,'manos':.05,'sarri':.05,'maria':.04}[k]
    def foot(s,z,lift,pitch,x):      # αστράγαλος και στροφή πατούσας: γυρίζει γύρω από τη φτέρνα ή τα δάχτυλα
        b='foot'+s; a=J[b]; ball=A((0,.0,(J['toe'+s]-a)[2]*.92)); heel=A((0,0,-.045)); p=ball if pitch>0 else heel; r=ex(pitch); o=A(r@Vector(A((0,a[1],0))-p))+p; return A((x,o[1]+lift,z+o[2])),ex(pitch,(.10 if s=='L' else -.10)-math.atan2((J['toe'+s]-a)[0],(J['toe'+s]-a)[2])*1.0,0),max(0,pitch)
    dirs=lambda b:TP[b]-J[b]
    def arms(R,s,u,f,curl=.5,wr=0):
        q=arc(dirs('arm'+s),u); R['arm'+s]=q; R['fore'+s]=q.inverted()@arc(dirs('fore'+s),f); sg=1 if s=='L' else -1; ax=Vector(dirs('hand'+s)).normalized().cross(Vector((sg*-.35,-1,.2))).normalized(); R['hand'+s]=ex(0,0,0)@Quaternion(ax,wr); R['fing'+s]=Quaternion(ax,curl); R['fing2'+s]=Quaternion(ax,curl*1.3); R['thumb'+s]=Quaternion(ax,curl*.45)
    def frame(ph,D,st,lean,bob,arm,elbow,lift,width,strike,push,flight=0):
        R={};T={};G={}; c=math.cos(TAU*ph); si=math.sin(TAU*ph)
        for s,o in(('L',0.),('R',.5)):
            q=(ph+o)%1; sg=1 if s=='L' else -1; h=D*st/2; x=sg*width
            if q<st:
                u=q/st; z=h-2*h*u; pit=-strike*max(0,1-u/.18) if u<.18 else push*ease(max(0,(u-.55)/.45)); a,g,b=foot(s,z,0,pit,x)
            else:
                u=(q-st)/(1-st); z=-h+2*h*ease(u)*1.0; pit=push*(1-ease(min(1,u*1.5)))-strike*ease(max(0,(u-.45)/.55)); a,g,b=foot(s,z,lift*math.sin(math.pi*u)**1.2,pit,x)
            T['shin'+s]=(a,A((x+sg*.12,.5,6)),1); G['foot'+s]=g; R['toe'+s]=ex(-b*.75)
        # αριστερό πόδι μπροστά στο ph=0
        yaw_=-.10*c*(1+lean); rl=.045*math.sin(TAU*(ph-.06)); R['hips']=ex(lean*.35,yaw_,rl); R['spine']=ex(lean*.35,-yaw_*.6,-rl*.7); R['chest']=ex(lean*.45,-yaw_*1.5,-rl*.6); R['neck']=ex(.10-lean*.45,yaw_*.5,rl*.15); R['head']=ex(-.04-lean*.35,yaw_*.6,rl*.15)
        for s in 'LR':
            sg=1 if s=='L' else -1; sw=-sg*math.cos(TAU*(ph-.03)); a=sw*arm+.02; e=elbow[0]+elbow[1]*max(0,sw+.35); u=Vector((sg*(.13+wide),-math.cos(a),math.sin(a))); f=Vector((-sg*(.02+.12*e),-math.cos(a+e),math.sin(a+e))); arms(R,s,u,f,.42 if arm<.5 else .75,.12); R['clav'+s]=ex(0,-sg*sw*.07,-sg*.05)
        root=(.020*math.sin(TAU*(ph-.06))*sc,(-bob[0]+bob[1]*-math.cos(2*TAU*(ph-(.04 if not flight else -.02))))*sc,lean*.05); return rig.pose(R,T,root,G)
    C={}; w=.078*sc*(1.12 if k=='manos' else 1); n=24
    D=1.32*sc; C['walk']=(D,[frame(i/n,D,.62,.075,(.030,.017),.36,(.20,.30),.075,w,.34,.62) for i in range(n+1)])
    D=2.15*sc; C['run']=(D,[frame(i/n,D,.40,.26,(.065,.030),.72,(1.15,.35),.19,w*.75,.22,.95,1) for i in range(n+1)])
    def stand(t,br,sway,look):
        R={};T={};G={}; wt=sway*math.sin(TAU*t); R['hips']=ex(.02,.02,-.030*wt); R['spine']=ex(.045+.010*br,0,.030*wt); R['chest']=ex(.05-.016*br,.03*look,.018*wt); R['neck']=ex(.10,.05*look,0); R['head']=ex(-.07+.03*look*look,.16*look,.03*look)
        for s in 'LR':
            sg=1 if s=='L' else -1; a,g,b=foot(s,.045 if s=='L' else -.035,0,0,sg*w*1.35); T['shin'+s]=(a,A((sg*(w*1.35+.55),.5,6)),1); G['foot'+s]=ex(0,sg*.18)@g; arms(R,s,Vector((sg*(.15+wide+.012*br),-.98,-.03)),Vector((-sg*.05,-.96,.26 if s=='L' else .20)),.40+.03*br,.10); R['clav'+s]=ex(0,0,sg*(-.05+.030*br))
        return rig.pose(R,T,(.024*wt*sc,-.018*sc,0),G)
    n=40; C['idle']=(6.8,[stand(i/n,math.sin(TAU*2*i/n),1,math.sin(TAU*i/n+1)*max(0,math.sin(TAU*i/n))**2*1.6) for i in range(n+1)]); C['still']=(1,[stand(0,0,0,0)])
    def shield():
        R={}; R['hips']=ex(0,.05,0); R['spine']=ex(-.05,.06,0); R['chest']=ex(-.02,.10,0); R['neck']=ex(.18,-.10,0); R['head']=ex(.20,-.28,.06); arms(R,'R',Vector((-.42,.05,.90)),Vector((.86,.46,-.12)),.10,-.15); R['clavR']=ex(0,.12,-.22); arms(R,'L',Vector((.24,-.95,.10)),Vector((-.10,-.80,.55)),.30,-.05); R['clavL']=ex(0,-.05,.05); return rig.pose(R,{},(0,0,0))
    C['shield']=(1,[shield()])
    def talk(t,kind):
        """Κουβέντα με μεγάλες χειρονομίες: φαίνονται και από την άλλη άκρη του διαδρόμου. t από 0 ως 1, κλείνει κύκλο."""
        R={}; a=math.sin(TAU*t); b=math.sin(TAU*2*t+.6); c=math.sin(TAU*3*t+1.9); up=.5-.5*math.cos(TAU*t)
        R['hips']=ex(0,.07*a,0); R['spine']=ex(.08+.05*b,.10*a,.04*b); R['chest']=ex(.08+.06*b,.14*a,.05*a); R['neck']=ex(.08+.08*b,.08*a,0); R['head']=ex(-.08+.14*b+.05*c,.14*a,.12*c)
        if kind==0:       # το δεξί δείχνει μπροστά και πέρα, το αριστερό πάει στο στήθος
            e=ease(min(1,up*1.5))
            arms(R,'R',Vector((-.30-.25*e,-.90+.62*e,.18+.62*e)),Vector((.05-.45*e,-.20+.45*e+.22*b,.90)),.30-.22*e,-.10+.35*b)
            arms(R,'L',Vector((.20+wide,-.92,.16+.14*up)),Vector((-.62*up-.10,-.55+1.05*up,.55)),.45,.08); R['clavR']=ex(0,.10*e,-.10-.16*e); R['clavL']=ex(0,0,.04+.08*up)
        else:             # ανοίγει και τα δύο χέρια, σηκώνει τους ώμους
            for s in 'LR':
                sg=1 if s=='L' else -1; o=ease(up); k=b if s=='L' else -a
                arms(R,s,Vector((sg*(.20+.42*o+.06*k),-.90+.20*o,.22+.18*o)),Vector((sg*(-.40+1.05*o),.05+.30*o+.22*k,.88-.25*o)),.55-.45*o,-.45*o); R['clav'+s]=ex(0,0,sg*(-.06-.24*o))
        return rig.pose(R,{},(0,0,0))
    n=30; C['talk']=(4.2,[talk(i/n,0) for i in range(n+1)]); C['talk2']=(3.6,[talk(i/n,1) for i in range(n+1)])
    def fear():           # μαζεμένος, οι ώμοι ψηλά, το ένα χέρι κρατά το φίλτρο της μάσκας
        R={}; R['hips']=ex(.04,0,0); R['spine']=ex(.16,-.05,0); R['chest']=ex(.17,-.06,0); R['neck']=ex(.16,.04,0); R['head']=ex(-.16,.10,.05); arms(R,'R',Vector((-.10,-.72,.62)),Vector((.40,.84,.30)),.75,-.05); arms(R,'L',Vector((.12,-.93,.28)),Vector((-.72,.10,.66)),.85,.10); R['clavL']=ex(0,-.10,.16); R['clavR']=ex(0,.10,-.18); return rig.pose(R,{},(0,0,0))
    C['fear']=(1,[fear()])
    def planted(R,root,zL=.10,zR=-.10,spread=1.5):      # τα πόδια μένουν στο πάτωμα, τα γόνατα λυγίζουν όσο χαμηλώνει η λεκάνη
        T={};G={}
        for s in 'LR':
            sg=1 if s=='L' else -1; an,g,b=foot(s,zL if s=='L' else zR,0,0,sg*w*spread); T['shin'+s]=(an,A((sg*(w*spread+.6),.5,6)),1); G['foot'+s]=ex(0,sg*.25)@g
        return rig.pose(R,T,(root[0]*sc,root[1]*sc,root[2]*sc),G)
    def env(t,a,b): return ease(min(1,max(0,t/a)))*ease(min(1,max(0,(1-t)/(1-b))))
    def cower(t):          # διπλώνει στα γόνατα, τα χέρια πάνω από το κεφάλι, τρέμει
        sh=math.sin(TAU*7*t)*.025+math.sin(TAU*11*t+1)*.015
        R={'hips':ex(.35,0,0),'spine':ex(.45+sh,.08,0),'chest':ex(.40,.08,sh),'neck':ex(.25,0,0),'head':ex(-.10+sh*2,.55*math.sin(TAU*t),sh)}
        for s in 'LR':
            sg=1 if s=='L' else -1; arms(R,s,Vector((sg*.55,.25,.80)),Vector((-sg*.80,.62,-.20+sh)),.35,-.1); R['clav'+s]=ex(0,-sg*.15,-sg*.30)
        return planted(R,(sh*.3,-.48,-.14),.16,-.14,1.8)
    n=48; C['cower']=(2.4,[cower(i/n) for i in range(n+1)])
    def look_(t):          # γυρίζει απότομα να δει πίσω, κρατάει, ξαναγυρίζει
        e=env(t,.18,.72); j=math.sin(TAU*5*t)*.04*e
        R={'hips':ex(0,.35*e,0),'spine':ex(.06+.08*e,.42*e,0),'chest':ex(.06,.55*e,.06*e),'neck':ex(.06,.55*e+j,0),'head':ex(-.04-.08*e,.80*e+j,.10*e)}
        arms(R,'R',Vector((-.18-.30*e,-.95+.20*e,-.35*e)),Vector((-.05-.20*e,-.90+.35*e,.25-.45*e)),.40,.10)
        arms(R,'L',Vector((.17+.05*e,-.96+.30*e,.10+.50*e)),Vector((-.10-.60*e,-.80+1.10*e,.45)),.55,.10)
        return planted(R,(-.04*e,-.06*e,0),.14,-.12,1.4)
    n=40; C['look']=(2.2,[look_(i/n) for i in range(n+1)])
    def fix(t):            # διορθώνει τη μάσκα με τα δύο χέρια και τινάζει το κεφάλι
        e=env(t,.22,.78); k=math.sin(TAU*4*t)*e
        R={'hips':ex(.02,0,0),'spine':ex(.07,0,.03*k),'chest':ex(.06+.04*e,0,.03*k),'neck':ex(.10+.14*e,.10*k,0),'head':ex(-.07+.16*e,.28*k,.22*k)}
        for s in 'LR':
            sg=1 if s=='L' else -1; arms(R,s,Vector((sg*(.18+.20*e),-.95+.68*e,.02+.72*e)),Vector((-sg*(.05+.55*e),-.95+1.80*e,.25+.05*e)),.40+.30*e,.10); R['clav'+s]=ex(0,0,sg*(-.05-.10*e))
        return planted(R,(0,-.02,0),.045,-.035,1.35)
    n=40; C['fix']=(3.0,[fix(i/n) for i in range(n+1)])
    def stumble(t):        # σκοντάφτει: πέφτει μπροστά, τα χέρια ψάχνουν ισορροπία
        e=env(t,.22,.35); k=math.sin(TAU*2.5*t)*e
        R={'hips':ex(.40*e,.20*k,.10*k),'spine':ex(.05+.45*e,0,.20*k),'chest':ex(.05+.35*e,0,.10*k),'neck':ex(.10-.30*e,0,0),'head':ex(-.07-.35*e,.20*k,0)}
        arms(R,'R',Vector((-.25-.55*e,-.95+.80*e,.05+.60*e)),Vector((-.05-.40*e,-.90+.90*e+.3*k,.30+.50*e)),.15,-.3)
        arms(R,'L',Vector((.25+.35*e,-.95+.55*e,.05+.90*e)),Vector((-.05+.20*e,-.90+.60*e-.3*k,.30+.60*e)),.15,-.3)
        return rig.pose(R,{},(0,-.22*e*sc,.16*e*sc))
    n=30; C['stumble']=(1.2,[stumble(i/n) for i in range(n+1)])
    def limp():
        R={}; R['spine']=ex(.45); R['chest']=ex(.45); R['neck']=ex(.5); R['head']=ex(.45,.2,.2)
        for s in 'LR': sg=1 if s=='L' else -1; arms(R,s,Vector((sg*.25,-.3,1)),Vector((sg*.1,.15,1)),.25,.3); R['leg'+s]=ex(-.55+sg*.15,0,-sg*.05); R['shin'+s]=ex(.5-sg*.2); R['foot'+s]=ex(.5)
        return rig.pose(R,{},(0,0,0))
    C['limp']=(1,[limp()]); L,an=pack(C); H['clips']=L; H['anim_at']=len(body); h=json.dumps(H,separators=(',',':')).encode(); h+=b' '*(-len(h)%4); r=struct.pack('<I',len(h))+h+body+an; z=zlib.compress(r,9); open(path,'wb').write(struct.pack('<I',len(r))+z); print(k,[c[0] for c in L],len(z)//1024,'KB','pole',[round(math.degrees(x[2].pole_angle)) for x in rig.T.values()])
if __name__=='__main__':
    for k in sys.argv[2:] or ['manos','sarri','vergou','maria']: people(f'{sys.argv[1]}/{k}.bin')
