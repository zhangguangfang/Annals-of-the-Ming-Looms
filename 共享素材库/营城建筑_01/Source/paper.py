"""Camera projection on the studio's shadow-receiving floor.
The painting is not part of the building mesh or its transparent sprites."""
from kit import *
def paper(ob,pr,mat,night):
    N=mat.node_tree.nodes
    link=mat.node_tree.links.new
    def node(name,x,y,label=None):
        n=N.new('ShaderNode'+name)
        n.location=(x,y)
        if label:n.label=label
        return n
    def plug(sock,v):
        if hasattr(v,'is_output'):link(v,sock)
        else:sock.default_value=v
    def math2(kind,a,b,x,y):
        o=node('Math',x,y)
        o.operation=kind;plug(o.inputs[0],a);plug(o.inputs[1],b)
        return o.outputs[0]
    def vmul(kind,a,b,x,y):
        o=node('VectorMath',x,y)
        o.operation=kind;plug(o.inputs[0],a);plug(o.inputs[1],b)
        return o.outputs[0]
    def mixcol(kind,a,b,f,x,y):
        o=node('MixRGB',x,y)
        o.blend_type=kind
        plug(o.inputs[0],f);plug(o.inputs[1],a);plug(o.inputs[2],b)
        return o.outputs[0]
    def band(sig,start,end,low,high,x,y):
        n=node('MapRange',x,y)
        n.clamp=True;n.interpolation_type='SMOOTHSTEP'
        link(sig,n.inputs[0])
        for s,v in zip(list(n.inputs)[1:5],[start,end,low,high]):s.default_value=v
        return n.outputs[0]
    if 'scroll' not in tiled:
        im=D.images.load(str(ROOT/'Maps'/'scroll.png'))
        im.pack();im.filepath='//../Maps/scroll.png'
        tiled['scroll']=im
    im=tiled['scroll']
    pr.location=(1342,360)
    next(n for n in N if n.type=='OUTPUT_MATERIAL').location=(1680,370)
    tc=node('TexCoord',-1600,500)
    q=tc.outputs['Window']
    sep=node('SeparateXYZ',-1100,620)
    link(q,sep.inputs[0])
    # The panorama spans the rear of the cyclorama. Its lower edge fades into
    # the mottled mulberry paper and contact shadows remain physical.
    xf=-.938 if key=='A' else .946
    off=.984 if key=='A' else .027
    st=vmul('MULTIPLY',q,(xf,2.304,1),-1310,221)
    st=vmul('ADD',st,(off,-1.388,0),-1094,239)
    tex=node('TexImage',-826,244,'天寿 · 远山')
    tex.image=im;tex.extension='EXTEND'
    link(st,tex.inputs[0])
    n=node('TexNoise',-1300,1105,'宣纸 · 纤维')
    n.inputs['Scale'].default_value=712.
    n.inputs['Detail'].default_value=2.
    link(q,n.inputs['Vector'])
    haze=node('TexNoise',-1352,-389,'洇墨')
    haze.inputs['Scale'].default_value=6.21
    haze.inputs['Detail'].default_value=8.7
    haze.inputs['Roughness'].default_value=.78
    link(q,haze.inputs['Vector'])
    h=math2('MULTIPLY',haze.outputs[0],.219,-875,-283)
    y=math2('ADD',sep.outputs['Y'],h,-605,751)
    f=band(y,.757,1.016,0,.643 if night else .667,-392,715)
    if night:
        ground=(*rgb('74879f'),1)
        paint=mixcol('MULTIPLY',tex.outputs[0],(.401,.531,.897,1),.944,-260,344)
        wash=(*rgb('acb1bc'),1)
    else:
        ground=(*rgb('ebdcc4'),1)
        paint=mixcol('MULTIPLY',tex.outputs[0],(.864,1.02,1.327,1),.934,-260,344)
        wash=(*rgb('d3b788'),1)
    base=mixcol('MIX',ground,paint,f,60,516)
    d=band(haze.outputs[0],.32,.668,.021,.183,-465,-367)
    hue=mixcol('MIX',base,wash,d,365,333)
    g=band(n.outputs[0],.216,.731,.764,1.223,-283,1082)
    result=mixcol('MULTIPLY',hue,g,.427,623,540)
    link(result,pr.inputs['Base Color'])
    pr.inputs['Specular IOR Level'].default_value=.077
    ob['note']='摄影棚专用投影，拖入建筑集合时不携带此平面。'

