"""Common construction tools. Blender 5.x. 1 unit = 1 m, +Z up, -Y street.
The production master batches objects by editable subassembly. Faces retain
purpose-oriented UVs along each beam. The realtime pass regenerates topology
with a lower tessellation and omits the deeply recessed details.
"""
import sys, os, bpy, random, math, json
from pathlib import Path
import numpy as np
from math import sin,cos,tan,sqrt,pi,atan2,radians,exp,floor,ceil
from mathutils import Vector as V, Matrix, Quaternion
from contextlib import contextmanager
ROOT=Path(__file__).resolve().parents[1]
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
opt={a.split('=')[0]:a.partition('=')[2] for a in args}
key=opt.get('id','A')
label={'A':'白浮水车','B':'云笺书院','C':'鱼灯酒楼'}[key]
code={'A':'Baifu','B':'Yunjian','C':'Yudeng'}[key]
game='game' in opt
low='low' in opt
rng=random.Random(2018)
shuff=random.Random(19432)
U=rng.uniform
choose=rng.choice
bpy.ops.wm.read_factory_settings(use_empty=True)
D=bpy.data
S=bpy.context.scene
S.unit_settings.system='METRIC'
S.render.fps=24
S.frame_start=1
S.frame_end=288
S.name='Fuyue_'+code
main=D.collections.new('负岳_'+label)
S.collection.children.link(main)
rig=D.collections.new('Studio · 布光与镜头')
S.collection.children.link(rig)
parts={}
def collection(n):
    if n not in parts:
        sub=D.collections.new(n)
        parts[n]=sub
        main.children.link(sub)
    return parts[n]
X=V((1,0,0));Y=V((0,1,0));Z=V((0,0,1));O=V((0,0,0))
pi2=pi*2
def P(x,y,z):return V((x,y,z))
def rotate(a,axis='Z'):return Matrix.Rotation(a,3,axis)
def lerp(a,b,t):return V(a).lerp(V(b),t)
def mix(a,b,t):return a+(b-a)*t
def rgb(s):return tuple((int(s[i:i+2],16)/255)**2.2 for i in [0,2,4])
def norm(v):return V(v).normalized()
def basis(n,sup=None):
    n=norm(n)
    p=V(sup) if sup is not None else (Z if abs(n.z)<.91 else Y)
    a=p.cross(n).normalized()
    if a.length<.00001:a=X.cross(n).normalized()
    return a,n.cross(a).normalized(),n
def sample(a,b,n):
    for i in range(n+1):yield mix(a,b,i/n)
def bez(pt,n=14):
    pts=list(map(V,pt))
    out=[]
    for i in range(n+1):
        q=pts[:]
        while len(q)>1:q=[u.lerp(v,i/n) for u,v in zip(q,q[1:])]
        out.append(q[0])
    return out
def multi(pt,k=5):
    q=list(map(V,pt))
    p=[q[0]]+q+[q[-1]]
    r=[]
    for a,b,c,d in zip(p,p[1:],p[2:],p[3:]):
        r+=bez([b,b+(c-a)/6,c-(d-b)/6,c],k)[:-1]
    return r+[q[-1]]
# key, sRGB, relief field, surface metal, emitted luminance
sw={}
def pal(kind,colors,metal=0,em=0):
    for z in colors.split():
        k,h=z.split(':')
        sw[k]=(rgb(h),kind,metal,em)
