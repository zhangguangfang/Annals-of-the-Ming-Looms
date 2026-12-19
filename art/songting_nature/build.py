import bpy, random, math
from pathlib import Path
from mathutils import Vector as V
from math import sin,cos,pi
root=Path(__file__).resolve().parent
src=root.parents[1]/'game_project/assets/songting'
out=src/'nature'
out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
random.seed(315)
u=random.uniform
def rgb(c):
 return V([(int(c[i:i+2],16)/255)**2.2 for i in (0,2,4)])
mat=bpy.data.materials.new('Songting | Mineral pigment')
mat.use_nodes=True
nt=mat.node_tree
col=nt.nodes.new('ShaderNodeVertexColor')
col.layer_name='Color'
nt.links.new(col.outputs[0],nt.nodes.get('Principled BSDF').inputs[0])
nt.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.91
verts=[];faces=[];colors=[];objects=[]
def face(ids,c):
 faces.append(ids);colors.extend([(*x,1) for x in c])
def save(name,x,y):
 m=bpy.data.meshes.new(name)
 m.from_pydata(verts,[],faces)
 m.update()
 assert not m.validate()
 attr=m.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
 for d,c in zip(attr.data,colors):d.color=c
 m.materials.append(mat)
 o=bpy.data.objects.new(name,m);s.collection.objects.link(o)
 bpy.context.view_layer.objects.active=o;o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,export_vertex_color='ACTIVE',export_yup=True)
 print('ASSET',name,len(m.loop_triangles),list(o.dimensions))
 o.location=(x,y,0);o.select_set(False);objects.append(o)
 verts.clear();faces.clear();colors.clear()
def limb(path,n=7):
 rings=[]
 for i,p in enumerate(path):
  v=V(p[:3]);t=(V(path[min(i+1,len(path)-1)][:3])-V(path[max(0,i-1)][:3])).normalized()
  a=t.orthogonal().normalized() if not i else (a-t*t.dot(a)).normalized()
  b=t.cross(a)
  ring=[]
  for j in range(n):
   q=2*pi*j/n
   ring.append(len(verts));verts.append(v+p[3]*(cos(q)*a+sin(q)*b))
  if rings:
   for j in range(n):
    k=j-1
    c=rgb(['664331','73503a','80593d','694536'][j%4])
    face([rings[-1][k],rings[-1][j],ring[j],ring[k]],[c*.86,c*.86,c,c])
  rings.append(ring)
 for r in [rings[0][::-1],rings[-1]]:face(r,[rgb('644832')]*n)
def roots(r):
 for i in range(6):
  a=i*pi/3;d=u(1.55,2.5)*r
  limb([(0,0,r*1.75,r*.5),(d*.54*cos(a),d*.54*sin(a),r*.48,r*.52),(d*cos(a),d*sin(a),.004,.004)],5)
# Closed quad patches projected onto a perturbed sphere, with shared boundary vertices.
def puff(p,r,pal,n=3):
 lo,mid,hi=map(rgb,pal)
 phase=u(0,6);idx={};paint={}
 def point(key):
  if key in idx:return idx[key]
  h=V(key).normalized();x,y,z=h
  w=1+.075*sin(x*5+phase)*cos(y*4-z*3)+u(-.065,.065)
  q=V((x*r[0],y*r[1],z*r[2]))*w
  idx[key]=i=len(verts);verts.append(V(p)+q)
  f=max(-1,min(1,z*.86-x*.22+u(-.17,.17)))
  paint[i]=mid.lerp(hi if f>0 else lo,abs(f))
  return i
 for axis in range(3):
  for sign in [-1,1]:
   for i in range(n):
    for j in range(n):
     ids=[]
     for l,k in [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]:
      key=[sign*n,l*2-n,k*2-n]
      ids.append(point(tuple(key[-axis:]+key[:-axis])))
     if sign<0:ids.reverse()
     tone=u(.92,1.07)
     face(ids,[paint[t]*tone for t in ids])
