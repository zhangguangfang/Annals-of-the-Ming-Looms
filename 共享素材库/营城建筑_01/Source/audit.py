"""Offline validation of the delivered meshes and raster assets, no texture edits."""
from pathlib import Path
import json,struct,math,hashlib,sys
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parents[1]
test=root/'Tests'
game=root/'Godot'
plates=root/'Plates'
names=['Baifu','Yunjian','Yudeng']
def read_json(p):
    return json.loads(p.read_text(encoding='utf-8-sig'))
def signature(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
def text(p):
    b=p.read_bytes()
    return b.decode('utf-16' if b.startswith((b'\xff\xfe',b'\xfe\xff')) else 'utf-8-sig',errors='replace')
def glb(p):
    b=p.read_bytes()
    typ,v,size,jlen,kind=struct.unpack_from('<4sIIII',b)
    assert typ==b'glTF' and v==2 and size==len(b) and kind==0x4e4f534a
    j=json.loads(b[20:20+jlen].decode('utf8'))
    binlen,t=struct.unpack_from('<II',b,20+jlen)
    bb=memoryview(b)[28+jlen:]
    assert len(bb)==binlen==j['buffers'][0]['byteLength'] and t==0x004e4942
    assert 'uri' not in j['buffers'][0] and all('uri' not in x for x in j['images'])
    def buffer(i):
        w=j['bufferViews'][i];start=w.get('byteOffset',0)
        end=start+w['byteLength']
        assert start%4==0 and 0<=start<end<=len(bb)
        return bb[start:end]
    arrays=[]
    for a in j['accessors']:
        width={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        dt={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]
        arr=np.frombuffer(buffer(a['bufferView']),dtype=dt).reshape(a['count'],width)
        assert np.isfinite(arr).all()
        if 'min' in a:
            assert np.allclose(a['min'],arr.min(axis=0)) and np.allclose(a['max'],arr.max(axis=0))
        arrays.append(arr)
    for im in j['images']:
        assert im['mimeType']=='image/png'
        assert (root/'Maps'/(im['name']+'.png')).read_bytes()==buffer(im['bufferView'])
    tri,draws,verts,tiny=0,0,0,0
    bounds=[]
    for n in j['nodes']:
        for pm in j['meshes'][n['mesh']]['primitives']:
            a=pm['attributes']; idx=arrays[pm['indices']].reshape(-1,3)
            vertex=arrays[a['POSITION']]
            assert len(vertex)==len(arrays[a['TEXCOORD_0']])==len(arrays[a['TEXCOORD_1']])==len(arrays[a['COLOR_0']])
            assert idx.max()<len(vertex)
            nr=np.linalg.norm(arrays[a['NORMAL']],axis=1)
            assert np.all(np.abs(nr-1)<.001),(p,n['name'],nr.min(),nr.max())
            q=vertex[idx]
            area=np.linalg.norm(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]),axis=1)*.5
            tiny+=int((area<1e-9).sum())
            tri+=len(idx);draws+=1;verts+=len(vertex)
            bounds.append(vertex+n['translation'])
    anim={}
    for clip in j.get('animations',[]):
        sampler=clip['samplers'][0];target=clip['channels'][0]['target']
        tag=j['nodes'][target['node']]['name']
        time=arrays[sampler['input']][:,0];quats=arrays[sampler['output']]
        assert target['path']=='rotation' and time[0]==0 and (np.diff(time)>0).all()
        assert np.all(np.abs(np.linalg.norm(quats,axis=1)-1)<1e-5)
        assert (quats[1:]*quats[:-1]).sum(axis=1).min()>.95
        assert abs(quats[0]@quats[-1])>.99999
        anim[tag]=float(time[-1])
    assert anim==({'Wheel':12} if p.stem.startswith('Baifu') else {'Carp':8} if p.stem.startswith('Yudeng') else {})
    g=read_json(test/(p.stem+'-glb.json'))
    assert [tri,verts,draws]==[g['triangles'],g['vertices'],g['surfaces']] and not tiny,(g['path'],tiny)
    bound=np.vstack(bounds)
    return {'triangles':tri,'vertices':verts,'surfaces':draws,'animation_seconds':anim,'bounds_m':[v.round(4).tolist() for v in [bound.min(axis=0),bound.max(axis=0)]],'sha256':signature(p)}
models=sorted((game/'Fuyue_City'/'Art'/'Model').glob('*.glb'))
assert len(models)==6
meshes={p.name:glb(p) for p in models}
print('GLB_OK',len(meshes),[(n,t['triangles']) for n,t in meshes.items()])
sheets={}
for code in names:
    for typ in ['studio','near','low']:
        report=read_json(test/(code+'-'+typ+'.json'))
        assert max(t.get('tiny',0) for t in report.values())==0,(code,typ)
        if code=='Baifu':
            hits=report['Wheel']['intersections']
            assert len(hits)==360 and all(set(x)<={'PaddleFoam','Irrigation','Splashes'} for x in hits)
        if code=='Yudeng':
            hits=report['Carp']['intersections']
            assert len(hits)==33 and not any(hits)
    assert (plates/(code+'.png')).stat().st_size>1000000
    anchor=read_json(test/(code+'-anchor.json'))
    assert np.allclose(anchor['anchor_px'],[960,1280])
    for when in ['Day','Night']:
        for occ in [True,False]:
            s=code+'-'+when+('' if occ else '-Quiet')
            f=code+('' if (code=='Yudeng')==(when=='Night') else '-'+when)+('' if occ else '-Quiet')
            pair=[]
            for size,path in [(960,game/'Fuyue_City_2D'/'Sprites'/(s+'.png')),(1920,plates/'Isometric'/(f+'.png'))]:
                with Image.open(path) as im:
                    assert im.size==(size,size) and im.mode=='RGBA'
                    alpha=im.getchannel('A')
                    rect=alpha.getbbox()
                    assert rect and min(rect[:2])>1 and max(rect[2:])<size-1,(path,rect)
                    assert alpha.getextrema()==(0,255)
                    pair.append(rect)
            assert np.max(np.abs(np.asarray(pair[1])-np.asarray(pair[0])*2))<8,(f,pair)
            sheets[s]=[f+'.png',pair[1]]
assert len(list((plates/'Isometric').glob('*.png')))==12 and len(sheets)==12
for folder,px,ct in [(plates,2400,3),(plates/'Review',1080,3),(plates/'Previews',256,15),(plates/'Details',1500,6)]:
    files=list(folder.glob('*.png'))
    assert len(files)==ct
    for f in files:
        with Image.open(f) as im:assert im.size==(px,px);im.verify()
for n in ['blender-master.json','blender-library.json']:
    info=read_json(test/n)
    for code in names:
        assert len(info[code]['packed'])==7 and len(info[code]['catalog'])==5
        assert info[code]['triangles']==sum(k['tris'] for k in read_json(test/(code+'-studio.json')).values())
print('IMAGE_OK',len(sheets),'state pairs with transparent margins')
print('BLENDER_OK 3 x 5 assets, 3 x 7 packed images, 360 wheel samples and 33 lamp angles per mesh tier')
result={'meshes':meshes,'sheets':sheets,'studio':read_json(test/'blender-master.json')}
(test/'validated.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf8')

