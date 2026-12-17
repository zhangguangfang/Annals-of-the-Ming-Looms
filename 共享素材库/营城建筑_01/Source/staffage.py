"""Optional occupied-state layer. Original clothed adult figures in metres.
All positions are tied to furniture and the ground. Negative local Y is forward.
"""
from garden import *
pal('silk','staffblue:37485b slateblue:4b5f70 lead:617178 rivercoat:455f65 teacoat:863828 pepper:ad6640 quiet:827262 cloak:929fa3 ivory:f2d7ac oatmeal:c1a880 sandal:282427 band:344050 belt:68513c folds:33434f carmine:963e2a dress:ba6853 plumcoat:6b4753 sisu:ddd2ad dye:253744 sootcloth:25242b')
pal('silk','skin:d89b74 skin2:b97951 warmface:e6af85 blackhair:201e20 shadehair:312723 lip:9b4a34')
def fabric(levels,m,pleat=.018,n=22):
    """Drapery sweep in body space, each ring specified independently."""
    if game:n=10
    verts=[];faces=[];sm=[]
    for i,(z,cx,cy,rx,ry,amp) in enumerate(levels):
        for j in range(n):
            a=j*pi2/n
            w=pleat*amp*(cos(a*7+.29)+.4*sin(a*4-.31))
            verts.append(P(cx+cos(a)*(rx+w),cy+sin(a)*(ry+w),z+amp*.009*sin(3*a+.28)))
            if i:
                k=(i-1)*n+j;l=(i-1)*n+(j+1)%n
                faces.append((k,l,l+n,k+n));sm.append(True)
    faces.extend([tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))])
    fc(verts,faces,m,sm+[False,False])
def face(pos,cap,skin,tilt=.0,turn=.0):
    with space(pos,rot=rotate(turn)@rotate(tilt,'X')):
        fabric([(-.112,0,-.042,.045,.043,0),(-.043,0,-.011,.086,.087,0),(.011,0,-.004,.092,.095,0),(.084,0,.0,.081,.082,0),(.116,0,.015,.036,.042,0)],skin,0,16)
        oval((0,.027,.045),(.104,.101,.103),'blackhair',14,8)
        oval((0,-.016,.084),(.096,.082,.055),'shadehair',14,8)
        if not game:
            oval((0,-.096,-.029),(.017,.014,.025),skin,9,5)
            tube([(-.02,-.091,-.066),(0,-.093,-.068),(.02,-.091,-.066)],.0038,'lip',5)
            for s in [-1,1]:
                oval((.085*s,.003,-.022),(.019,.014,.028),skin,8,6)
                tube([(.013*s,-.097,-.008),(.04*s,-.09,-.013),(.059*s,-.083,-.009)],.004,'sootcloth',5)
                tube([(.017*s,-.098,.017),(.044*s,-.091,.022),(.065*s,-.077,.016)],.005,'shadehair',5)
                oval((s*.083,.004,.019),(.021,.047,.072),'shadehair')
        if cap=='hat':
            lathe((0,.002,.073),[(0,.318),(.019,.308),(.161,.062),(.177,.034)],'straw',20)
            if not game:
                for i in range(8):ring((0,.002,.09+i*.017),Z,.31-i*.0288,.005,'cane',24,4)
                for s in [-1,1]:tube([(.116*s,0,.104),(.081*s,-.035,-.065),(0,-.021,-.143)],.006,'belt',5)
        elif cap in ('bun','pin','sage'):
            p=P(0,.047,.148)
            oval(p,(.069,.066,.07),'shadehair',11,6)
            post(0,.044,.12,.026,.066,'jade' if cap=='pin' else 'dye',11)
            if cap=='sage':
                post(0,.025,.123,.087,.073,'sootcloth',10,.065)
                tube([(0,-.082,-.076),(0,-.071,-.131),(.008,-.067,-.241)],[.046,.042,.009],'quiet',10)
            if cap=='pin':
                cyl((-.119,.057,.156),(.131,.032,.174),.007,'gilt',7)
                knot((-.123,.057,.156),.021,'jade')
                oval((0,.084,.056),(.114,.063,.088),'blackhair')
        else:
            post(0,.008,.059,.076,.112,'dye',14,.098)
            oval((0,.043,.148),(.062,.051,.053),'blackhair')
            tube([(0,.093,.076),(.039,.157,.035),(.066,.171,-.123)],[.028,.022,.012],'staffblue',6)
