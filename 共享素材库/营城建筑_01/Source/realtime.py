"""Self-contained glTF 2.0 writer. No external plug-ins. Indexed primitives
grouped by function, AO vertex bake, color managed PNGs, radiance and field
metadata in UV2 for the companion Godot shader. Axis conversion (X,Z,-Y).
"""
from kit import *
import struct
from mathutils.bvhtree import BVHTree
from collections import defaultdict
import time
clock=time.time()
class Pack:
    def __init__(self):
        self.b=bytearray()
        self.g={'asset':{'version':'2.0','generator':'Fuyue · Timber 1.0'},'scene':0,'scenes':[{'nodes':[]}],
                'nodes':[],'meshes':[],'materials':[],'buffers':[{}],'bufferViews':[],'accessors':[],
                'textures':[],'images':[],'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}]}
    def append(self,key,item):
        idx=len(self.g[key]);self.g[key].append(item);return idx
    def data(self,raw,target=None):
        while len(self.b)%4:self.b+=b'\0'
        view={'buffer':0,'byteOffset':len(self.b),'byteLength':len(raw)}
        if target:view['target']=target
        self.b+=raw
        return self.append('bufferViews',view)
    def accessor(self,a,typ=5126,unit=False,bounds=False,tar=34962):
        a=np.ascontiguousarray(a,{5125:'<u4',5123:'<u2',5126:'<f4',5121:'u1'}[typ])
        assert a.size>0 and np.isfinite(a).all()
        width=1 if a.ndim==1 else a.shape[-1]
        v={'bufferView':self.data(a.tobytes(),tar),'componentType':typ,'count':len(a),'type':{1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4'}[width]}
        if unit:v['normalized']=True
        if bounds:
            a=a.reshape((-1,width))
            v.update({'min':a.min(axis=0).tolist(),'max':a.max(axis=0).tolist()})
        return self.append('accessors',v)
    def texture(self,name):
        for i,k in enumerate(self.g['images']):
            if k['name']==name:return i
        v=self.data((ROOT/'Maps'/(name+'.png')).read_bytes())
        i=self.append('images',{'bufferView':v,'name':name,'mimeType':'image/png'})
        return self.append('textures',{'sampler':0,'source':i})
    def mat(self,name):
        for i,m in enumerate(self.g['materials']):
            if m['name']==name:return i
        p={'metallicFactor':0.,'roughnessFactor':.691}
        m={'name':name,'doubleSided':True,'pbrMetallicRoughness':p}
        if name=='Painting':
            p['baseColorTexture']={'index':self.texture('scroll')}
            m['emissiveTexture']={'index':p['baseColorTexture']['index']};m['emissiveFactor']=[.24]*3
        elif name=='Water':
            p['metallicFactor']=.13;p['roughnessFactor']=.217
        elif name=='Bell':
            p['metallicFactor']=.47;p['roughnessFactor']=.436
        elif name=='Fire':
            m['emissiveFactor']=[.616,.178,.037]
        elif name=='Light':
            m['emissiveFactor']=[.248,.071,.016]
        elif not low:
            p['baseColorTexture']={'index':self.texture('grain')}
        return self.append('materials',m)
    def node(self,name,origin,prims):
        m=self.append('meshes',{'name':name,'primitives':prims})
        k=self.append('nodes',{'name':name,'mesh':m,'translation':[float(v) for v in origin]})
        self.g['scenes'][0]['nodes'].append(k)
        return k
    def animate(self,k,name,seconds,cycles):
        if 'animations' not in self.g:self.g['animations']=[]
        ti=np.linspace(0,seconds,49)
        rots=[]
        for t in ti:
            if name=='Wheel':rot=Quaternion(X,-t/seconds*pi2)
            else:rot=Quaternion(norm(P(-sin(.537),0,-cos(.537))),sin(t/seconds*pi2*cycles)*.053)
            # Keep successive keys on one quaternion hemisphere, including
            # the 180-degree crossing, for readers using component lerp.
            vec=[rot.x,rot.y,rot.z,rot.w]
            if rots and sum(a*b for a,b in zip(rots[-1],vec))<0:
                vec=[-x for x in vec]
            rots.append(vec)
        st=self.accessor(ti,bounds=True,tar=None);rot=self.accessor(rots,tar=None)
        self.append('animations',{'name':name+'-loop','samplers':[{'input':st,'output':rot,'interpolation':'LINEAR'}],
                                  'channels':[{'target':{'node':k,'path':'rotation'},'sampler':0}]})
    def write(self,path):
        while len(self.b)%4:self.b+=b'\0'
        self.g['buffers'][0]['byteLength']=len(self.b)
        h=json.dumps(self.g,ensure_ascii=False,separators=(',',':')).encode()
        while len(h)%4:h+=b' '
        path.write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(h)+len(self.b),len(h),0x4e4f534a)+h+struct.pack('<II',len(self.b),0x004e4942)+self.b)
def tree(obs):
    p=[];t=[]
    for o in obs:
        if o.name in ['Wheel','Carp','Fall','Splashes','PurpleRain','Willow','WelcomingPine','People']:continue
        mesh=o.data
        i=len(p)
        p.extend([o.matrix_world@v.co for v in mesh.vertices])
        t.extend([tuple(i+j for j in f.vertices) for f in mesh.loop_triangles])
    return BVHTree.FromPolygons(p,t,all_triangles=True)
def shadow(bvh,points,normal):
    nr=8 if low else 14
    rays=[norm((cos(i*2.39996)*sqrt(1-v*v),sin(i*2.39996)*sqrt(1-v*v),v)) for i in range(nr) for v in [(i+.5)/nr]]
    out=np.empty(len(points),dtype='f')
    for i,(v,n) in enumerate(zip(points,normal)):
        z=V(n).normalized();x,y,z=basis(z)
        pos=V(v)+z*.012
        s=0
        for d in rays:
            dis=bvh.ray_cast(pos,x*d.x+y*d.y+z*d.z,1.95)[3]
            if dis is not None:s+=1-min(1,dis/2.03)**.59
        out[i]=max(.299,1-.806*s/nr)
    return out
def classify(o):
    if o.name=='PaddleFoam':return 'Splashes'
    if o.name=='StoneCourses':return 'Foundation'
    if o.name in ['Waterline','Osmanthus','LotusFerry']:return 'Garden'
    if o.name in ['Wheel','Channel','Splashes','Fall','Carp','FestivalSilks','LanternRow','CloudScroll','PurpleRain','Willow','WelcomingPine','Rice','People','KoiWater','Irrigation','Reflections','WritingDesks','Banquet','KitchenFire']:return o.name
    if o.name in ['Bank','RearGarden','Courtyard','Leaves','ScholarRocks']:return 'Garden'
    if o.name in ['Flagstones','Quayside','Terraces']:return 'Foundation'
    if o.name.endswith(('_Clay','_RoofDeck','_Crest')) or o.name in ['TwinCranes','WaveCrest','KitchenRoof','EaveBand']:return 'Roof'
    return 'Timber'
def get(arr,k,n,d='f'):
    a=np.empty(len(arr)*n,dtype=d);arr.foreach_get(k,a)
    return a.reshape(-1,n)
def cv(arr):
    return arr[..., [0,2,1]]*np.array([1.,1.,-1.],dtype=np.float32)
def export():
    obs=[o for o in main.all_objects if o.type=='MESH']
    bvh=tree(obs)
    pack=Pack()
    numpolys=0;numverts=0;draws=0
    groups=defaultdict(lambda:defaultdict(list));origin={}
    material_labels={'ripples':1,'elm':2,'silk':3,'rock':4,'bronze':5,'tile':6,'scroll':7}
    for o in obs:
        mesh=o.data
        name=classify(o)
        anchor=V(o.location) if name in ['Carp','Wheel','People'] else O
        origin[name]=cv(np.array(anchor))
        verts=get(mesh.vertices,'co',3)+np.array(o.location,dtype=np.float32)
        tri=get(mesh.loop_triangles,'loops',3,'i')
        mask=get(mesh.loop_triangles,'area',1)[:,0]>1.e-9
        ix=get(mesh.loops,'vertex_index',1,'i')[:,0]
        pts=verts[ix]
        nr=get(mesh.corner_normals,'vector',3)
        uv=get(mesh.uv_layers[0].uv,'vector',2)
        uv[:,1]=1-uv[:,1]
        faces=get(mesh.loop_triangles,'material_index',1,'i')[:,0]
        qx=np.concatenate((pts,nr),axis=1).round(4)
        _,ids,rev=np.unique(qx,axis=0,return_inverse=True,return_index=True)
        ao=shadow(bvh,pts[ids],nr[ids])[rev.ravel()]
        for i,mat in enumerate(mesh.materials):
            index=tri[(faces==i)&mask].ravel()
            if not len(index):continue
            pig=mat['pigment']
            color,f,metal,e=sw[pig]
            mode='Paper'
            if f=='scroll':mode='Painting'
            elif f=='ripples':mode='Water'
            elif e>.65:mode='Fire' if e>=1.0 else 'Light'
            elif metal>.48 and not low:mode='Bell'
            if name in ['Splashes','Fall','Channel','Irrigation','KoiWater','Reflections'] and pig in ['foam','mist','ripple']:mode='Water'
            if low and mode not in ['Water','Painting','Fire','Light']:mode='Paper'
            colors=(np.array(color,dtype='f')[None,:]*((ao[index,None]*1.18) if e<.32 and f!='scroll' else 1.0))
            colors=np.broadcast_to(colors,(len(index),3))
            prop=np.zeros((len(index),2),dtype='f')
            prop[:,0]=material_labels.get(f,0)*.125
            prop[:,1]=float(e)*.16666667
            batch=np.concatenate((cv(pts[index]-np.array(anchor)),cv(nr[index]),uv[index],prop,colors),axis=1)
            groups[name][mode].append(batch.astype('f'))
    print('AO',time.time()-clock,flush=True)
    for name,surfaces in groups.items():
        prims=[]
        for mode,chunks in surfaces.items():
            d=np.concatenate(chunks,axis=0)
            un,ix,idx=np.unique(d.round(5),axis=0,return_index=True,return_inverse=True)
            a=d[ix]
            colors=np.empty((len(a),4),dtype='u1')
            colors[:,:3]=np.round(np.clip(a[:,10:13],0,1)*255)
            colors[:,3]=255
            props={'POSITION':pack.accessor(a[:,:3],bounds=True),'NORMAL':pack.accessor(a[:,3:6]),'TEXCOORD_0':pack.accessor(a[:,6:8]),'TEXCOORD_1':pack.accessor(a[:,8:10]),'COLOR_0':pack.accessor(colors,5121,True)}
            prims.append({'attributes':props,'material':pack.mat(mode),'indices':pack.accessor(idx.ravel(),5123 if len(a)<65535 else 5125,tar=34963)})
            numpolys+=len(d)//3;numverts+=len(a);draws+=1
        k=pack.node(name,origin[name],prims)
        if name=='Wheel':pack.animate(k,name,12,1)
        if name=='Carp':pack.animate(k,name,8,3)
    path=ROOT/'Godot/Fuyue_City/Art/Model'/(code+('_Town' if low else '')+'.glb')
    pack.write(path)
    info={'code':code,'path':path.name,'bytes':path.stat().st_size,'triangles':numpolys,'vertices':numverts,'surfaces':draws,'nodes':list(groups),'AO_samples':8 if low else 14}
    (ROOT/'Tests'/(path.stem+'-glb.json')).write_text(json.dumps(info,indent=2),encoding='utf8')
    print('GLB',path.name,numpolys,numverts,draws,path.stat().st_size,'elapsed',time.time()-clock,flush=True)

