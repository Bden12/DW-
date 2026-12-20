"""Concept previews: sphere-traces kit.py sculpts (no Blender) with painted shading. Usage: OUT=<dir> python tools/blender/concepts/designs.py <id ...> [big|small] (needs numpy, pillow)."""
import sys, types, json, math
for m in ("bpy","bmesh"): sys.modules.setdefault(m, types.ModuleType(m))
import os; R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+"/"; sys.path.insert(0,R)
import numpy as np
from PIL import Image
from kit import *            # noqa
from kit import _rot, SLOTS
RIG=json.load(open(R+"rig.json"))

def vnoise(p, seed=0):
    i=np.floor(p).astype(np.int64); f=p-i; f=f*f*(3-2*f); out=0
    for dx in (0,1):
        for dy in (0,1):
            for dz in (0,1):
                n=(i[:,0]+dx)*374761393+(i[:,1]+dy)*668265263+(i[:,2]+dz)*2147483647+seed*1274126177
                n=(n^(n>>13))*1274126177 & 0xffffffff; h=((n^(n>>16))&0xffff)/65535.
                out=out+h*np.where(dx,f[:,0],1-f[:,0])*np.where(dy,f[:,1],1-f[:,1])*np.where(dz,f[:,2],1-f[:,2])
    return out
def fbm(p,o=4): return sum(vnoise(p*2**k,k)*.5**k for k in range(o))/sum(.5**k for k in range(o))

class C:
    def __init__(s,id): s.joint={j["name"]:j for j in RIG[id]["joints"]}; s.parts=[]
    def o(s,j): return np.array(s.joint[j]["xform"][:3])
    def sculpt(s,j,what,sc,*a,**k): s.parts.append((s.o(j),sc))
    def balls(s,j,what,items,segs=0):
        for c,r,slot in items:
            q=Sculpt(slot); q.add(blob(c,r)); s.parts.append((s.o(j),q))

def field(parts,p):
    d=np.full(len(p),9.); w=np.zeros(len(p),int)
    for i,(o,sc,lo,hi) in enumerate(parts):
        q=p-o; gap=np.linalg.norm(np.maximum(np.maximum(lo-q,q-hi),0),axis=1)
        m=gap<np.minimum(d,.12); v=gap+.05
        if m.any(): v=v.copy(); v[m]=sc.field(q[m])
        t=v<d; d=np.where(t,v,d); w[t]=i
    return d,w