def body(role,shirt,cuff,cap,skin):
    # Origin at the pelvis. Robe crosses from the left collar to the right.
    lean={'writer':.108,'host':.045,'elder':.019,'porter':.08,'visitor':.011,'guest':.058,'keeper':.116}.get(role,.022)
    fabric([(-.129,0,.009,.192,.135,.62),(.089,0,0,.149,.107,.29),(.251,0,-.35*lean,.173,.118,.28),(.419,0,-.82*lean,.208,.138,.14),(.489,0,-lean,.184,.105,.01),(.531,0,-lean,.08,.086,.0)],shirt)
    post(0,-lean,.472,.123,.067,skin,10,.056)
    for s in [-1,1]:
        path=[P(.083*s,-lean+.023,.517),P(.109*s,-lean-.059,.486),P(.067*s,-lean*.936-.128,.405),P(-.037*s,-lean*.61-.136,.307),P(-.131*s,-.41*lean-.082,.165)]
        tube(path,.023,cuff,8)
        if not game:tube([c+P(.018*s,-.005,.006) for c in path],.008,'ivory',6)
    fabric([(.069,0,0,.165,.119,.0),(.136,0,-.009,.159,.117,0)],'belt' if cap!='pin' else 'redcloth',0,18)
    if not game:
        knot((.113,-.087,.11),.032,'bronze')
        for i in [-1,1]:tube([(.115,-.091,.11),(.133,-.118,.021),(.134+.022*i,-.16,-.126)],[.011,.016,.014],cuff,5)
    face((0,-lean-.01,.662),cap,skin,.268 if role in ['keeper','writer','host'] else .059,{'guest':.199,'visitor':.314,'elder':-.148,'writer':-.082}.get(role,.0))
    hands=[]
    for s in [-1,1]:
        sh=P(.166*s,-lean*.812,.414)
        el=P(.238*s,-.161,.197)
        wrist=P(.139*s,-.306,.151)
        if role=='writer':
            el=P(.234*s,-.207,.384)
            wrist=P(.103*s,-.471 if s==1 else -.452,.487 if s==1 else .436)
        if role=='elder':
            el=P(.274*s,-.076,.28)
            wrist=P(.506,-.198,.49) if s==1 else P(-.046,-.303,.241)
        if role=='guest':
            el=P(.244*s,-.069,.451)
            wrist=P(.137*s,-.289,.548 if s<0 else .554)
        if role=='host':
            el=P(.21*s,-.181,.229)
            wrist=P(.123*s,-.371,.188 if s<0 else .21)
        if role=='porter':
            el=P(.267*s,-.127,.122)
            wrist=P(.172*s,-.18,.341)
        if role=='keeper':
            el=P(.248*s,-.211,.192)
            wrist=P(.173*s,-.482,.061)
        if role=='visitor':
            el=P(.238*s,-.037,.168)
            wrist=P(.071*s,-.252,.22)
        u=norm(wrist-el)
        mid=lerp(sh,el,.4)
        vol=1.266 if role in ('elder','visitor') else .829 if role in ('guest','writer','keeper') else 1.
        tube([sh,mid,el,lerp(el,wrist,.62),wrist],[.082,.092*vol,.118*vol,.098*vol,.082*vol],shirt,11)
        tube([wrist-u*.061,wrist-u*.011],[.088*vol,.086*vol],cuff,10)
        tube([wrist-u*.01,wrist+u*.009],.067,'ivory',9)
        hp=wrist+u*.048
        oval(hp,(.043,.049,.036),skin,9,5)
        hands.append(hp)
    if role=='writer':
        p=hands[-1]
        cyl(p+P(-.042,-.063,-.134),p+P(.066,.068,.218),.009,'cane',7)
        tube([p+P(-.042,-.063,-.132),p+P(-.046,-.068,-.161)],[.011,.002],'inkstone',6)
    if role=='elder':
        p=hands[1];tube([p,p+P(.538,.146,.432)],[.014,.008],'oak',8)
        p=hands[0];cyl(p-X*.148,p+X*.15,.041,'linen',10)
    if role in ['guest','host']:
        p=hands[0];lathe(p+Z*.01,[(0,.041),(.068,.047),(.084,.062)],'bone',10)
    if role=='porter':
        for i in [-1,1]:
            tube([(.213*i,.17,.376),(.14*i,.033,.509),(.151*i,-.123,.392),(.198*i,-.145,.252),(.161*i,.129,.021)],.018,'rope',7)
        lathe((0,.246,-.14),[(0,.171),(.376,.214),(.469,.24)],'cane',14)
        for i in range(4 if game else 13):
            t=i/(3 if game else 12)
            ring((0,.246,-.141+t*.472),Z,.17+t*.068,.011,'rope',14,5)
        for i in range(7):
            a=i*2.415
            q=P(.131*cos(a),.251+.122*sin(a),.303)
            oval(q,(.071,.062,.096),'olive' if i%2 else 'goldrice',8,4)
