"""Hand built secondary geometry for town zoom. No general decimation.
Keep the hipped silhouettes, operating parts and visual cues at block scale."""
from garden import *
def compactroof(n,p,w,d,h,rise=.5,hip=.57,hooks=True):
    with space(p),part(n+'_RoofDeck',R):
        a=w*.5;b=d*.5;l=a-b*hip
        def pt(x,y):
            z=h*max(0,1-abs(y)/b)**1.6+rise*(abs(x)/a)**5
            return P(x,y,z)
        for s in [-1,1]:
            v=1-hip
            ts=[0,v*.57,v,v+.46*hip,1.]
            for side in [False,True]:
                def q(t,x):
                    c=l+b*max(0,t-v)
                    return P(s*c,x*t*b,h*max(0,1-t)**1.6+rise*(c/a)**5) if side else pt(x*c,s*b*t)
                vv=ts[2:] if side else ts
                grid([[q(t,x) for x in sample(-1,1,10)] for t in vv],'roof2',(s<0)^side)
                for m,dz,bw in [('ridge',-.016,.138),('ochre',-.107,.067)]:
                    path=[q(1,x)+Z*dz for x in sample(-1,1,8)]
                    for a1,b1 in zip(path,path[1:]):beam(a1,b1,.114,bw,m)
                k=round(2*(b if side else a)/.371)
                for j in range(1,k):
                    f=j*2/k-1
                    start=max(v,abs(f)) if side else (0 if abs(a*f)<l else v+(abs(a*f)-l)/b)
                    def run(t):
                        c=l+b*max(0,t-v)
                        return P(s*c,b*f,h*max(0,1-t)**1.6+rise*(c/a)**5) if side else pt(f*a,s*b*t)
                    arr=[]
                    vec=Y if side else X
                    for t in sample(start,1,3):
                        c=run(t)
                        arr.append([c-vec*.077+Z*.012,c+Z*.089,c+vec*.077+Z*.012])
                    grid(arr,'eave',(s<0)^side)
            for j in [-1,1]:
                path=[pt(s*(l+b*(t-v)),j*t*b)+Z*.063 for t in ts[2:]]
                tube(path+[path[-1]+P(.194*s,j*.187,.194)],.134,'ridge',8)
                p1=pt(s*l,0);p2=pt(s*l,j*v*b)
                tri(p1,p2,P(s*l,0,p2.z),'mahogany')
                tube([p1,p2],.111,'ridge',7)
        tube([pt(x,0)+Z*.132 for x in sample(-l,l,8)],.189,'sea',10)
        tube([pt(x,0)+Z*.301 for x in sample(-l,l,6)],.039,'br',8)
        if hooks:
            for s in [-1,1]:
                p=pt(s*l,0)
                tube([p+Z*.084,p+Z*.393+X*.142*s,p+Z*.682-X*.018*s],[.169,.127,.064],'verdi',8)
        return l,pt(l,0).z+.3
def hall(p,w,d,h,count,plain=False):
    with space(p):
        box((0,0,.072),(w+.29,d+.288,.145),'walnut')
        box((0,d/2,h*.5),(w,.171,h),'plaster')
        if not plain:
            for s in [-1,1]:
                box((s*w*.5,0,h*.5),(.116,d,h),'plaster')
                for j in [-1,1]:
                    box((s*(w*.5+.083),j*d*.25,h*.545),(.082,d*.358,h*.403),'warm')
                    for t in [-1,0,1]:box((s*(w*.5+.137),j*d*.25+t*d*.109,h*.542),(.019,.076,h*.411),'red')
        for s in [-1,1]:
            box((0,s*d*.5,h-.272),(w+.414,.232,.493),'jade')
            box((0,s*d*.5,h-.519),(w+.453,.274,.109),'ochre')
            box((s*w*.5,0,h-.281),(.222,d,.46),'mahogany')
            for i in range(count+1):
                if key=='B' and s<0 and i in (1,2):continue
                x=w*(i/count-.5)
                post(x,d*.5*s,.049,h,.155,'red',11)
                box((x,d*.5*s,.189),(.38,.381,.251),'stone')
                box((x,d*.5*s,h-.53),(.46,.443,.21),'mahogany')
            if plain:post(w*.5*s,0,0,h,.143,'red',10)
            if s==1 and key in ['A','B']:
                for j in [-1,1]:
                    for z in [.434,.74]:
                        box((w*.5+.149,j*d*.25,h*z),(.039,d*.375,.074),'mahogany')
