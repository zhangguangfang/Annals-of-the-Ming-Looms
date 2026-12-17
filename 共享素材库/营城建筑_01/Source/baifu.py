from garden import *
hub=P(3.78,-.52,2.01)
def wheel():
    with part('Wheel',W,at=hub):
        with space(hub):
            sweep(O,X,[(-1.49,.142),(-.72,.145),(-.65,.23),(-.58,.25),(-.5,.31),(-.43,.35),(.43,.35),(.5,.31),(.58,.25),(.65,.23),(.72,.145),(1.49,.145)],'oak2',20)
            for x in [-.53,.53,-1.44,1.44]:
                cyl(X*x,X*(x+.066),.309 if abs(x)<1 else .174,'metal',16)
            cyl(X*1.48,X*1.55,.11,'bronze',16)
            knot(X*1.55,.066,'br')
            for s in [-1,1]:
                x=s*.334
                for r,t,m in [(2.13,.17,'walnut'),(1.81,.119,'wood'),(.394,.112,'oak')]:
                    n=24 if r>1 else 12
                    for i in range(n):
                        u=i*pi2/n
                        v=(i+1)*pi2/n
                        p=P(x,r*cos(u),r*sin(u));q=P(x,r*cos(v),r*sin(v))
                        beam(p,q,.117,t,m,X)
                    if not game:
                        ring((x+s*.062,0,0),X,r+.056,.012,'br',48,5)
                        ring((x+s*.064,0,0),X,r-.039,.015,'iron',48,5)
            for i in range(24):
                a=pi2*i/24
                with space(O,a,'X'):
                    for s in (-1,1):
                        x=.334*s
                        if i%2==0:
                            beam((x,.2,0),(x,2.166,0),.11,.124,choose(['wood','walnut','oak2']))
                            beam((x,.54,0),(x,1.79,.39),.06,.065,'cedar')
                            beam((x,.54,0),(x,1.79,-.39),.06,.065,'cedar')
                        box((x,1.996,0),(.112,.454,.095),'oak')
                        for r in [1.815,2.124,.39]:
                            if r<.5 and i%2:continue
                            if low:continue
                            cyl((x+s*.049,r,0),(x+s*.097,r,0),.046,'iron',8)
                            if not game:knot((x+s*.101,r,0),.028,'br')
                    # Each bamboo scoop leans inwards, mouth over the catch trough.
                    box((0,2.043,0),(.69,.331,.059),choose(['cedar','oak2','walnut']))
                    p,q=P(-.576,2.243,-.082),P(.415,2.234,.153)
                    vec=norm(q-p)
                    sweep(p,vec,[(0,.125),(.98,.126),(1.06,.119)],'cane',12,True,False)
                    cyl(p,p+vec*.011,.109,'blackwood',10)
                    cyl(q-vec*.045,q,.111,'bamboo',10)
                    for f in [.045,.27,.78,.949]:
                        if game and f in [.27,.78]:continue
                        cyl(p+vec*f,p+vec*(f+.031),.133,'rope2' if f in [.27,.78] else 'iron',12)
                    if not game:
                        for t in [-.18,.18]:
                            beam((t,2.119,.122),(t,2.21,.162),.04,.04,'iron')
    with part('Trestles',K,bv=.009):
        for s in [-1,1]:
            x=hub.x+s*1.036
            for j in [-1,1]:
                y=hub.y+j*.973
                box((x,y,.025),(.494,.516,.65),'cliff')
                box((x,y,.352),(.51,.54,.117),'stone')
                beam((x,y,.33),(x,hub.y+.147*j,1.754),.201,.244,'wet')
                box((x,y-j*.063,.5),(.239,.302,.099),'iron')
            box((x,hub.y,1.698),(.28,1.01,.243),'beam')
            box((x,hub.y,2.275),(.347,.634,.088),'bronze')
            for v in [-.239,.239]:
                box((x,hub.y+v,2.009),(.286,.099,.461),'wood')
                box((x,hub.y+v,2.009),(.331,.048,.468),'iron')
            bearing=[(-.209,.174),(-.209,.213),(.209,.213),(.209,.174),(-.209,.174)]
            sweep((x,hub.y,2.01),X,bearing,'bronze',24,False,False)