def standing(p,angle,role,robe,cap='wrap',trim='ivory',skin='skin',h=.916):
    with space(p,angle):
        for j in [-1,1]:
            q=P(.111*j,.078*j,.065)
            oval(q-P(0,.048,0),(.073,.149,.056),'sandal',10,5)
            tube([q,q+P(-.029*j,0,.303),P(.085*j,.02,h)],[.064,.107,.093],'sootcloth',9)
            if not game:
                for i in range(3):post(q.x,q.y,.139+i*.041,.012,.084,'quiet',8)
        z=.127 if role in ['elder','visitor'] else .394
        fabric([(z,.0,.017,.265,.242,1.),(z+.08,0,.032,.249,.224,.92),(.598,0,.012,.207,.167,.628),(h-.055,0,.0,.187,.137,.32),(h+.104,0,.0,.154,.11,.14)],robe,.021)
        with space(Z*h):body(role,robe,trim,cap,skin)
def seated(p,angle,role,robe,cap='bun',trim='lead'):
    with space(p,angle):
        if role=='writer':
            fabric([(.018,0,-.061,.252,.234,.77),(.069,0,-.103,.304,.234,1.),(.136,0,-.127,.287,.218,.83),(.209,0,-.019,.178,.165,.24)],robe)
            for s in [-1,1]:
                tube([(.212*s,-.151,.087),(.226*s,-.208,.136),(.064*s,-.312,.065)],[.094,.085,.057],robe,9)
            pelvis=.119
        else:
            for s in [-1,1]:
                tube([(.118*s,0,.092),(.143*s,-.312,.044),(.133*s,-.36,-.362)],[.109,.096,.066],'staffblue',9)
                oval((.133*s,-.422,-.392),(.08,.127,.051),'sandal',10,5)
            fabric([(-.204,0,-.224,.253,.145,.91),(.02,0,-.132,.233,.233,.7),(.109,0,-.127,.223,.221,.39),(.198,0,-.013,.165,.124,.1)],robe)
            pelvis=.118
        with space(Z*pelvis):body(role,robe,trim,cap,'skin')
def build():
    if low:return
    with part('People','11 · 营业人物（可隐藏）'):
        if key=='A':
            standing((.979,-4.564,.121),-.776,'porter','pepper','hat','oatmeal','skin2',.859)
            standing((-1.858,-2.356,.121),.125,'keeper','rivercoat','wrap','lead','skin2',.891)
        elif key=='B':
            standing((.39,2.287,1.14),.062,'elder','sisu','sage','staffblue','skin',.911)
            k=0
            for i in range(2):
                for j in [-1,1]:
                    p=P(.245+1.277*j,-.991-2.023*i,.736)
                    seated(p,pi+(.036 if k%2 else -.068),'writer',['slateblue','rivercoat','staffblue','lead'][k],['bun','wrap','bun','bun'][k],['staffblue','oatmeal','lead','dye'][k])
                    k+=1
        else:
            standing((1.23,-1.501,.641),-.085,'host','pepper','wrap','sisu','skin2',.91)
            standing((-2.921,-4.718,.086),.782,'visitor','staffblue','bun','teacoat','skin',.926)
            standing((-2.052,-4.559,.086),-.712,'visitor','dress','pin','sisu','warmface',.836)
            for x,y,z,j,robe in [(-3.211,-1.316,.653,1,'rivercoat'),(-1.181,-1.39,.653,1,'plumcoat'),(-3.164,-1.384,4.194,1,'carmine'),(-1.071,-1.338,4.194,0,'staffblue'),(1.055,.853,4.194,0,'pepper')]:
                a=j*pi/2+.217
                seated((x+.889*cos(a),y+.866*sin(a),z+.452),a-pi*.5,'guest',robe,'pin' if robe=='plumcoat' else 'bun','oatmeal')

