from kit import *
def lamp(name,loc,target,col,power,size,kind='AREA',use=rig):
    d=D.lights.new(name,kind)
    d.color=rgb(col)
    d.energy=power
    if kind=='SUN':d.angle=size
    elif kind=='AREA':d.shape='DISK';d.size=size
    else:d.shadow_soft_size=size
    ob=D.objects.new(name,d)
    use.objects.link(ob)
    ob.location=loc
    ob.rotation_euler=(V(target)-V(loc)).to_track_quat('-Z','Y').to_euler()
    return ob
def camera(az,el,zoom=1,target=None,objects=None):
    cam=D.cameras.new('ArchCamera')
    cam.type='ORTHO'
    ob=D.objects.new('Review',cam)
    rig.objects.link(ob); S.camera=ob
    vector=P(sin(az)*cos(el),-cos(az)*cos(el),sin(el))
    ob.rotation_euler=(-vector).to_track_quat('-Z','Y').to_euler()
    r=ob.rotation_euler.to_matrix()
    pts=[]
    bpy.context.view_layer.update()
    for o in (main.all_objects if objects is None else objects):
        if o.type!='MESH':continue
        vs=np.empty(len(o.data.vertices)*3,dtype='f')
        o.data.vertices.foreach_get('co',vs)
        pts.append(vs.reshape((-1,3))@np.array(o.matrix_world.to_3x3()).T + np.array(o.matrix_world.translation))
    t=np.concatenate(pts)@np.array(r)
    mins=t.min(axis=0);maxs=t.max(axis=0)
    size=(maxs-mins)
    center=r@V((mins+maxs)*.5)
    if target is not None:center=V(target)
    cam.ortho_scale=max(size[0],size[1])*(1.115 if 'iso' not in opt else 1.038)/zoom
    ob.location=center+vector*45
    for screen in D.screens:
        for a in screen.areas:
            if a.type=='VIEW_3D':
                sp=a.spaces.active
                sp.clip_end=400;sp.clip_start=.05
                sp.region_3d.view_location=center
                sp.region_3d.view_rotation=ob.rotation_euler.to_quaternion()
                sp.region_3d.view_distance=cam.ortho_scale*.84
                sp.region_3d.view_perspective='CAMERA'
                sp.region_3d.view_camera_zoom=5.
                sp.shading.type='SOLID'
                sp.shading.show_object_outline=False
                sp.overlay.show_overlays=False
                sp.shading.color_type='MATERIAL'
                sp.shading.show_cavity=True
    return ob
def mood():
    night=opt.get('time','night' if key=='C' else 'day')=='night'
    S.world=D.worlds.new('雨霁' if night else '苍山')
    w=S.world
    w.use_nodes=True
    bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs[0].default_value=(*rgb('9abce4' if night else 'badbfc'),1)
    bg.inputs[1].default_value=.38 if night else .482
    lamp('Key',(-7,-5,11),(0,0,0),'c2dbff' if night else 'ffe0b3',.928 if night else 3.85,.162 if night else .118,'SUN')
    lamp('Glaze',(4,8,12),(0,0,1),'9bc8ff' if night else 'ffdc9e',1070 if night else 1760,7)
    lamp('Silkbox',(8,-10,7),(0,0,2),'ffc69a' if night else 'ffe9c7',310 if night else 570,9)
    if key=='A':
        lamp('Hearth',(-1.763,.872,2.45),(-1,0,2),'ffae51',57,.64,'POINT')
    if key=='B':
        lamp('Sutra',(-2.547,-2.523,2.756),(-4.71,-1.883,1.763),'ffd9aa',62,.834,'POINT')
        lamp('Silk',(.47,1.206,3.171),(.42,2.98,2.87),'ffead1',66,3.29)
    if key=='C':
        for i,(x,y,z,pw) in enumerate([(-2.154,-1.654,2.661,179),(.863,-1.687,2.677,128),(-3.111,-.688,6.371,157),(-.919,-1.35,6.267,157),(1.186,-.879,6.354,123),(1.187,1.161,6.205,105),(3.71,-1.953,1.976,75),(2.706,-3.854,5.684,64)]):
            lamp('Amber_'+str(i),(x,y,z),(0,0,0),'ffa358',pw*.853,.502,'POINT')
        lamp('Quay',(-2.34,-3.491,2.711),(-1,-4,0),'ff9531',99,2.256)
        lamp('Rim',(-2,6,11),(0,0,6),'aebdfc',1380,6.4)
        lamp('Silk trim',(-.88,-6.42,5.826),(-1,-1.9,4.916),'ffb677',113,4.154)
        lamp('Reflections',(5.974,-2.34,4.606),(1,0,3),'ffd3a1',71,3.572)
        lamp('Warm spill',(-1.83,-3.528,2.551),(-1.86,-4.518,.098),'ff9d47',98,1.746)
        lamp('Wine jars',(1.32,-3.511,2.17),(1.63,-4.342,.121),'ffad56',68,1.621)
        lamp('River light',(4.746,-.617,2.321),(5.21,-1.148,-.11),'ffb569',44,1.314)
    S.render.engine='CYCLES'
    S.cycles.device='CPU'
    S.render.threads_mode='FIXED';S.render.threads=8
    S.cycles.samples=int(opt.get('spp','24'))
    S.cycles.use_denoising=True
    S.cycles.max_bounces=6
    S.cycles.diffuse_bounces=3
    S.cycles.glossy_bounces=3
    S.cycles.transmission_bounces=4
    S.cycles.sample_clamp_indirect=4
    S.render.film_transparent=True
    S.render.image_settings.file_format='PNG'
    S.render.image_settings.color_mode='RGBA'
    S.render.image_settings.color_depth='8'
    S.render.resolution_x=S.render.resolution_y=int(opt.get('px','640'))
    S.render.resolution_percentage=100
    S.view_settings.view_transform='AgX'
    S.view_settings.look='AgX - Medium High Contrast'
    S.view_settings.exposure=.35 if night else .14
    S.render.use_file_extension=True
    S.render.filepath='//../Plates/'+code+'.png'