def flume():
    points=[(2.723,.114,3.938),(2.713,-1.72,3.798),(2.19,-2.65,3.52),(1.02,-3.14,3.08),(-.13,-3.38,2.64),(-1.45,-3.61,2.14),(-2.81,-3.76,1.668)]
    pts=list(map(V,points))
    def side(i):
        d=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]
        return norm(Z.cross(d))
    with part('Flume',K,bv=.008):
        for i,p in enumerate(pts):
            # A channel clear of the rotating hub, with braces on either side.
            for j in [-1,1]:
                q=p+side(i)*.218*j
                z0=.09 if q.x<2.5 else -.395
                box((q.x,q.y,z0+.107),(.271,.271,.231),'stone')
                box((q.x,q.y,(q.z+z0)*.5),(.133,.133,q.z-z0+.15),'oak2')
                box(q+Z*.107,(.139,.139,.082),'iron')
                if i:
                    k=pts[i-1]+side(i-1)*.217*j
                    beam(k+Z*.063,q+Z*.063,.079,.292,'wood')
                    beam(k+Z*.205,q+Z*.205,.095,.041,'cut')
                    beam(q-Z*.61,lerp(q,k,.39)-Z*.091,.091,.094,'wood')
                    if not low:
                        for u in [.25,.52,.79]:
                            m=lerp(q,k,u)
                            beam(m-Z*.066,m+Z*.213,.063,.099,'bronze')
            if i:
                u=pts[i-1]
                beam(u-Z*.05,p-Z*.05,.468,.095,'walnut')
            beam(p-side(i)*.326-Z*.158,p+side(i)*.326-Z*.158,.132,.157,'cedar')
            if 1<i<5:beam(p-Z*1.24,pts[i-1]-Z*.18,.078,.078,'walnut')
    with part('Channel',E):
        strip([p-side(i)*.196+Z*.13 for i,p in enumerate(pts)],[p+side(i)*.196+Z*.13 for i,p in enumerate(pts)],'water')
        for j in [-1,1]:
            tube([p+side(i)*.148*j+Z*.14 for i,p in enumerate(pts)],.014,'ripple',5)
    with part('ShouSpout',K,at=pts[-1]):
        p=pts[-1]
        with space(p,1.063):
            oval((-.06,0,-.017),(.47,.367,.175),'bronze')
            oval((0,0,.12),(.42,.327,.226),'verdi',20,11)
            for k in range(3):
                ring((0,0,.127+k*.057),Z,.32-k*.04,.014,'darkgold',16,5)
            for j in [-1,1]:
                for x in [-.286,.19]:
                    oval((x,.282*j,-.106),(.129,.11,.106),'verd')
                tube(bez([(-.53,.071*j,.3),(-.45,.23*j,.384),(-.25,.24*j,.516)],7),list(sample(.069,.009,7)),'trim',8)
            tube([(-.24,0,.066),(-.39,0,.181),(-.51,0,.202)],[.14,.153,.176],'oxide',12)
            oval((-.55,0,.213),(.226,.197,.165),'verd')
            oval((-.719,0,.136),(.156,.161,.071),'bronze')
            oval((-.738,0,.021),(.143,.168,.047),'verdi')
            for j in [-1,1]:
                knot((-.646,.152*j,.261),.044,'gilt')
                tube([(-.737,.12*j,.169),(-.81,.21*j,.128),(-.78,.31*j,.066),(-.661,.39*j,.166)],[.019,.016,.014,.006],'br',7)
            # Cast shell bosses, inset scales, raised brows and wave engraving.
            for band in range(3 if not game else 2):
                angle=.01+band*.158
                for j in range(6 if not game else 4):
                    t=j*pi2/(6 if not game else 4)+angle
                    r=.134+band*.106
                    u=P(.42*r/.422*cos(t),.327*r/.422*sin(t),.12+.227*sqrt(max(.015,1-(r/.422)**2)))
                    if not game:
                        ring(u,norm((u.x*1.442,u.y*2.42,u.z*2.12)),.051,.0055,'darkgold',8,4)
                    oval(u,(.043,.039,.014),'oxide' if band%2 else 'verd',8,5)
            for j in [-1,1]:
                knot((-.672,j*.171,.271),.021,'inkstone')
                ridge=multi([(-.739,j*.091,.286),(-.658,j*.157,.315),(-.538,j*.169,.317),(-.437,j*.226,.343)],4)
                tube(ridge,list(sample(.027,.008,len(ridge)-1)),'br',6)
                for q in range(3):
                    a=-.551+q*.11
                    tube(bez([(a,.158*j,.189),(a+.037,.212*j,.292),(a+.14,.211*j,.26)],5),list(sample(.014,.004,5)),'bronze',6)
                oval((-.817,j*.071,.168),(.034,.032,.021),'verd',9,5)
                knot((-.842,j*.071,.171),.012,'soot')
                tube(bez([(-.818,j*.147,.125),(-.989,j*.191,.154),(-.89,j*.39,.344),(-.685,j*.407,.289)],12),list(sample(.016,.004,12)),'gilt',6)
            if not game:
                for j in [-1,1]:
                    path=multi([(-.852,0,.118),(-.827,j*.081,.117),(-.757,j*.147,.111),(-.636,.152*j,.143)],4)
                    tube(path,.012,'darkgold',6)
                    for t in [.17,.41,.65,.83]:
                        q=lerp((-.341,.24*j,.123),(.258,.266*j,.123),t)
                        tube([q+P(.048*cos(a),.029*j,.047*sin(a)) for a in sample(.091,pi*1.83,9)],.009,'trim',4)
    with part('Fall',E,at=pts[-1]):
        with space(pts[-1],1.063):
            for j in range(7 if not game else 4):
                pts2=[P(-.813-t*(.33+.028*j),U(-.012,.012)+.026*(j-3),.094-t*t*1.496) for t in sample(0,1,14)]
                tube(pts2,U(.017,.042),['water','foam','water','ripple'][j%4],6)
            for i in range(110 if not game else 16):
                t=U(0,1);knot(P(-.8-t*.482+U(-.117,.117),U(-.121,.121),.094-t*t*1.495),U(.007,.029),choose(['mist','ripple','foam']))
            for j in range(4):
                ring(( -1.26,0,-1.381),Z,.13+j*.092,.016,'ripple',24,5,(.18+j,4.9+j))

        for i in range(7 if not game else 2):
            tube(bez([(3.16,-.69-i*.12,4.28-i*.035),(3.019,-.69-i*.12,4.26-i*.035),(2.88,-.76-i*.12,4.-.017*i)],7),.027,choose(['ripple','water','foam']),5)