def plaza(x,y,z,w,d):
    box((x,y,(z-.518)*.5),(w,d,z+.518),'stone')
    box((x,y,z-.055),(w+.034,d+.034,.117),'pave')
    for i in range(9):
        q=y+(i/9-.444)*d
        box((x,q,z+.005),(w,.024,.007),'paving')
def lamps(p):
    x,y,z=p
    post(x,y,z-.534,.396,.196,'lamp',12)
    post(x,y,z-.237,.267,.066,'bronze',6)
    post(x,y,z-.693,.21,.048,'ribbon',6)
def guards(a,b):
    a,b=V(a),V(b)
    q=max(2,round((a-b).length*1.57))
    for i in range(q+1):
        v=lerp(a,b,i/q)
        box(v+Z*.424,(.098,.098,.83),'mahogany')
    beam(a+Z*.813,b+Z*.813,.094,.105,'red')
    beam(a+Z*.248,b+Z*.248,.073,.108,'ochre')
def rocks(p,r):
    p=V(p)
    stone(p,(r,r*.74,r*.81),'fern')
    stone(p+X*.353,(r*.626,r*.681,r*.73),'sage')
def baifu():
    with part('Terraces',G):
        plaza(-1.703,0,.113,8.112,11.41)
        plaza(5.369,0,.119,.811,11.41)
        box((-1.487,1.64,.336),(6.839,5.33,.48),'pave2')
        stairs(-1.421,-1.054,2.564,.112,.57,3)
    with part('LowHall'):
        hall((-1.485,1.64,.57),5.776,3.93,3.29,3)
        box((.434,-.371,2.182),(1.683,.141,1.93),'warm')
        for j in range(5):box((-.283+j*.369,-.481,2.112),(.067,.08,2.141),'red')
        box((-3.521,-1.127,2.963),(2.601,2.196,.081),'awning',rotate(.25,'X'))
        for x in [-4.682,-2.31]:post(x,-2.19,.114,2.632,.063,'bamboo',9)
        for x in [-3.63,-4.283]:post(x,-1.29,.119,1.369,.309,'cane',14)
        for x in [-2.433,-.51]:lamps((x,-.619,3.19))
    compactroof('PumpHouse',(-1.485,1.64,3.86),7.46,5.543,2.217,.481,.558)
    with part('Irrigation',E):
        box((3.65,0,-.264),(2.641,11.411,.421),'river')
        for i in range(12):box((U(2.366,4.94),U(-5.138,5.144),-.049),(.026,U(.112,.511),.019),'ripple')
    with part('Rice',L):
        box((-4.374,-3.764,.31),(2.598,3.343,.419),'olive')
        for i in range(43):
            p=P(U(-5.482,-3.27),U(-5.206,-2.199),.412)
            for j in range(3):
                t=i+2*j
                leaf(p,P(.263*cos(t),.251*sin(t),U(.23,.514)),.117,choose(['goldrice','rice','wheat','light']),.162)
    hub=P(3.78,-.52,2.01)
    with part('Wheel',W,at=hub):
        with space(hub):
            cyl(-X*1.457,X*1.457,.136,'walnut',16)
            cyl(-X*.538,X*.538,.347,'oak2',16)
            for d in [-1,1]:
                for t in range(16):
                    a=t*pi/8;b=a+pi/8
                    p=P(d*.34,2.051*cos(a),2.051*sin(a));q=P(d*.34,2.051*cos(b),2.051*sin(b))
                    beam(p,q,.232,.149,'wood',X)
                    if t%2==0:beam(P(d*.34,0,0),p,.124,.13,'oak',X)
                    if d==1:
                        with space(O,a,'X'):
                            box((0,2.171,0),(.91,.303,.167),'cane')
                            box((0,1.967,0),(.787,.474,.081),'beam')
    with part('Flume',K):
        for x in [2.723,4.811]:
            for j in [-1,1]:
                p=P(x,-.52+j,.146)
                box(p,(.49,.5,.553),'cliff')
                beam(p,(x,-.52+j*.129,1.787),.226,.226,'wet')
            box((x,-.52,1.736),(.307,.94,.166),'beam')
        pts=list(map(V,[(2.719,.144,3.91),(2.719,-1.784,3.81),(1.031,-3.153,3.08),(-1.418,-3.626,2.12),(-2.843,-3.769,1.641)]))
        for i,p in enumerate(pts):
            if i:beam(pts[i-1],p,.452,.244,'cedar')
            beam((p.x,p.y,-.063),p,.178,.186,'wood')
        tube([pts[-1],pts[-1]+P(-.252,-.417,.29),pts[-1]+P(-.388,-.664,.128)],[.277,.291,.197],'verdi',12)
    with part('Channel',E):
        for a,b in zip(pts,pts[1:]):beam(a+Z*.134,b+Z*.134,.25,.037,'water')
    with part('Fall',E):
        tube([pts[-1]+P(-.385,-.71,.131),(-3.425,-4.661,1.649),(-3.557,-4.77,.464)],.089,'ripple',11)
    with part('Splashes',E):
        for j in range(7):
            stone((U(3.367,4.214),U(-2.019,-1.779),.014),(.093,.133,.16),'foam',5)
    with part('Willow',VINE):
        p=P(1.43,4.68,.121)
        tube([p,p+Z*2.031,p+Z*4.267-X*.431,p+Z*5.694],[.368,.21,.196,.086],'bark',9)
        for i in range(13):
            u=P(cos(2.398*i),sin(2.398*i),0)
            c=p+u*U(.757,1.942)+Z*U(4.523,6.231)
            tube([p+Z*3.719,c],.081,'bark',6)
            for j in range(6):
                a=c+u*U(.071,.517)+P(U(-.47,.61),U(-.489,.421),.116)
                b=a+u*.223-Z*U(1.051,2.486)
                k=U(.071,.128);e=Z.cross(u).normalized()*k
                mid=lerp(a,b,.38)+u*.296
                mid2=lerp(a,b,.689)+u*.167
                strip([a,mid-e,mid2-e*.66,b],[a+e*.28,mid+e,mid2+e*.66,b+e*.12],choose(['fern','liu','leaf','willow']))
                for jj in range(4):
                    q=lerp(mid,mid2,jj/3)
                    leaf(q,e*U(-2.78,2.28)-Z*U(.238,.607),U(.065,.122),choose(['fern','willow','leaf','green']),.106,U(-.82,.82))
    with part('Bank',L):
        for x,y in [(5.293,3.63),(1.588,-4.757),(-2.516,-4.879),(-5.041,3.7)]:rocks((x,y,.122),.522)
        with space((-.733,-4.628,.154),-.241):
            box((0,0,.55),(1.29,.628,.495),'cedar')
            for j in [-1,1]:
                box((.29*j,0,.557),(.072,.647,.529),'rope2')
                cyl((0,.344*j,.317),(0,.466*j,.317),.302,'wet',19)
                beam((-.51,.312*j,.36),(1.186,.312*j,.588),.063,.072,'wood')
