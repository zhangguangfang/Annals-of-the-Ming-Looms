from kit import *
from mathutils.bvhtree import BVHTree
from collections import Counter
def report():
    S.frame_set(1)
    results={}
    obs=[o for o in main.all_objects if o.type=='MESH']
    for o in obs:
        me=o.data
        tri=np.empty(len(me.loop_triangles),dtype=np.float32)
        me.loop_triangles.foreach_get('area',tri)
        results[o.name]={'verts':len(me.vertices),'tris':len(tri),'tiny':int((tri<=.00000001).sum())}
    total=sum(x['tris'] for x in results.values())
    tiny=sum(x['tiny'] for x in results.values())
    print('MESH',code,'tri',total,'tiny',tiny,'heavy',sorted([(k,v['tris']) for k,v in results.items()],key=lambda x:-x[1])[:12],flush=True)
    def tree(o,r):
        me=o.data
        return BVHTree.FromPolygons([r@v.co for v in me.vertices],[tuple(t.vertices) for t in me.loop_triangles],all_triangles=True)
    def moving(n,axis,angles):
        if n not in D.objects:return
        ob=D.objects[n]
        geo={o.name:tree(o,o.matrix_world) for o in obs if o!=ob}
        tests=[]
        for a in angles:
            mx=ob.matrix_world@rotate(radians(a),axis).to_4x4()
            t=tree(ob,mx)
            dx={k:len(g.overlap(t)) for k,g in geo.items()}
            for k,count in dx.items():
                if count and k in ['Terraces','Trestles','Flume','Bank'] and a==0:
                    inter=geo[k].overlap(t)
                    pts=np.array([mx@ob.data.loop_triangles[j].center for i,j in inter])
                    print('INTERSECTION extents',k,pts.min(axis=0),pts.max(axis=0),flush=True)
            tests.append({k:v for k,v in dx.items() if v!=0})
        print('INTERSECTION',n,len(angles),'poses',sorted(set().union(*(d.keys() for d in tests))),flush=True)
        results[n]['angles']=angles
        results[n]['intersections']=tests
    # Check the full revolution including all pivots, scoops and spokes.
    # The lantern swings about the rotated cross bar in Blender coordinates.
    angles=list(range(360)) if 'cycle' in opt else (list(range(45 if low else 30)) if 'full' in opt else [0,3.75,7.5,11.25])
    if 'fit' in opt and 'People' in D.objects:
        p=D.objects['People'];ppl=tree(p,p.matrix_world)
        hits={}
        for ob in obs:
            if ob==p:continue
            x=tree(ob,ob.matrix_world).overlap(ppl)
            if x:
                pts=np.array([p.matrix_world@p.data.loop_triangles[j].center for i,j in x])
                from collections import Counter
                top=Counter(tuple(v) for v in np.round(pts,1).tolist()).most_common(6)
                hits[ob.name]=[len(x),[list(i) for i,c in top]]
                pairs=Counter((ob.data.materials[ob.data.loop_triangles[i].material_index]['pigment'],p.data.materials[p.data.loop_triangles[j].material_index]['pigment']) for i,j in x)
                print('CONTACT',ob.name,len(x),pairs.most_common(9),flush=True)
        results['People']['contacts']=hits
    moving('Wheel','X',angles)
    moving('Carp',norm(P(-sin(.537),cos(.537),0)),[i*.25 for i in range(-16,17)])
    (ROOT/'Tests'/(code+('-low' if low else '-near' if game else '-studio')+'.json')).write_text(json.dumps(results,ensure_ascii=False,indent=1),encoding='utf8')