def field():
    with part('Terraces',G,bv=.017):
        box((-1.7,0,-.248),(8.12,11.41,.557),'cliff')
        box((5.376,0,-.248),(.819,11.41,.557),'cliff')
        box((3.677,0,-.476),(2.57,11.413,.098),'deep')
        pave(-1.7,.08,8.12,11.33,.113,.84)
        pave(5.376,0,.79,11.33,.113,.81)
        for x in [2.36,4.99]:
            stonewall((x,-5.72,0),(x,5.72,0),-.44,.605)
        box((-1.49,1.64,.297),(6.804,5.333,.472),'stone')
        pave(-1.49,1.64,6.894,5.412,.57)
        stairs(-1.42,-1.061,2.498,.111,.57,3)
        box((-4.361,-3.735,.158),(2.627,3.447,.171),'soil')
        for x in [-5.61,-3.09]:
            beam((x,-5.41,.233),(x,-2.03,.233),.149,.21,'granite')
        for y in [-5.42,-2.03]:
            beam((-5.68,y,.233),(-3.06,y,.233),.137,.21,'granite')
    with part('Irrigation',E):
        box((-4.361,-3.735,.225),(2.46,3.34,.084),'pool')
        nx,ny=(9,20) if game else (37,146)
        for yy in [-5.702,5.702]:
            box((3.675,yy,-.236),(2.546,.018,.352),'river')
        grid([[P(x,y,-.046+.021*sin(7*y+5*x)+.012*sin(13*x-9*y)+U(-.013,.013)) for x in sample(2.32,5,nx)] for y in sample(-5.707,5.707,ny)],'river')
        for i in range(55 if not game else 12):
            x,y=U(2.46,4.85),U(-5.182,5.571)
            path=[P(x+.033*sin(t*6),y-t,-.012+.006*sin(t*5)) for t in sample(0,U(.146,.532),6)]
            tube(path,U(.006,.012),choose(['ripple','water','ripple']),4)
        for i in range(90 if not game else 20):
            x=U(3.32,4.23);y=choose([-1.67,.65])+U(-.42,.42)
            oval((x,y,.006+U(-.015,.046)),(U(.038,.126),U(.068,.164),U(.012,.039)),choose(['foam','water','ripple']),7,4)
    with part('Rice',VINE):
        for i in range(122 if not game else 56):
            x=U(-5.48,-3.24);y=U(-5.27,-2.138)
            if (x+3.42)**2+(y+4.871)**2<.29:continue
            p=P(x,y,.229)
            h=U(.482,.719)
            for j in range(7 if not game else 3):
                a=U(0,pi2);d=P(cos(a),sin(a),0);q=Z.cross(d)*.022
                e=p+d*.112+Z*h*.766
                fc([p,e+q,e+d*.163+Z*U(-.146,.15),e-q],[(0,1,2),(0,2,3)],choose(['olive','light','sage','rice','goldrice']))
            for j in range(3 if not game else 1):
                q=p+P(U(-.113,.143),U(-.117,.116),h+U(-.06,.103))
                tube([p,q,q+P(.075,0,.085),q+P(.209,0,.035)],[.009,.012,.03,.013],choose(['wheat','goldrice','seed']),4)