def yunjian():
    with part('Flagstones',G):
        plaza(0,0,.053,11.51,11.52)
        box((-1.17,.855,.338),(9.141,9.666,.551),'pave')
        box((.328,3.016,.833),(10.061,4.917,.433),'slab')
        box((-4.22,-1.353,.708),(2.686,4.872,.357),'stone')
        stairs(.314,-3.993,3.475,.047,.614,4,.372)
        stairs(.421,.55,4.569,.595,1.069,3,.297)
        for a,b in [((-5.538,-3.82,.641),(-1.561,-3.82,.641)),((2.174,-3.82,.641),(3.241,-3.82,.641)),((3.241,-3.82,.641),(3.241,.543,.641)),((5.492,-4.363,.554),(5.492,.581,.554)),((3.438,-4.353,.194),(5.49,-4.353,.194)),((5.426,1.12,.284),(5.426,5.274,.284))]:
            beam(V(a)+Z*.217,V(b)+Z*.217,.194,.526,'pave2')
            for i in range(4):box(lerp(a,b,i/3)+Z*.317,(.226,.226,.762),'slab')
    with part('Hall'):
        hall((.442,3.356,1.036),8.72,3.364,3.721,3)
        for s in [-1,1]:
            x=.442+s*3.64
            box((x,1.681,2.573),(1.133,.15,2.788),'canvas')
            for j in [-1,0,1]:box((x+j*.396,1.557,2.521),(.077,.12,2.868),'mahogany')
            lamps((x-s*.567,1.131,3.923))
            post(.442+s*2.866,1.635,1.13,3.432,.134,'mahogany',12)
            box((.442+s*2.866,1.635,1.244),(.362,.352,.272),'granite')
        for i in range(4):
            box((-4.693,-1.215,1.149+i*.448),(.588,3.991,.061),'oak2')
            for j in range(6):
                box((-4.52,-2.796+j*.642,1.348+i*.448),(.251,.454,.315),['book','book2','linen','tan'][(j+i)%4])
        with space((-4.272,-1.245,.889),pi*.5):hall(O,4.046,1.922,2.671,2)
    rr,rh=compactroof('Hall',(.442,3.356,4.757),10.49,5.291,2.512,.583,.57,False)
    with space((-4.272,-1.245,3.56),pi*.5):compactroof('Stacks',O,5.024,2.898,1.179,.283,.476)
    with part('TwinCranes',T):
        for s in [-1,1]:
            p=P(.442+s*rr,3.356,4.757+rh)
            tube([p,p+Z*.443,p+P(.246*s,0,.681),p+P(.251*s,0,1.083),p+P(.62*s,0,1.14)],[.064,.174,.08,.096,.014],'verd',12)
            for d in [-1,1]:tube([p+Z*.466,p+P(-.462*s,d*.22,.6),p+P(-.906*s,d*.361,1.028)],[.124,.136,.027],'verdi',7)
    import yunjian as full
    full.scroll()
    with part('WritingDesks',K):
        table((.39,1.707,1.137),1.73,.68,.761,'mahogany')
        for i in range(2):
            for s in [-1,1]:
                p=P(.245+s*1.277,-.231-i*2.023,.624)
                box(p+Z*.513,(1.669,.773,.127),'wood')
                for j in [-1,1]:box(p+P(.611*j,0,.245),(.124,.567,.49),'beam')
                box(p+Z*.592,(.422,.341,.036),'paper')
                post(p.x,p.y-.761,.625,.122,.341,'rope',16)
    with part('KoiWater',E):
        box((4.424,-1.792,.156),(2.016,5.27,.299),'pool')
        for i in range(10):
            p=P(U(3.735,5.135),U(-4.12,.29),.319)
            post(p.x,p.y,p.z,.019,.199,'leaf',10)
            if i%2==0:oval(p+Z*.088,(.136,.14,.129),'pink',8,4)
    with part('WelcomingPine',VINE):
        p=P(-5.219,3.582,.617)
        tube([p,p+P(-.93,0,3.821),p+P(-1.56,0,5.281),p+P(-.569,0,6.569)],[.337,.244,.156,.061],'bark',14)
        for i in range(14):
            c=p+P(U(-2.729,.628),U(-1.44,1.48),U(4.465,6.488))
            tube([p+P(-1.107,0,3.94),c],.073,'bark',6)
            stone(c,(.887,.621,.307),choose(['pine','pine2','pine3']),6)
            for i in range(9):
                t=2.409*i;u=P(cos(t),sin(t),0)
                leaf(c+Z*.147+u*.292,u*U(.34,.759)+Z*U(.013,.298),U(.155,.319),choose(['pine2','fern','pine3']),.119,U(-.78,.76))
    with part('PurpleRain',VINE):
        for j in range(21):
            p=P(-2.834,U(-3.686,.49),3.606) if j%2 else P(U(-5.23,-3.042),-3.741,3.926)
            stone(p,(.329,.349,.197),'fern',5)
            tube([p,p-Z*U(.437,1.132)],[.167,.025],choose(['lilac','violet','mauve']),8)
    with part('ScholarRocks',L):
        for p in [(2.766,-3.367,.651),(-2.651,-3.32,.653),(-2.637,.819,1.058),(4.397,.48,.529)]:rocks(p,.546)
