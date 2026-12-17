"""Offline render from the saved master. Output path is always inside the local review pack."""
from pathlib import Path
from mathutils import Vector as V
from math import sin,cos,radians,pi
import bpy,sys,json
from bpy_extras.object_utils import world_to_camera_view
root=Path(__file__).resolve().parents[1]
argv=sys.argv[sys.argv.index('--')+1:]
args={x.partition('=')[0]:x.partition('=')[2] for x in argv}
name=args['name']
bpy.ops.wm.open_mainfile(filepath=str(root/'Studio'/(name+'.blend')),load_ui=False)
S=bpy.context.scene
D=bpy.data
cam=S.camera
S.cycles.device='CPU'
S.render.threads_mode='FIXED'
S.render.threads=8
S.render.resolution_percentage=100
S.cycles.use_adaptive_sampling=True
S.cycles.adaptive_threshold=.012
S.cycles.use_denoising=True
S.render.use_persistent_data=False
S.render.image_settings.file_format='PNG'
S.render.image_settings.color_mode='RGBA'
S.render.image_settings.color_depth='8'
S.render.film_transparent=True
S.frame_set(1)
def render(p,px,spp):
    path=root/(p+'.png')
    path.parent.mkdir(exist_ok=True,parents=True)
    S.render.filepath=str(path)
    S.render.resolution_x=S.render.resolution_y=px
    S.cycles.samples=spp
    print('RENDER',p,px,spp,flush=True)
    bpy.ops.render.render(write_still=True)
    print('WROTE',p,path.stat().st_size,flush=True)
def aim(az,el,scale,pos):
    a,e=radians(az),radians(el)
    u=V((sin(a)*cos(e),-cos(a)*cos(e),sin(e)))
    cam.rotation_euler=(-u).to_track_quat('-Z','Y').to_euler()
    cam.data.ortho_scale=scale
    cam.location=V(pos)+45*u
    bpy.context.view_layer.update()
def hide(tags,off=True):
    for tag in tags:
        if tag in D.objects:D.objects[tag].hide_render=off
if 'main' in args:render('Plates/'+name,int(args.get('px','2400')),int(args.get('spp','64')))
if 'small' in args:render('Plates/Review/'+name,1080,23)
if 'macro' in args:
    hide(['Ground'])
    shots={
        'Baifu':[(59,16,7.2,(3.571,-.994,2.371),'Paddles'),(31,22,5.4,(-2.536,-3.21,1.637),'Channel')],
        'Yunjian':[(17,19,7.76,(.361,.584,2.381),'Class'),(46,18,5.862,(-3.912,-1.541,2.209),'Stacks')],
        'Yudeng':[(36,9,5.423,(2.867,-3.301,5.985),'Carp'),(22,14,8.78,(-.311,-2.125,1.771),'Wine')]}
    for az,el,span,center,suffix in shots[name]:
        aim(az,el,span,center)
        hide(['Ground'],False)
        render('Plates/Details/'+name+'-'+suffix,int(args.get('mpx','1500')),int(args.get('mspp','36')))
if 'iso' in args:
    hide(['Ground'])
    aim(45.,30.,19.2,(0,0,3.2/cos(pi/6)))
    size=int(args.get('ipx','1920'))
    spp=int(args.get('ispp','32'))
    pt=world_to_camera_view(S,cam,V((0,0,0)))
    v=[round(pt.x*size,4),round((1-pt.y)*size,4)]
    assert abs(v[0]-size*.5)<.02 and abs(v[1]-size*2/3)<.02,v
    report={'name':name,'px':size,'angle_degrees':[45,30],'span_m':19.2,'anchor_px':v,'pixels_per_m':size/19.2,'axes':{}}
    for xyz,axis in zip([(1,0,0),(0,1,0),(0,0,1)],['Blender_X','Blender_Y','Blender_Z']):
        pt=world_to_camera_view(S,cam,V(xyz))
        report['axes'][axis]=[round(pt.x*size-v[0],3),round((1-pt.y)*size-v[1],3)]
    print('ANCHOR',report,flush=True)
    (root/'Tests'/(name+'-anchor.json')).write_text(json.dumps(report,indent=2),encoding='utf8')
    render('Plates/Isometric/'+name,size,spp)
    hide(['People','Splashes','Fall','PaddleFoam','Channel','FestivalSilks','Carp'])
    render('Plates/Isometric/'+name+'-Quiet',size,spp)
# Re-render opposite time of day for the reusable 2D pack, preserving a fixed anchor.
def warmth(h):
    return tuple((int(h[i:i+2],16)/255.)**2.2 for i in [0,2,4])
def evening(on):
    bg=next(a for a in S.world.node_tree.nodes if a.type=='BACKGROUND')
    bg.inputs[0].default_value=(*warmth('89b4e9' if on else 'badbfc'),1)
    bg.inputs[1].default_value=.405 if on else .482
    for i,c,p in [('Key','bbdafe' if on else 'ffe0b3',.876 if on else 3.85),('Glaze','90bbf4' if on else 'ffdc9e',1120 if on else 1760),('Silkbox','b7d7f3' if on else 'ffe9c7',193 if on else 570)]:
        D.objects[i].data.color=warmth(c);D.objects[i].data.energy=p
    S.view_settings.exposure=.33 if on else .14
    for o in S.objects:
        if o.type=='LIGHT' and o.name not in ['Key','Glaze','Silkbox']:
            o.data.energy*=1.15 if on else .27
    if on:
        pos={'Baifu':[(-2.19,-.794,2.761,107),(-.479,-1.121,2.586,101),(1.307,.623,2.71,116),(-1.208,-2.98,1.136,41)],'Yunjian':[(-2.121,.748,3.521,212),(3.371,.662,3.524,177),(-3.65,-2.231,2.963,103),(.66,2.148,3.639,81)]}
        for j,(x,y,z,en) in enumerate(pos.get(name,[])):
            ld=D.lights.new('Lamp_'+str(j),'POINT')
            ld.color=warmth('ffae63');ld.energy=en;ld.shadow_soft_size=.569
            lamp=D.objects.new(ld.name,ld);S.collection.objects.link(lamp)
            lamp.location=(x,y,z)
    else:
        for m in D.materials:
            if not m.node_tree or 'radiance' not in m:continue
            pr=next((j for j in m.node_tree.nodes if j.type=='BSDF_PRINCIPLED'),None)
            if pr:pr.inputs['Emission Strength'].default_value*=.425
if 'twilight' in args or 'sprites' in args:
    hide(['Ground'])
    aim(45.,30.,19.2,(0,0,3.2/cos(pi/6)))
    for alt in (False,True):
        if alt:evening(name!='Yudeng')
        night=(name=='Yudeng')!=alt
        daypart='Night' if night else 'Day'
        for quiet in (False,True):
            hide(['People','Splashes','Fall','PaddleFoam','Channel','FestivalSilks','Carp'],quiet)
            state=daypart+('-Quiet' if quiet else '')
            if alt and 'twilight' in args:
                render('Plates/Isometric/'+name+'-'+state,1920,32)
            if 'sprites' in args:
                render('Godot/Fuyue_City_2D/Sprites/'+name+'-'+state,960,28)