def awning():
    with part('Shade',K):
        for x in [-4.68,-2.31]:
            post(x,-2.048,.126,2.615,.057,'cane')
            beam((x,-.302,3.186),(x,-2.048,2.64),.069,.071,'cedar')
        cyl((-4.75,-2.036,2.695),(-2.222,-2.036,2.695),.051,'bamboo')
        for i in range(8):
            x=-4.706+i*.303
            def curve(u,t):
                return P(x+.306*u,-.204-1.867*t,3.265-t*.524-.172*sin(t*pi)-.043*sin(pi*u)*t)
            grid([[curve(u,t) for u in sample(0,1,4)] for t in sample(0,1,9)],'canvas' if i%3 else 'awning',True)
            tube([curve(0,t) for t in sample(0,1,9)],.013,'pale',5)
            q=[curve(u,1) for u in sample(0,1,6)]
            strip(q,[c+P(.018,-.052,-.183-.029*sin(t)) for t,c in enumerate(q)],'awning')
    with part('WorkBay',K,bv=.007):
        for x,y in [(-3.46,-1.391),(-4.282,-1.198),(.603,-.69)]:
            lathe((x,y,.158),[(0,.31),(.186,.336),(.605,.327),(.683,.297)],'straw',14)
            for t in range(13 if not game else 4):
                ring((x,y,.21+t*(.045 if not game else .14)),Z,.335,.014,'rope2',16,4)
            for i in range(9):
                a=P(U(-.179,.179),U(-.177,.177),0)
                p=P(x,y,.416)+a;q=p+a*.92+Z*U(.836,1.515)
                cyl(p,q,.045,choose(['cane','bamboo','cedar']),8)
                for t in [.22,.34,.66,.9]:
                    if not game:cyl(lerp(p,q,t),lerp(p,q,t+.023),.048,'rope2',7)
        for j in range(6):
            ring((-1.978,-.592-j*.027,2.079),Y,.268+j*.005,.023,'rope',19,5)
        cyl((-1.971,-.425,2.385),(-1.971,-.863,2.385),.047,'dark',8)
        for x in [.22,1.21]:
            for z in [1.2,1.87,2.355]:
                box((x,.055,z),(.89,.59,.081),'oak')
        for i in range(11):
            y=U(2.2,3.7)
            cyl((-4.78,y,.624),(-4.78+U(1.92,3.19),y,.624),.152,'cedar',10)