def backdrop():
    # True light-receiving floor, kept outside the draggable asset.
    me=D.meshes.new('Ground')
    me.from_pydata([(-180,-180,-.545),(180,-180,-.545),(180,180,-.545),(-180,180,-.545)],[],[(0,1,2,3)])
    ob=D.objects.new('Ground',me);rig.objects.link(ob)
    ob.display_type='WIRE'
    ob.hide_select=True
    ob.visible_glossy=False
    ob.visible_transmission=False
    mat=D.materials.new('Rain paper')
    mat.use_nodes=True
    pr=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    pr.inputs['Base Color'].default_value=(*rgb('708399' if opt.get('time','night' if key=='C' else 'day')=='night' else 'e6d7b9'),1)
    pr.inputs['Roughness'].default_value=1
    me.materials.append(mat)
    if 'plain' not in opt:
        from paper import paper
        paper(ob,pr,mat,opt.get('time','night' if key=='C' else 'day')=='night')
def save(name):
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'Studio'/(name+'.blend')),compress=True,relative_remap=False)
def pose():
    if key=='A':
        rotor=D.objects['Wheel']
        for i in range(49):
            rotor.rotation_euler.x=-pi2*i/48
            rotor.keyframe_insert(data_path='rotation_euler',index=0,frame=1+6*i)
        rotor.animation_data.action.name='白浮水车 · 12 秒一周'
    elif key=='C':
        rotor=D.objects['Carp']
        rotor.rotation_mode='QUATERNION'
        for i in range(49):
            rotor.rotation_quaternion=Quaternion(norm(P(-sin(.537),cos(.537),0)),.053*sin(pi2*i/48))
            rotor.keyframe_insert(data_path='rotation_quaternion',frame=1+i*4/3)
        rotor.animation_data.action.name='鱼灯 · 8 秒三摆'
        S.frame_end=192
    if key in ('A','C'):
        for layer in rotor.animation_data.action.layers:
            for st in layer.strips:
                for b in st.channelbags:
                    for f in b.fcurves:
                        for k in f.keyframe_points:k.interpolation='LINEAR'
                        f.modifiers.new('CYCLES')
    S.frame_set(1)
def stage():
    mood()
    iso='iso' in opt
    view={'A':(36,22),'B':(23,23),'C':(35,18)}[key]
    az,el=(45,30) if iso else view
    a=radians(float(opt.get('az',az)));e=radians(float(opt.get('el',el)))
    camera(a,e,float(opt.get('zoom',1)),tuple(map(float,opt['look'].split(','))) if 'look' in opt else None)
    pose()
    if 'icons' in opt:
        import catalog
        catalog.icons()
        return
    if not iso and 'clear' not in opt:backdrop()
    if 'save' in opt:
        if 'catalog' in opt:
            import catalog
            catalog.assemble()
        if 'Ground' in D.objects:D.objects['Ground'].hide_set(True)
        for ob in rig.objects:
            if ob.type=='LIGHT':ob.hide_set(True)
        save(code)
    if 'render' in opt:
        S.frame_set(int(opt.get('frame',1)))
        S.render.filepath=str(ROOT/(opt['render']+'.png'))
        bpy.ops.render.render(write_still=True)