def render(c,pal,view,size=(420,480),centre=(0,.8,0),span=2.0,bg=(38,42,50)):
    parts=[]
    for o,sc in c.parts:
        lo,hi=sc.bounds(); parts.append((o,sc,np.array(lo),np.array(hi)))
    yaw,pitch=map(math.radians,view); W,H=size
    f=np.array([math.sin(yaw)*math.cos(pitch),-math.sin(pitch),math.cos(yaw)*math.cos(pitch)])   # looking along +z sees the face
    r=np.cross(f,[0,1,0]); r/=np.linalg.norm(r); u=np.cross(r,f)
    X,Y=np.meshgrid((np.arange(W)+.5-W/2)/H*span,-(np.arange(H)+.5-H/2)/H*span)
    p=np.array(centre)-f*3+X.reshape(-1,1)*r+Y.reshape(-1,1)*u; t=np.zeros(len(p)); live=np.arange(len(p)); hit=np.zeros(len(p),bool)
    for _ in range(90):
        d,_w=field(parts,p[live]+f*t[live,None]); h=d<.0016; hit[live[h]]=True; t[live]+=np.maximum(d*.8,.0008)
        live=live[~h&(t[live]<6)]
        if not len(live): break
    img=np.zeros((len(p),3))+np.array(bg)/255.; g=(Y.reshape(-1)/span+.5)[:,None]; img=img*(.65+.6*g)
    q=p[hit]+f*t[hit,None]; _,w=field(parts,q)
    lab=np.zeros(len(q),int)
    for i,(o,sc,_l,_h) in enumerate(parts):
        m=w==i
        if m.any(): lab[m]=sc.labels(q[m]-o)
    def grad(e):
        n=np.stack([field(parts,q+np.eye(3)[k]*e)[0]-field(parts,q-np.eye(3)[k]*e)[0] for k in range(3)],1); return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)
    n=grad(.003); wide=grad(.03)
    ao=np.ones(len(q))
    for s,a in ((.03,.9),(.08,.75),(.18,.5)): ao-=a*np.clip(s-field(parts,q+n*s)[0],0,s)/s*.5
    ao=np.clip(ao,.12,1)
    cav=np.clip(field(parts,q-n*.02)[0]+.02,-.02,.02)/.02   # >0 on thin edges
    edge=np.clip(1-np.sum(n*wide,1),0,1)
    col=np.zeros((len(q),3)); spec=np.zeros(len(q)); em=np.zeros(len(q)); gl=np.zeros(len(q))+20
    for i,sn in enumerate(SLOTS):
        m=lab==i
        if not m.any(): continue
        e=pal[sn]; a,b=np.array(e[0]),np.array(e[1]); kind=e[2]; x=q[m]
        if kind=="fur":
            nn=fbm(x*np.array([60,13,30]),3)*.65+fbm(x*6)*.35; amp=.55
        elif kind=="shell": nn=fbm(x*9,5); amp=.22; spec[m]=.5; gl[m]=34
        elif kind=="wet": nn=fbm(x*14,4); amp=.2; spec[m]=.65; gl[m]=50
        elif kind=="cloth": nn=fbm(x*np.array([34,5,34]),3)*.6+fbm(x*9)*.4; amp=.45
        elif kind=="metal": nn=fbm(x*16,5); amp=.25; spec[m]=.8; gl[m]=26
        elif kind=="bone": nn=fbm(x*np.array([22,12,22]),4); amp=.2; spec[m]=.25
        else: nn=np.full(len(x),.5); amp=0; em[m]=1
        tt=np.clip((nn-.5)*2.6+.5,0,1)[:,None]; col[m]=a*(1-tt)+b*tt
        if amp:
            h=.004; fr=np.array([60,13,30]) if kind=="fur" else np.array([38,9,38]) if kind=="cloth" else np.array([42,42,42])
            b0=vnoise(x*fr); gb=np.stack([vnoise((x+np.eye(3)[k]*h)*fr)-b0 for k in range(3)],1)
            nm=n[m]-gb*amp*1.4; n[m]=nm/np.linalg.norm(nm,axis=1,keepdims=True)
    wear=np.clip(edge*5,0,1)*(cav>-.3)*(em<.5); col=col*(1+.45*wear[:,None])
    def L(v): v=np.array(v,float); return v/np.linalg.norm(v)
    key=L(-f*.55+u*.8-r*.6); fill=L(-f*.5+r*.9); back=L(f*.7+u*.5+r*.6)
    sh=np.ones(len(q)); tt=.04
    for _ in range(14): d=field(parts,q+n*.012+key*tt)[0]; sh=np.minimum(sh,np.clip(d*9/tt*.5+.15,0,1)); tt+=np.clip(d.mean(),.03,.09)
    df=np.clip(n@key,0,1)*sh
    lit=col*((df*1.75)[:,None]*np.array([1,.93,.82])+(np.clip(n@fill,0,1)*.3*ao)[:,None]*np.array([.6,.75,1])+((.2+.2*n[:,1])*ao**1.5)[:,None]*np.array([.75,.85,1.05]))
    hv=L(key-f); lit+=(spec*np.clip(n@hv,0,1)**gl*sh*.8)[:,None]
    lit+=(np.clip(1+n@f,0,1)**3*np.clip(n@back+.3,0,1)*.9)[:,None]*(col*.5+np.array([.25,.3,.36]))
    lit=np.where(em[:,None]>.5,col*(1.0+.5*np.clip(-(n@f),0,1)[:,None]),lit)
    # glow spill from emissive parts
    for o,sc in c.parts:
        s=sc.slot
        if s in ("glow",) :
            lo,hi=map(np.array,sc.bounds()); ce=(lo+hi)/2+o; v=ce-q; dd=np.linalg.norm(v,axis=1); lit+=(em<.5)[:,None]*(np.clip((n*v).sum(1)/(dd+1e-6),0,1)*.028/(dd**2+.02))[:,None]*np.array(pal["glow"][1])*(.25+.75*col)
    lit=lit*.6; lit=lit*(2.51*lit+.03)/(lit*(2.43*lit+.59)+.14); img[hit]=np.clip(lit,0,1)**(1/2.0)
    return Image.fromarray((np.clip(img,0,1)*255).astype(np.uint8).reshape(H,W,3))

VIEWS=((-28,8),(-90,5),(152,14),(-18,52))   # 3/4 front, side, 3/4 back, game camera
def _one(a):
    import designs
    id,v,size=a; build,pal,centre,span=designs.D[id]; c=C(id); build(c); return render(c,pal,v,size,centre,span)
def sheet(id,ims,size=(420,480)):
    o=Image.new("RGB",(size[0]*len(ims),size[1]))
    for i,m in enumerate(ims): o.paste(m,(i*size[0],0))
    o.save(os.path.join(os.environ.get("OUT","."),f"{id}.png")); print(id,o.size)