def build():
    field()
    shell('PumpHouse',-1.485,1.64,.57,5.776,3.931,3.29,3,2,opened=(0,1),light='inner',style='russet',sides='solid')
    roof('PumpHouse',(-1.485,1.64,3.86),7.46,5.543,2.217,.481,.558)
    awning()
    wheel()
    flume()
    with part('Willow',VINE,at=(1.436,4.67,.112)):
        willow((1.436,4.67,.112),1.137)
    with part('Bank',L):
        for p,s in [((-5.213,3.778,.114),1.02),((1.565,4.64,.097),1.1),((5.29,3.85,.128),.674),((1.498,-4.78,.118),.47),((-2.701,-4.83,.111),.667),((5.37,-4.99,.103),.684)]:
            boulder(p,s)
        for y in [-4.34,-3.1,2.68,3.42,4.78]:
            shrub((5.351,y,.116),.398,'white' if y>0 else 'petal')
        for a,b in [((5.093,-5.59,.22),(5.093,5.59,.22)),((2.241,-5.61,.212),(2.241,5.57,.212)),((-5.562,-5.52,.119),(2.33,-5.52,.119)),((-2.948,-5.419,.138),(-2.948,-2.198,.138)),((-5.55,-.69,.111),(-5.55,4.98,.111))]:mossline(a,b,29)
        for i in range(23 if not game else 8):
            y=U(-5.171,5.328);x=choose([2.659,4.758])
            if abs(y+.52)<1.688:continue
            stone((x,y,-.118),(.186,.281,U(.171,.428)),choose(['stone','crag','deep','cliff']))
            tuft((x,y,-.044),.373)
        for j in range(7):
            shrub((U(-2.23,1.86),U(-5.39,-5.17),.122),U(.125,.317),'seed')
        scatter(-.49,-3.287,5.58,4.04,.117,55)
        scatter(5.423,.02,.63,10.8,.124,37)
    with part('Store',K):
        table((-1.172,.455,.665),1.93,.815,.722)
        stool((-.872,-.189,.665))
        for j in range(5):
            crock((-1.757+j*.28,.415,1.38),.116,choose(['pottery','china','celadon']),False)
        for j in range(6):
            x=U(-4.093,-2.52)
            cyl((x,.041,.676),(x+U(-.131,.277),1.271,U(1.011,2.379)),.067,choose(['oak','wood','cane']),7)
        for x,y in [(-.521,-.781),(-2.877,-.787),(-1.932,-.834)]:
            crock((x,y,.576),.218,'pottery',False)
        rail((-4.65,4.46,.13),(.462,4.46,.13),.77,'oak2')
        basin((1.645,-1.469,.119),.324)
        basin((-2.718,-1.79,.119),.211)
        for x in [-2.436,-.521]:lantern((x,-.612,3.181),.631,'ember')
        # A cart carrying rough sawn boards at the entry to the yard
        with space((-.733,-4.628,.154),-.241):
            for i in range(6):
                box((-.467+i*.181,0,.43),(.162,.716,.073),'wood' if i%2 else 'oak2')
            cyl((0,-.562,.319),(0,.562,.319),.065,'iron')
            for j in [-1,1]:
                ring((0,j*.432,.326),Y,.316,.032,'wet',21,6)
                for t in sample(0,2.82,8):
                    d=P(.303*cos(t),0,.303*sin(t));q=P(0,j*.432,.326)
                    beam(q+d,q-d,.023,.027,'cedar')
                beam((-.51,j*.317,.36),(1.186,j*.317,.588),.051,.057,'wood')
                box((.456,j*.286,.184),(.059,.064,.376),'walnut')
            for j in range(4):
                box((-.071,U(-.033,.033),.531+j*.098),(U(1.133,1.521),.471,.082),choose(['cedar','plank','wood']))
            for j in [-1,1]:box((j*.299,0,.698),(.043,.582,.391),'rope2')
    with part('Splashes',E):
        for j in range(11 if not game else 3):
            p=P(U(3.46,4.276),U(-1.862,-1.613),.015)
            q=p+P(U(-.104,.111),U(-.391,-.126),.018)
            path=bez([p,lerp(p,q,.4)+Z*U(.141,.422),q],8)
            tube(path,list(sample(.026,.005,8)),choose(['water','mist','ripple']),5)
            for k in range(5):knot(choose(path)+P(U(-.11,.11),U(-.05,.05),U(0,.177)),U(.011,.028),'foam')