pal('elm','walnut:74432a wood:945836 cedar:ac6436 cut:d68c54 oak:995d34 beam:592f21 blackwood:3b2721 soot:261d1b dark:432319 plank:80472d oak2:77432b sap:d59a63 wet:482b24 bamboo:cea364 cane:b08146 straw:d5a456')
pal('elm','red:a73722 cin:b74528 oldred:822d21 mahogany:752a1c russet:993723 rust:813820 flame:c8552b jade:246e67 cyan:287f7a fjord:194853 mazarine:183343 greenblue:227581 inkblue:23394b railing:ae452d ochre:d89543')
pal('rock','stone:827e75 pave:a79b87 pave2:b4a895 paving:9f988e slab:c3b295 cliff:766f62 sand:ae946b crag:5b5c57 umber:624c36 soil:55412f mortar:4e4e48 granite:9d9587 pondwall:575650 plaster:f5e4c5 lime:e6d9be patina:989882 cream:dfcba1 gravel:6c6965 ash:c0ad95 inkstone:32393b')
pal('tile','slate:414c56 roof:354656 roof2:435565 roof3:475761 roof4:36404a roof5:53616c seam:485765 clay:49515a ridge:36454f bluegray:485564 eave:536471 tileend:697581 black:1c252d sea:1d6565 celadon:7dafa3 pottery:6c3523 jar:4b241c bone:e8d6ad china:a2c5bc indigo:193751 rouge:a82510 salmon:e85824')
pal('bronze','iron:43413b metal:585047 bronze:846031 um:674021 br:bd8133 trim:e2ab52 gilt:efbd68 darkgold:b28244 copper:bc7232 verd:488e80 verdi:306f67 oxide:386663 emerald:57a999',.65)
pal('silk','linen:e6be7b paper:fbebc9 rope:c89a5d rope2:ad7a47 cord:d84725 flag:c83a23 canvas:284665 awning:365780 pale:9eafab redcloth:a62118 ribbon:d7351a burgundy:761e1c persimmon:e76828 book:23415e book2:2b5457 purple:765077 tan:9d643e bluecloth:537d99 ink:202538')
pal('rock','bark:4f392b bark2:6b4830 bark3:886142 bark4:453025')
pal('silk','green:496a2d moss:708046 sage:87964e light:adbb47 leaf:728c3f olive:88923e fern:496737 grove:2d5134 spring:9bb541 liu:7f9c37 willow:a2ad4e pine:244d39 pine2:366746 pine3:4a7551 rice:afae3c goldrice:dfa93a wheat:f1c452 seed:ffd874 rustleaf:dc8227 petal:f5bc99 rose:e87094 pink:f994ba bloom:fdc2de white:fbefd1 violet:995eab lilac:c484cf wisteria:82519e mauve:e6aedf plum:923f6b')
pal('ripples','river:3b897e water:56a99e pool:1c6d66 jadepool:308679 deep:28615f wetrock:335d53')
pal('silk','foam:dfecdb mist:acd7cc ripple:85bfb1',0,.16)
pal('silk','pane:f9ab4d warm:e48a33 inner:ffa03a',0,.8)
pal('silk','lamp:ff9623 fire:ff5d12 lampred:ff4310 ember:ff6319',0,3.8)
pal('silk','pearl:ffdda0 lightgold:ffaf2c whitehot:fff3c4',0,5)
tiled={};mats={}
def material(k):
    if k in mats:return mats[k]
    color,field,metal,e=sw[k]
    m=D.materials.new(code+'_'+k)
    m.diffuse_color=(*color,1)
    m['pigment']=k
    m['field']=field or 'none'
    m['radiance']=e
    m.metallic=metal
    m.roughness={'elm':.63,'rock':.81,'bronze':.42,'ripples':.17,'tile':.65}.get(field,.72)
    mats[k]=m
    if game:return m
    m.use_nodes=True
    nodes=m.node_tree.nodes
    link=m.node_tree.links.new
    pr=next(x for x in nodes if x.type=='BSDF_PRINCIPLED')
    pr.location=(800,250)
    next(x for x in nodes if x.type=='OUTPUT_MATERIAL').location=(1130,240)
    pr.inputs['Base Color'].default_value=(*color,1)
    pr.inputs['Metallic'].default_value=metal
    pr.inputs['Roughness'].default_value=m.roughness
    if e:
        pr.inputs['Emission Color'].default_value=(*color,1)
        pr.inputs['Emission Strength'].default_value=e
    def make(node,x,y):
        nd=nodes.new('ShaderNode'+node);nd.location=(x,y);return nd
    if field:
        if field not in tiled:
            im=D.images.load(str(ROOT/'Maps'/(field+'.png')))
            if field!='scroll':im.colorspace_settings.name='Non-Color'
            im.pack()
            im.filepath='//../Maps/'+field+'.png'
            tiled[field]=im
        tex=make('TexImage',-1000,20)
        tex.image=tiled[field]
        if field=='scroll':
            link(tex.outputs[0],pr.inputs['Base Color'])
            pr.inputs['Emission Strength'].default_value=.21
            link(tex.outputs[0],pr.inputs['Emission Color'])
            return m
        sep=make('SeparateColor',-660,80)
        link(tex.outputs[0],sep.inputs[0])
        tint=make('MixRGB',-310,360);tint.blend_type='MULTIPLY'
        tint.inputs[0].default_value=1
        tint.inputs[1].default_value=tuple(c*(1.34 if field!='ripples' else 1.16) for c in color)+(1,)
        link(sep.outputs[0],tint.inputs[2])
        link(tint.outputs[0],pr.inputs['Base Color'])
        link(sep.outputs[2],pr.inputs['Roughness'])
        bump=make('Bump',-190,-60)
        bump.inputs['Strength'].default_value={'ripples':.62,'elm':.39,'tile':.32,'rock':.43}.get(field,.29)
        bump.inputs['Distance'].default_value={'ripples':.032,'elm':.012,'tile':.008,'rock':.021,'bronze':.005}.get(field,.004)
        link(sep.outputs[1],bump.inputs['Height'])
        link(bump.outputs[0],pr.inputs['Normal'])
        # Broad dampness and wear sit over the hand-directed grain.
        if field in {'rock','tile','elm','bronze'}:
            co=make('TexCoord',-1340,780)
            pat=make('TexNoise',-1040,680)
            pat.label='露痕 · 云斑'
            pat.inputs['Scale'].default_value={'rock':1.26,'tile':1.98,'elm':3.51,'bronze':5.16}[field]
            pat.inputs['Detail'].default_value=6.5
            pat.inputs['Roughness'].default_value=.693
            pat.inputs['Distortion'].default_value=.147
            link(co.outputs['Object'],pat.inputs['Vector'])
            glaze=make('ValToRGB',-624,761)
            glaze.label='石青 · 木蜡 · 黛瓦'
            rr=glaze.color_ramp
            rr.elements[0].position=.326
            rr.elements[1].position=.675
            pale=rr.elements.new(.53)
            pale.color=(.994,.982,.952,1)
            dark,light={
                'rock':((.463,.448,.383,1),(1.21,1.24,1.15,1)),
                'tile':((.537,.552,.515,1),(1.37,1.29,1.089,1)),
                'elm':((.516,.447,.406,1),(1.195,1.275,1.266,1)),
                'bronze':((.244,.635,.587,1),(1.158,1.11,1.03,1))}[field]
            rr.elements[0].color=dark
            rr.elements[-1].color=light
            link(pat.outputs[0],glaze.inputs['Fac'])
            mm=make('MixRGB',142,501);mm.blend_type='MULTIPLY'
            mm.inputs[0].default_value=.934
            link(tint.outputs[0],mm.inputs[1])
            link(glaze.outputs[0],mm.inputs[2])
            link(mm.outputs[0],pr.inputs['Base Color'])
            if key=='C' and k in ['paving','stone','patina','slab','granite','pave','pave2','cliff','crag']:
                # Slate below eaves is dark and partially reflective after rain.
                spat=make('ValToRGB',-348,1067)
                r=spat.color_ramp
                r.elements[0].position=.47
                r.elements[1].position=.562
                r.elements[0].color=(.161,.161,.161,1)
                r.elements[1].color=(.87,.87,.87,1)
                link(pat.outputs[0],spat.inputs[0])
                wet=make('MixRGB',401,734);wet.blend_type='MIX'
                wet.inputs[0].default_value=.903
                link(sep.outputs[2],wet.inputs[1]);link(spat.outputs[0],wet.inputs[2])
                link(wet.outputs[0],pr.inputs['Roughness'])
                pr.inputs['Coat Weight'].default_value=.36
                pr.inputs['Coat Roughness'].default_value=.146
                pr.inputs['Coat IOR'].default_value=1.333
                bump.inputs['Strength'].default_value=.218
                tint.inputs[1].default_value=tuple(c*.937 for c in color)+(1,)
            if field=='elm':
                bump.inputs['Strength'].default_value=.532
                bump.inputs['Distance'].default_value=.017
        if field=='silk' and e>.01:
            base=make('LayerWeight',-800,-427)
            soft=make('MapRange',-565,-405)
            soft.label='灯纸透光'
            soft.inputs[3].default_value=1.185
            soft.inputs[4].default_value=.55
            link(base.outputs['Facing'],soft.inputs[0])
            lm=make('MixRGB',157,-311);lm.blend_type='MULTIPLY'
            lm.inputs[0].default_value=1.0
            link(soft.outputs[0],lm.inputs[1]);link(tint.outputs[0],lm.inputs[2])
            link(lm.outputs[0],pr.inputs['Emission Color'])
            power=.67 if k in ['wire','thread','lightgold'] else .706 if e>3 else .801
            if key=='C' and k in ['koi','coral','blood','gauze','fin']:power=.646
            pr.inputs['Emission Strength'].default_value=e*power
        if field=='ripples':
            pr.inputs['IOR'].default_value=1.333
            pr.inputs['Transmission Weight'].default_value=.23
            pr.inputs['Coat Weight'].default_value=.22
        if field=='silk' and not e:pr.inputs['Sheen Weight'].default_value=.09
    return m
