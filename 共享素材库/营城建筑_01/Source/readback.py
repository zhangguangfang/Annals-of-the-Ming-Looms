"""Inspect the actual Blender files, then append each catalog entry in a clean scene."""
from pathlib import Path
import bpy,sys,json,math
from mathutils import Vector,Matrix
root=Path(__file__).resolve().parents[1]
argv=sys.argv[sys.argv.index('--')+1:]
options={x.partition('=')[0]:x.partition('=')[2] for x in argv}
path=Path(options.get('path',str(root/'Studio')))
dest='library' if 'library' in options else 'master'
results={}
D=bpy.data
need=['Baifu','Yunjian','Yudeng']
cats={ln.partition(':')[0]:ln.split(':')[1] for ln in (path/'blender_assets.cats.txt').read_text(encoding='utf-8-sig').splitlines() if ln.count(':')==2 and not ln.startswith('#')}
files={}
def demand(ok,n):
    if not ok:raise ValueError(str(n))
for n,cn in zip(need,['白浮水车','云笺书院','鱼灯酒楼']):
    fn=path/(('负岳_'+cn if dest=='library' else n)+'.blend')
    files[n]=fn
    bpy.ops.wm.open_mainfile(filepath=str(fn),load_ui=False)
    S=bpy.context.scene
    demand(S.camera and S.render.engine=='CYCLES',n+' camera')
    demand('Ground' in S.objects and not S.objects['Ground'].hide_render,'ground')
    assets=[c for c in D.collections if c.asset_data]
    demand(len(assets)==5,('asset count',len(assets)))
    top=D.collections['负岳_'+cn]
    demand(top.asset_data and top['asset_id']==n and top.asset_data.catalog_id in cats,n)
    imgs=[im for im in D.images if im.source=='FILE']
    demand(len(imgs)>=6 and all(im.packed_file and im.size[0]>=384 and im.filepath.startswith('//') for im in imgs),[(im.name,im.filepath,str(im.packed_file)) for im in imgs])
    demand(not list(D.libraries),'must not be externally linked')
    demand(all(o.type=='MESH' for o in top.all_objects),'rig included')
    demand('People' in top.all_objects,'people missing')
    info={'file':fn.name,'packed':{im.name:list(im.size) for im in imgs},'units':S.unit_settings.system,'meshes':len(top.all_objects),'catalog':{},'triangles':0,'render_triangles':0,'loops':{}}
    dg=bpy.context.evaluated_depsgraph_get()
    for ob in top.all_objects:
        me=ob.data
        demand(len(me.vertices)>0 and me.uv_layers.active is not None,ob.name)
        demand(all(mat and mat.node_tree and len(mat.node_tree.nodes) for mat in me.materials),ob.name+' material')
        demand(all(math.isfinite(x) for v in me.vertices for x in v.co),ob.name+' nan')
        info['triangles']+=len(me.loop_triangles)
        ed=ob.evaluated_get(dg)
        info['render_triangles']+=len(ed.data.loop_triangles)
    for c in assets:
        a=c.asset_data
        demand(c.preview and tuple(c.preview.image_size)==(256,256) and a.description and len(a.tags)>2 and a.catalog_id in cats,'preview or catalog '+c.name)
        demand(all(o.type=='MESH' for o in c.all_objects) and len(c.all_objects)>0,c.name)
        info['catalog'][c.name]=[cats[a.catalog_id],len(c.all_objects)]
    for q,frame,quarter in [('Wheel',289,73),('Carp',193,17)]:
        if q not in D.objects:continue
        o=D.objects[q]
        demand(o.animation_data and o.animation_data.action,q)
        S.frame_set(1)
        p=o.matrix_world.copy()
        S.frame_set(quarter)
        h=o.matrix_world.copy()
        S.frame_set(frame)
        end=o.matrix_world.copy()
        limit=p.to_quaternion().rotation_difference(h.to_quaternion()).angle
        demand(abs(limit-(math.pi/2 if q=='Wheel' else .053))<.002,(q,'range',limit))
        demand((h.translation-p.translation).length<1e-5 and (h.translation-end.translation).length<1e-5,'pivot')
        demand(max(abs(x-y) for a,b in zip(p,end) for x,y in zip(a,b))<.00002,'loop closure')
        info['loops'][q]={'frame_count':frame-1,'peak_test_rad':limit}
    results[n]=info
    print('MASTER_OK',n,len(assets),len(imgs),info['triangles'],info['render_triangles'],flush=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
for n,fn in files.items():
    with D.libraries.load(str(fn),link=False,assets_only=True) as (src,dst):
        dst.collections=[c for c in src.collections if c in results[n]['catalog']]
    demand(len(dst.collections)==5,'Append '+n)
    for collection in dst.collections:
        bpy.context.scene.collection.children.link(collection)
        demand(collection and len(collection.all_objects)>0 and all(ob.type=='MESH' for ob in collection.all_objects),collection)
bpy.context.view_layer.update()
demand(len(bpy.context.scene.collection.children)==15,'15 in clean scene')
demand(not [im for im in D.images if im.source=='FILE' and not im.packed_file],'missing embedded data')
(root/'Tests'/('blender-'+dest+'.json')).write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf8')
print('BLENDER_CITY_OK',len(results),'files',len(bpy.context.scene.collection.children),'appendable groups',flush=True)

