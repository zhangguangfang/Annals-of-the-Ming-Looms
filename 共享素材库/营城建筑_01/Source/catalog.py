"""Asset Browser collections, stand-alone object offsets and true Cycles icons."""
from kit import *
ARCH='30b82c21-1595-42e6-a314-80550f7508d7'
FURN='7765bb7b-431f-4868-a2be-6cbff7141925'
CATALOG='''# This is an Asset Catalog Definition file for Blender.
VERSION 1

8b7f4a10-5c12-4d3e-9a01-100000000001:负岳:负岳
'''+ARCH+':负岳/营城建筑:营城建筑\n'+FURN+':负岳/营城建筑/陈设与构件:陈设与构件\n'
PREV=ROOT/'Plates'/'Previews'
DESC={
'A':'白浮泉畔的灌溉工坊。可动竹筒轮、承槽、赑屃吐水口、稻田、垂柳、工匠与推车。每圈 12 秒，24 帧每秒。',
'B':'天寿山色长卷、讲堂、四席笔砚、藏书廊、铜鹤脊、荷池与师生。人物集合可以单独隐藏。',
'C':'双层临河酒楼，含廊宴、蒸笼、酒器、红绸、人物与鱼灯。吊灯可独立摆动，8 秒三摆。'}
# id, name, objects, camera, elevation, anchor override, text
PROPS={
'A':[
 ('Wheel','白浮·筒车','Wheel Trestles',62,18,None,'竹筒水轮与穿心轴架，保留 12 秒循环。'),
 ('ShouSpout','白浮·赑屃吐水口','ShouSpout',-11,27,'ORIGIN','铜绿兽首和鎏金须角，原点在承槽末端。'),
 ('Bench','白浮·束竹长案','BambooBench',31,29,None,'工坊矮案、竹料与捆扎用的麻绳。'),
 ('Willow','白浮·临水柳','Willow',37,14,'ORIGIN','曲干、软枝、垂叶与根脚，原点在树根。')],
'B':[
 ('Scroll','云笺·天寿山色','CloudScroll',10,7,'ORIGIN','写意设色长卷，独立丝绢画面材质可替换。'),
 ('Stacks','云笺·经籍书架','SutraShelves',68,19,None,'藏书廊中的三架图书、卷宗、函套。'),
 ('Stand','云笺·阅书案','ReadingStand',68,32,None,'小书桌、线装书和系绳卷轴。'),
 ('Pine','云笺·迎客松','WelcomingPine',14,17,'ORIGIN','斜干丛枝迎客松，原点在树根。')],
'C':[
 ('Carp','鱼灯·锦鲤花灯','Carp',38,6,'ORIGIN','提线、灯骨、鳞纹与双尾，悬点为轴，8 秒三摆。'),
 ('Pennant','鱼灯·葫芦酒幌','Pennant',31,11,'ORIGIN','葫芦图案酒幌及挑杆，原点在悬挂处。'),
 ('Kitchen','鱼灯·笼屉明档','Steamer KitchenRoof',51,20,None,'临水侧灶、竹蒸笼、青瓦披檐与酒坛。'),
 ('Counter','鱼灯·柜台与酒坛','WineCounter',36,21,None,'酒楼内外长柜、酒架与陈列酒坛。')]}
def props():
    return PROPS[key]
def bounds(obs):
    a=np.concatenate([np.asarray([o.matrix_world@V(u) for u in o.bound_box]) for o in obs])
    return V(a.min(axis=0)),V(a.max(axis=0))
def icons():
    import studio
    PREV.mkdir(exist_ok=True,parents=True)
    S.render.film_transparent=True
    S.render.resolution_x=S.render.resolution_y=256
    S.cycles.samples=12
    S.cycles.max_bounces=4
    def shoot(n):
        S.render.filepath=str(PREV/(code+'-'+n+'.png'))
        bpy.ops.render.render(write_still=True)
    shoot('Full')
    for stem,title,names,az,el,anchor,note in props():
        obs=[D.objects[x] for x in names.split()]
        for o in main.all_objects:o.hide_render=o not in obs
        studio.camera(radians(az),radians(el),.98,None,obs)
        shoot(stem)
    for o in main.all_objects:o.hide_render=False
def mark(col,title,desc,png,tags,category):
    col.name=title
    col.asset_mark()
    col.asset_data.author='负岳 · 营城'
    col.asset_data.catalog_id=category
    col.asset_data.description=desc
    for tag in ['负岳','营城',label]+tags:col.asset_data.tags.new(tag,skip_if_exists=True)
    path=PREV/(code+'-'+png+'.png')
    assert path.is_file(),path
    with bpy.context.temp_override(id=col):
        bpy.ops.ed.lib_id_load_custom_preview(filepath=str(path))
    assert col.preview and tuple(col.preview.image_size)==(256,256),title
    print('ASSET',title,col.asset_data.catalog_id,flush=True)
def assemble():
    bpy.context.view_layer.update()
    (ROOT/'Studio'/'blender_assets.cats.txt').write_text(CATALOG,encoding='utf8')
    main['asset_id']=code
    main['front']='-Y'
    main['units']='metres'
    main['note']='可直接追加。11 · 营业人物可隐藏；相机、灯光与宣纸背景独立。'
    mark(main,'负岳_'+label,DESC[key],'Full',['建筑','模拟经营','东方幻想','等距'],ARCH)
    summary={'id':code,'title':label,'name':main.name,'objects':len(main.all_objects),'props':[]}
    for stem,title,names,az,el,anchor,note in props():
        obs=[D.objects[n] for n in names.split()]
        lo,hi=bounds(obs)
        p=obs[0].location.copy() if anchor=='ORIGIN' else P((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z)
        group=D.collections.new('负岳_'+title)
        group['source']=label
        group['placement_offset']=p
        # Detached local transforms for direct drag-and-drop. Geometry is
        # shared with the master; animation is independent of the rig.
        for o in obs:
            dup=o.copy()
            dup.name=stem+'__'+o.name
            dup.location-=p
            group.objects.link(dup)
        mark(group,group.name,note,stem,['陈设与构件',title.split('·')[-1]],FURN)
        summary['props'].append({'name':group.name,'src':names,'origin':list(p),'pivot':anchor=='ORIGIN','description':note})
    (ROOT/'Tests'/(code+'-pieces.json')).write_text(json.dumps(summary,ensure_ascii=False,indent=2),encoding='utf8')