unit={'elm':2.2,'bronze':.6,'silk':.78,'tile':1.33,'rock':1.8,'ripples':2.9}
class Batch:
    def __init__(self,n,g,c,bv,objrot):
        self.name=n;self.group=g;self.c=V(c);self.bevel=bv
        self.v=[];self.f=[];self.smooth=[];self.ks={};self.indices=[];self.uv=[]
        self.objrot=objrot
    def add(self,v,fs,m,smooth=False,frame=None,uv=None):
        if m not in self.ks:self.ks[m]=len(self.ks)
        start=len(self.v)
        vv=[trans@V(p)-self.c for p in v]
        self.v.extend(vv)
        a=shuff.random();b=shuff.random()
        if uv is None:
            fac=1/unit.get(sw[m][1],1)
            ax,ay,az=(X,Y,Z) if frame is None else frame
            rot=trans.to_3x3()
            axes=[rot@V(u) for u in (ax,ay,az)]
            q=[(p.dot(axes[0])*fac,p.dot(axes[1])*fac,p.dot(axes[2])*fac) for p in vv]
        for i,f in enumerate(fs):
            if len(f)<3:continue
            if uv is None and len(f)==4:
                # A few silk seams have coincident endpoints. Emit one triangle there.
                if (vv[f[0]]-vv[f[3]]).length < .000001:f=f[:3]
                elif (vv[f[1]]-vv[f[2]]).length < .000001:f=(f[0],f[1],f[3])
            self.f.append(tuple(j+start for j in f));self.indices.append(self.ks[m])
            self.smooth.append(smooth if isinstance(smooth,bool) else bool(smooth[i]))
            if uv is not None:
                self.uv.extend(uv[i]);continue
            no=(vv[f[1]]-vv[f[0]]).cross(vv[f[-1]]-vv[f[0]])
            dx,dy,dz=[abs(no.dot(vv0)) for vv0 in axes]
            ix,iy=(0,1) if dz>=max(dx,dy) else ((0,2) if dy>=dx else (1,2))
            self.uv.extend((q[j][ix]+a,q[j][iy]+b) for j in f)
    def flush(self):
        if not self.v:return
        me=D.meshes.new(self.name)
        me.from_pydata(self.v,[],self.f)
        for k in self.ks:me.materials.append(material(k))
        me.polygons.foreach_set('material_index',np.array(self.indices,dtype=np.int32))
        me.polygons.foreach_set('use_smooth',np.array(self.smooth,dtype=np.bool_))
        uv=me.uv_layers.new(name='Grain',do_init=False)
        uv.uv.foreach_set('vector',np.asarray(self.uv,dtype=np.float32).ravel())
        me.update()
        ob=D.objects.new(self.name,me)
        ob.location=self.c
        ob.rotation_euler=self.objrot
        collection(self.group).objects.link(ob)
        if self.bevel and not game:
            bv=ob.modifiers.new('边角磨耗','BEVEL')
            bv.width=self.bevel;bv.segments=2;bv.limit_method='ANGLE'
            bv.angle_limit=.62;bv.harden_normals=True;bv.use_clamp_overlap=False
        self.v.clear();self.f.clear();self.smooth.clear();self.indices.clear();self.uv.clear()
        return ob