pine=('153f38','28715a','72aa72')
jade=('215441','48895b','93bd65')
spring=('427043','84ae4b','c3d769')
gold=('ad4d24','e5982e','ffda60')
red=('8b3021','cb4b24','f69838')
def cloud(p,r,pal,count=5):
 puff(p,r,pal,4)
 for j in range(count):
  a=2*pi*j/count+u(-.26,.26);f=u(.38,.65)
  q=(p[0]+cos(a)*r[0]*.71,p[1]+sin(a)*r[1]*.71,p[2]+u(-.31,.27)*r[2])
  puff(q,(r[0]*f,r[1]*f,r[2]*f*1.09),pal)
def tree(kind):
 if kind==0:
  path=[(0,0,-.008,.053),(.024,0,.14,.038),(-.061,.02,.27,.031),(-.04,0,.34,.027),(.084,0,.45,.021),(.112,.01,.55,.016),(.055,.01,.64,.009)]
  arms=[(2,-.29,0,.305,.139),(3,-.115,.17,.41,.126),(4,.309,.037,.469,.14),(4,.043,-.169,.494,.105),(5,-.119,-.015,.558,.115),(5,.07,.026,.668,.153)]
  for j,(i,x,y,z,r) in enumerate(arms):
   b=path[i];limb([(*b[:3],.016),(.36*b[0]+.64*x,.6*y,z-.062,.011),(x,y,z,.005)])
   cloud((x,y,z),(r,r*.84,r*.46),pine if j%3!=1 else jade)
 else:
  height=[0,.53,.67,.435][kind]
  lean=[0,-.045,.033,-.09][kind]
  path=[(0,0,-.008,.049),(lean*.3,0,.12,.034),(lean*.23,.016,height*.47,.027),(lean,0,height*.72,.019),(lean,.01,height,.009)]
  for i in range(8):
   a=i*2.4+.4;h=height*(.5+i*.062)
   d=[0,.185,.15,.19][kind]*(1-i*.048)*u(.84,1.22)
   x=lean+cos(a)*d;y=sin(a)*d
   b=path[1+i//4]
   limb([(*b[:3],.017),((b[0]+x)*.5,y*.52,h*.71,.013),(x,y,h,.005)])
   r=[0,.127,.099,.112][kind]*u(.86,1.12)
   pal=[pine,jade if i<4 else spring,gold,red if i<6 else gold][kind]
   cloud((x,y,h),(r,r,r*[0,.88,1.12,.72][kind]),pal,3)
  cloud((lean,0,height),[(0,)*3,(.155,.14,.134),(.115,.11,.157),(.122,.123,.1)][kind],[pine,spring,gold,red][kind])
 limb(path,9);roots(.048)
for i,name in enumerate(['pine','camphor','ginkgo','maple']):
 tree(i);save('tree_'+name,i-1.5,.46)
def rock(x,y,w,d,h,lean=0,moss=True):
 n=random.randint(6,9);start=u(0,6)
 angles=[start+(j+u(-.18,.18))*2*pi/n for j in range(n)]
 base=[u(.83,1.09) for a in angles]
 slope=u(-.19,.19)
 rings=[]
 for k,(z,r,c) in enumerate([(-.055,.84,'59615c'),(.26,1,'787f79'),(.79,.85,'969991'),(1,.61,'bdb9a6')]):
  ring=[]
  for a,v in zip(angles,base):
   f=v*r*u(.9,1.07)
   ring.append(len(verts));verts.append((x+w*(cos(a)*f+lean*z),y+d*sin(a)*f,h*(z+(slope*cos(a)+u(-.07,.07) if k else 0))))
  if rings:
   for j in range(n):
    t=u(.84,1.12)
    face([rings[-1][j-1],rings[-1][j],ring[j],ring[j-1]],[last*t]*2+[rgb(c)*t]*2)
  rings.append(ring);last=rgb(c)
 face(rings[0][::-1],[rgb('565e59')]*n);face(ring,[last]*n)
 if moss:
  for j in range(4):
   f=u(-.37,.03)
   puff((x+w*(lean+f),y+d*u(-.34,.18),h*(.997+slope*f)),(w*u(.19,.37),d*u(.18,.36),min(.022,h*.117)),('4a673e','80974e','adba68'),2)
groups=[
 [(-.04,.02,.146,.139,.47,-.38),(.105,.034,.102,.12,.314,-.28),(-.185,.01,.1,.105,.216,-.42),(.02,-.093,.11,.074,.154)],
 [(-.085,.03,.234,.17,.21,.22),(.179,.005,.136,.124,.153),(.033,-.127,.129,.089,.087),(-.225,-.11,.09,.067,.078)],
 [(-.16,.034,.164,.142,.273,.43),(.04,.062,.14,.128,.369,.49),(.219,.02,.118,.13,.204,.41),(-.02,-.095,.129,.093,.121)],
 [(-.196,.05,.122,.1,.095),(.045,.028,.164,.133,.139),(.245,.039,.086,.065,.077),(-.077,-.102,.076,.065,.059)]]
for i,g in enumerate(groups):
 for params in g:rock(*params,moss=i!=3)
 for j in range(8):
  x=u(-.31,.31);y=u(-.19,-.109);r=u(.021,.056)
  rock(x,y,r,r*.84,r*u(.47,1.27),moss=False)
 for x,y in [(-.238,-.079),(.202,-.106)]:
  for j in range(6):
   r=u(.018,.044)
   puff((x+u(-.059,.059),y+u(-.043,.043),r*.54),(r,r,r*u(.84,1.6)),spring if j%2 else jade,2)
 save(['rock_peak','rock_moss','rock_ridge','rock_shore'][i],i-1.5,-.47)
s.render.engine='CYCLES';s.cycles.samples=8;s.cycles.use_denoising=True
s.world=bpy.data.worlds.new('Sky');s.world.use_nodes=True
sky=s.world.node_tree.nodes.get('Background')
sky.inputs[0].default_value=(.78,.86,1,1)
sky.inputs[1].default_value=.87
s.view_settings.view_transform='Khronos PBR Neutral'
bpy.ops.object.light_add(type='SUN',location=(2,1,5))
sun=bpy.context.object;sun.data.energy=2.0;sun.data.angle=.22;sun.rotation_euler=(.48,-.6,-.25)
bpy.ops.object.camera_add()
cam=s.camera=bpy.context.object;cam.data.type='ORTHO'
def view(target,offset,width):
 cam.location=V(target)+V(offset);cam.rotation_euler=(-V(offset)).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=width
def render(name):
 s.render.filepath=str(root/(name+'.png'));bpy.ops.render.render(write_still=True)
s.render.resolution_x=1600;s.render.resolution_y=850;s.render.resolution_percentage=100
view((0,0,.22),(0,-6,4.5),4.23)
bpy.ops.mesh.primitive_plane_add(size=200)
floor=bpy.context.object;bg=bpy.data.materials.new('Rice paper');bg.diffuse_color=(*rgb('ede7d5'),1);bg.use_nodes=True
color=bg.node_tree.nodes.get('Principled BSDF').inputs[0]
color.default_value=bg.diffuse_color
floor.data.materials.append(bg)
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  area.spaces.active.region_3d.view_perspective='CAMERA'
  area.spaces.active.shading.color_type='VERTEX'
  area.spaces.active.overlay.show_overlays=False
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Songting_Nature.blend'))
render('catalog')
color.default_value=(*rgb('a4ba70'),1)
for name,loc in [('village_house_1x1',(0,0,0)),('canal_bridge_1x1',(1,0,0)),('canal_straight_1x1',(1,1,0)),('canal_straight_1x1',(1,-1,0)),('tailor_shop_1x1',(-1,0,0))]:
 bpy.ops.import_scene.gltf(filepath=str(src/(name+'.glb')))
 for o in bpy.context.selected_objects:
  if not o.parent:o.location+=V(loc)
for o,(x,y) in zip(objects,[(-.59,-.71),(.28,.73),(1.86,.28),(-1.76,-.23),(-1.26,-.67),(.17,-.74),(1.68,-.53),(.36,-1.03)]):
 o.location=(x,y,0)
view((.09,-.1,.16),(3,-6,5.3),4.82)
s.render.resolution_y=1050
render('village')
for o in objects:
 bpy.ops.import_scene.gltf(filepath=str(out/(o.name+'.glb')))
 copy=bpy.context.selected_objects[0]
 assert len(copy.data.color_attributes)>0
 assert (o.dimensions-copy.dimensions).length<.0001
 print('PASS',o.name)