def yudeng():
    from lantern import hook,ang
    x=-1.089;y=.691
    with part('Quayside',G):
        plaza(-.562,0,.076,10.224,11.301)
        box((x,y,.313),(7.65,6.995,.441),'stone')
        stairs(-1.067,-2.808,6.18,.079,.536,3,.362)
        box((4.56,0,-.114),(.266,11.29,.506),'granite')
        box((3.444,1.314,.174),(1.935,5.818,.277),'stone')
    with part('Reflections',E):
        box((5.161,0,-.297),(1.392,11.287,.413),'jadepool')
    with part('Lofts'):
        hall((x,y,.536),6.465,5.975,3.132,3,True)
        hall((x,y,4.079),6.465,5.975,3.392,3,True)
        box((x,y,3.901),(7.43,6.871,.371),'mahogany')
        for u in [.63,4.154]:
            box((x,1.731,u+1.313),(6.372,.117,2.497),'inner')
            box((-3.642,y,u+1.313),(.116,5.816,2.495),'pane')
            for j in range(7):
                box((-3.89+j*.932,1.66,u+1.343),(.087,.113,2.673),'walnut')
        for az,w,d in [(0,6.465,5.975),(pi,6.465,5.975),(pi/2,5.975,6.465),(-pi/2,5.975,6.465)]:
            with space((x,y,0),az):
                a=P(-w*.5-.299,-d*.5-.281,4.081);b=P(w*.5+.299,-d*.5-.281,4.081)
                guards(a,b)
                m=round(w/.339)
                for i in range(m):
                    def pt(t,z):
                        return P((w+.642+1.235*z)*(t/m-.5),-d*.5-.329-z*.675,3.946-z*.51)
                    quad(pt(i,0),pt(i+1,0),pt(i+1,1),pt(i,1),'slate')
                    tube([pt(i,0),pt(i,1)],.072,'seam',8)
                beam(pt(0,1),pt(m,1),.135,.126,'jade')
        box((.937,-2.323,1.018),(2.017,.624,.79),'red')
        box((.937,-2.323,1.403),(2.103,.697,.138),'wood')
        for y0 in [-1.458,1.061,3.681]:post(4.221,y0,.282,2.372,.121,'red',9)
        box((3.503,.93,3.154),(2.361,6.144,.168),'roof2',rotate(.359,'Y'))
        box((3.539,-.466,.675),(1.612,1.49,.797),'stone')
        for i in range(4):post(3.566,-.522,1.119+.166*i,.156,.514,'bamboo',12)
        box((4.224,2.167,1.621),(.149,2.513,1.204),'inner')
        box((-4.872,-3.624,2.47),(.962,.1,1.117),'redcloth')
        box((-4.872,-3.691,2.47),(.742,.051,.917),'linen')
        for z,r in [(2.326,.21),(2.576,.149)]:
            cyl((-4.87,-3.719,z),(-4.87,-3.764,z),r,'red',17)
        beam((-5.463,-3.603,3.107),(-4.32,-3.603,3.107),.094,.091,'wood')
        beam((-4.32,-3.603,3.107),(-4.32,-2.223,3.107),.094,.091,'wood')
    compactroof('Loft',(x,y,7.473),9.095,8.36,2.697,.737,.574)
    with part('LanternRow',E):
        for angle,w,d in [(0,6.465,5.975),(pi*.5,5.975,6.465),(pi,6.465,5.975),(-pi*.5,5.975,6.465)]:
            with space((x,y,0),angle):
                for i in range(5):
                    if angle==pi*.5 and i==0:continue
                    lamps(((i/5-.5)*w,-d*.5-.429,7.05))
                    if angle==0 and i%2==0:lamps(((i/5-.5)*w,-d*.5-.66,3.334))
    with part('Carp',W,at=hook):
        with space(hook,ang):
            tube([O,(0,0,-.657)],.023,'br',6)
            sw['carpgold']=(rgb('ff6313'),'silk',0,1.31)
            oval((-.257,0,-1.017),(1.223,.396,.61),'carpgold',24,14)
            for j in [1,-1]:
                p=P(.713,0,-1.106)
                q=P(1.994,.063*j,-1+j*.617)
                tube([p,P(1.397,.033*j,-1+j*.279),q],[.166,.272,.026],'carpgold',9)
                knot((-1.019,j*.297,-.897),.117,'black')
                ring((-1.021,.316*j,-.897),Y,.138,.027,'pearl',16)
            for i in range(4):
                c=P(-.612+i*.286,0,-1.016)
                a=1-abs(i-1.3)*.066
                tube([c+P(0,.398*cos(h)*a,.626*sin(h)*a) for h in sample(0,pi2,18)],.018,'lightgold',5)
            for s in [-1,1]:
                tube([(.051,.363*s,-1.123),(.562,.463*s,-1.493),(.841,.365*s,-1.511)],[.076,.124,.016],'fire',8)
                for yoff in [-.03,.03]:
                    tube([(-.839,.308*s,-1.114+yoff),(-.537,.438*s,-.954+yoff),(-.144,.443*s,-.942+yoff)],.021,'lightgold',5)
            tube([(-.736,0,-.639),(-.071,0,-.195),(.541,0,-.531)],[.097,.154,.043],'fire',8)
            post(-.443,0,-1.982,.421,.05,'flag',10)
    with part('FestivalSilks',K):
        for az,w,d in [(0,6.465,5.975),(pi/2,5.975,6.465)]:
            with space((x,y,0),az):
                for j in range(3):
                    if (az==0 and j==2) or (az>0 and j==0):continue
                    for z in [4.921,6.967]:
                        path=[P(w*((j+t)/3-.5),-d*.5-.432,z-.383*sin(pi*t)) for t in sample(0,1,7)]
                        tube(path,.114,'flag',7)
    with part('Banquet',K):
        for z in [.631,4.14]:
            for u in [-3.148,-1.063,.973]:
                if u>0 and z<1:continue
                post(u,-1.238,z,.816,.147,'walnut',9)
                post(u,-1.238,z+.766,.119,.723,'wood',17)
                post(u,-1.238,z+.894,.066,.251,'bone',13)
        box((1.313,-4.041,.281),(1.935,.814,.284),'oak2')
        for i in range(4):
            post(.576+.491*i,-4.069,.412,.426,.225,'jar',15)
            post(.576+.491*i,-4.069,.851,.116,.127,'ribbon',14)
        for i in range(3):
            post(.852+.483*i,-4.059,.941,.414,.211,'pottery',15)
            post(.852+.483*i,-4.059,1.357,.099,.129,'ribbon',14)
    with part('RearGarden',L):
        for v in [-3.1,.86,3.157]:
            rocks((-5.016,v,.08),.611)
        for i in range(7):
            q=P(-5.014,1.216+.442*i,.08);h=U(3.64,5.66)
            tube([q,q+Z*h],.062,'olive',7)
            for j in range(5):
                leaf(q+Z*h*(.314+j*.132),P(U(-.56,.46),U(-.466,.481),.58),.179,'pine2',.162)
def build():
    {'A':baifu,'B':yunjian,'C':yudeng}[key]()