cur=None
trans=Matrix.Identity(4)
@contextmanager
def space(p=(0,0,0),a=0,axis='Z',rot=None):
    global trans
    saved=trans
    trans=trans@Matrix.Translation(V(p))@(rotate(a,axis) if rot is None else rot).to_4x4()
    try:yield
    finally:trans=saved
@contextmanager
def part(n,group='01 · 屋宇',at=None,bv=0,rot=(0,0,0)):
    global cur
    old=cur
    cur=Batch(n,group,trans@V(at if at is not None else O),bv,rot)
    try:yield
    finally:
        cur.flush()
        cur=old
def fc(v,f,m,s=False,axes=None,uv=None):cur.add(v,f,m,s,axes,uv)
def quad(a,b,c,d,m):fc([a,b,c,d],[(0,1,2,3)],m)
def tri(a,b,c,m):fc([a,b,c],[(0,1,2)],m)
cube=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
def box(p,size,m,R=None):
    c=V(p);x,y,z=(u*.5 for u in size)
    r,s,t=(X,Y,Z) if R is None else [R@i for i in (X,Y,Z)]
    u,v,w=r*x,s*y,t*z
    ring=[c-u-v,c+u-v,c+u+v,c-u+v]
    axes=(r,s,t) if x>=max(y,z) else ((s,t,r) if y>=z else (t,r,s))
    fc([p-w for p in ring]+[p+w for p in ring],cube,m,False,axes)
def beam(a,b,w,h,m,up=None):
    a,b=V(a),V(b);x=b-a
    if x.length<1e-5:return
    u,v,d=basis(x,up)
    box((a+b)*.5,(x.length,w,h),m,Matrix([d,u,v]).transposed())
def tube(pts,r,m,n=8,cap=True,smooth=True,axis=None):
    pts=list(map(V,pts))
    if len(pts)<2:return
    if game:n=min(n,max(3,round(n*(.42 if low else .65))))
    rr=r if isinstance(r,(list,tuple,np.ndarray)) else [r]*len(pts)
    v=[];fs=[];s=[]
    base=None
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        if base is None:u,w,d=basis(d,axis);base=u
        else:
            w=d.cross(base).normalized()
            if w.length<.01:u,w,d=basis(d)
            else:u=w.cross(d).normalized()
            base=u
        v.extend(p+(u*cos(t*pi2/n)+w*sin(t*pi2/n))*rr[i] for t in range(n))
        if i:
            j=(i-1)*n
            for t in range(n):
                h,k=j+t,j+(t+1)%n
                fs.append((h,k,k+n,h+n));s.append(smooth)
    if cap:
        fs.extend([tuple(reversed(range(n))),tuple(range(len(v)-n,len(v)))]);s.extend([False,False])
    fc(v,fs,m,s,((pts[-1]-pts[0]).normalized(),u,w))
def cyl(a,b,r,m,n=12,r2=None):tube([a,b],[r,r2 or r],m,n)
def post(x,y,z,h,r,m,n=12,r2=None):cyl((x,y,z),(x,y,z+h),r,m,n,r2)
def sweep(p,axis,profile,m,n=16,smooth=True,cap=True):
    p=V(p);u,v,d=basis(axis)
    if game:n=max(4,round(n*(.45 if low else .7)))
    verts=[p+d*h+(u*cos(t*pi2/n)+v*sin(t*pi2/n))*r for h,r in profile for t in range(n)]
    faces=[];sm=[]
    for i in range(len(profile)-1):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n
            faces.append((a,b,b+n,a+n));sm.append(smooth)
    if cap:
        faces.extend([tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))]);sm.extend([False,False])
    fc(verts,faces,m,sm,(d,u,v))
def lathe(p,profile,m,n=20):sweep(p,Z,profile,m,n)
def oval(p,r,m,n=12,k=7,R=None):
    x,y,z=r;u=V(p)
    if game:n=max(5,n//2);k=max(3,k//2)
    f=[];v=[]
    for i in range(1,k):
        for j in range(n):
            a=pi*i/k-pi*.5;t=pi2*j/n
            h=P(x*cos(a)*cos(t),y*cos(a)*sin(t),z*sin(a))
            v.append(u+(h if R is None else R@h))
            if i>1:
                g=(i-2)*n+j;l=(i-2)*n+(j+1)%n
                f.append((g,l,l+n,g+n))
    w=Z*z if R is None else R@(Z*z)
    v.extend([u-w,u+w])
    for j in range(n):
        a=(k-2)*n+j;b=(k-2)*n+(j+1)%n
        f.extend([(len(v)-2,(j+1)%n,j),(len(v)-1,a,b)])
    fc(v,f,m,True)
def ring(p,axis,r,w,m,n=32,k=6,span=(0,pi2)):
    u,v,d=basis(axis)
    pts=[V(p)+r*(u*cos(t)+v*sin(t)) for t in sample(*span,max(6,n//2) if game else n)]
    tube(pts,w,m,k,False,axis=d)
def grid(arr,m,flip=False,s=True):
    n=len(arr[0]);f=[]
    for i in range(len(arr)-1):
        for j in range(n-1):
            a=i*n+j
            p=(a,a+1,a+1+n,a+n)
            f.append(p[::-1] if flip else p)
    fc(sum(arr,[]),f,m,s)
def strip(a,b,m,flip=False):grid([list(a),list(b)],m,flip)
def face2side(v,f,m):fc(v,f+[tuple(reversed(k)) for k in f],m)
def knot(p,r=.04,m='gilt'):
    oval(p,(r,r,r),m,8,5)
def bulge(a,b,r):return [a,(V(a)+V(b))*.5+V(r),b]
def glint(pt):return V(pt)
