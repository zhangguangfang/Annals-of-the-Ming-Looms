from lantern import *
cx=-1.089;cy=.691
def landing():
    with part('Quayside',G,bv=.013):
        box((-.562,0,-.278),(10.224,11.301,.483),'cliff')
        pave(-.562,0,10.231,11.3,.076,.792,('paving','stone','patina','stone'))
        stonewall((4.581,-5.661,0),(4.581,5.661,0),-.442,.579)
        box((5.178,0,-.381),(1.396,11.304,.28),'deep')
        for i in range(4):
            y=-4.182+i*2.69
            box((4.781,y,-.026),(.124,.187,.211),'iron')
            ring((4.871,y,-.119),X,.101,.023,'br',15,6)
        box((cx,cy,.262),(7.601,6.959,.435),'stone')
        pave(cx,cy,7.659,7.016,.532,.937)
        stairs(-2.171,-2.808,4.151,.079,.536,3,.362)
        stairs(1.086,-2.808,1.884,.079,.536,3,.362)
        box((3.526,1.25,.143),(1.931,5.91,.155),'cliff')
        pave(3.526,1.25,1.933,5.928,.284,.694)
        for x in [-4.611,2.427]:
            for i in range(3):
                box((x,-2.961-i*.354,.293-.081*i),(.443,.388,.436-.125*i),'granite')
    with part('Reflections',E):
        nx=8 if game else 29;ny=23 if game else 133
        grid([[P(x,y,-.089+.026*sin(y*5+x*8)+U(-.013,.016)) for x in sample(4.602,5.842,nx)] for y in sample(-5.651,5.65,ny)],'jadepool')
        box((5.835,0,-.213),(.018,11.304,.212),'deep')
        for y in [-5.644,5.644]:box((5.169,y,-.21),(1.352,.015,.211),'deep')
        for i in range(56 if not game else 9):
            p=P(U(4.782,5.709),U(-5.3,5.249),-.066)
            tube([p,p+P(.043,.077,.004),p+P(.086,.121,.002)],.009,choose(['river','verd','river','metal','bronze']),5)
def eaves():
    with part('EaveBand',R):
        for rot,lenx,leny in [(0,6.46,5.974),(pi*.5,5.974,6.46),(pi,6.46,5.974),(-pi*.5,5.974,6.46)]:
            with space((cx,cy,0),rot):
                for y,z,w,h,m in [(.292,3.867,.261,.299,'mahogany'),(.348,3.774,.222,.041,'trim'),(.542,3.626,.112,.172,'wood'),(.934,3.363,.133,.126,'jade'),(.97,3.286,.072,.035,'ochre')]:
                    box((0,-leny*.5-y,z),(lenx+2*y,w,h),m)
                units=round((lenx+1.98)/.214)
                for i in range(units):
                    def pt(t,d):
                        return P((lenx+.664+d*1.302)*(t/units-.5),-leny*.5-.33-.668*d,3.94-.544*d+.109*d**3+.117*(abs(t/units-.5)*2)**7)
                    grid([[pt(i,t),pt(i+1,t)] for t in sample(0,1,5)],choose(['slate','roof','roof2','roof3']),True)
                    tube([pt(i,t)+Z*.033 for t in sample(0,1,6)],.063,'seam',8)
                    cyl(pt(i,1),pt(i,1)-Y*.062,.077,'tileend',9)
                    if not game:cyl(pt(i,1)-Y*.064,pt(i,1)-Y*.074,.049,'ridge',9)
                for j in [-1,1]:
                    tube([P((lenx*.5+.328+.717*t)*j,-leny*.5-.328-.717*t,4.128-.611*t+.27*t**3) for t in sample(0,1,8)],.109,'ridge',9)
def balcony():
    with part('TeahouseGallery',K,bv=.009):
        box((cx,cy,3.966),(7.287,6.787,.153),'beam')
        for i in range(23):
            box((cx,cy+(i-11)*.29,4.066),(7.195,.281,.065),'wood' if i%3 else 'oak2')
        for ang,l,w in [(0,6.471,5.975),(pi*.5,5.975,6.471),(pi,6.471,5.975),(-pi*.5,5.975,6.471)]:
            with space((cx,cy,4.079),ang):
                rail((-l*.5-.295,-w*.5-.281,0),(l*.5+.295,-w*.5-.281,0),.914,'mahogany')
                if ang==0 or ang==pi*.5:
                    for i in [-1,0,1]:
                        waves((i*l*.329,-w*.5-.4,.22),1.354)
    with part('Screens',F):
        for angle,l,d in [(0,6.465,5.975),(pi/2,5.975,6.465)]:
            with space((cx,cy,0),angle):
                for z in [.672,4.186]:
                    for i in range(3):
                        x=l*((i+.5)/3-.5)
                        for j in [-1,1]:
                            u=x+j*(l/6-.189)
                            with space((u,-d*.5+.014,z),j*1.002):
                                window((-j*.238,0,0),.447,2.318,'warm' if (angle==pi/2 and i>0) else None,'mahogany',False,2)
        for z in [.623,4.181]:
            window((-1.672,2.196,z+.873),4.421,1.428,'warm','mahogany',True,6)
            box((-1.669,2.209,z+.431),(4.509,.114,.864),'oldred')
            for p in [(-3.993,1.869,z+.752),(-3.993,-.347,z+.752)]:
                with space(p,pi*.5):window(O,1.882,1.611,'inner','mahogany',True,4)
    with part('FestivalSilks',K):
        for ang,l,w in [(0,6.465,5.975),(pi/2,5.975,6.465)]:
            with space((cx,cy,0),ang):
                for i in range(3):
                    a=l*(i/3-.5);b=a+l/3
                    for z,dep,sz in [(7.077,-w/2-.19,.328),(3.191,-w/2-.191,.272),(4.911,-w/2-.441,.471)]:
                        if ang==0 and i==2 and z>4.8:continue
                        if ang>0 and i==0 and z>4.8:continue
                        if z<4 and ang>0:continue
                        swag((a,dep,z),(b,dep,z),sz)
    with part('LanternRow',E):
        for ang,l,w in [(0,6.465,5.975),(pi*.5,5.975,6.465),(pi,6.465,5.975),(-pi*.5,5.975,6.465)]:
            with space((cx,cy,0),ang):
                for i in range(6):
                    x=l*(i/6-.5)
                    if (ang==0 and i==5) or (ang==pi*.5 and i==0):continue
                    lantern((x,-w/2-.516,7.062),.946 if i%2==0 else .72,'fire' if i%2 else 'lamp')
                    if i%2==0 and ang!=pi*.5:lantern((x,-w/2-.68,3.318),.763,'lamp')
def gourd():
    with part('Pennant',K,at=(-4.334,-3.559,3.237)):
        with space((-4.334,-3.559,3.237),.216):
            cyl((-1.067,0,0),(.104,0,0),.039,'br',9)
            beam((0,0,0),(.13,1.083,.026),.074,.086,'mahogany')
            beam((-.92,0,0),(.13,1.08,.029),.05,.05,'br')
            for i in range(4):
                box((-.887+i*.231,0,-.152),(.048,.071,.275),'redcloth')
            box((-.526,0,-.759),(.872,.049,1.192),'redcloth')
            box((-.525,-.026,-.771),(.748,.023,1.018),'linen')
            for x,z,r in [(-.523,-.933,.21),(-.523,-.604,.148)]:
                cyl((x,-.04,z),(x,-.052,z),r,'oldred',20)
            tube([(-.529,-.052,-.541),(-.571,-.052,-.419),(-.542,-.051,-.369)],.026,'oldred',5)
            for i in range(9):
                post(-.921+.101*i,0,-1.534,.194,.031,'ribbon',6,.019)
def banquet():
    with part('WineCounter',K,bv=.009):
        table((1.074,-2.226,.624),1.981,.721,.906)
        box((1.078,-2.312,1.034),(1.815,.421,.741),'mahogany')
        for i in range(9):
            box((.271+i*.201,-2.539,1.031),(.186,.038,.69),'oak2' if i%3 else 'wood')
        for i in range(3):
            z=.661+i*.572
            box((1.068,-.494,z),(2.1,.561,.069),'walnut')
            for j in range(4):
                crock((.301+.508*j,-.501,z+.039),.206,'jar',True)
        for x in [.186,1.99]:box((x,-.433,1.521),(.087,.276,1.823),'dark')
        for j in range(4):crock((.479+.297*j,-2.134,1.543),.111,'pottery' if j%2 else 'china',False)
        table((1.313,-4.043,.119),1.936,.886,.322)
        for j in range(4):
            for i in [-1,1]:
                crock((.62+j*.475,-4.043+.206*i,.445),.212,'jar' if j%3 else 'pottery')
        for j in range(3):
            crock((.862+j*.463,-4.04,.879),.219,'pottery' if j==2 else 'jar')
        for j in range(3):
            crock((2.671,-3.584+j*.586,.084),.252,'jar')
    with part('Banquet',K):
        for x,y,z in [(-3.211,-1.316,.653),(-1.181,-1.39,.653),(-3.147,.505,.653),(-1.163,.495,.653),(-3.164,-1.384,4.194),(-1.071,-1.338,4.194),(1.055,-1.361,4.194),(1.055,.853,4.194),(-1.134,.819,4.194)]:
            post(x,y,z,.728,.122,'mahogany',12)
            post(x,y,z,.066,.342,'beam',12)
            post(x,y,z+.681,.112,.664,'walnut',28)
            post(x,y,z+.769,.041,.659,'ochre',28)
            post(x,y,z+.811,.027,.613,'oak2',28)
            post(x,y,z+.838,.036,.224,'china',18)
            for i in range(6):
                a=i*2.408
                knot((x+.124*cos(a),y+.124*sin(a),z+.919),.082,choose(['red','goldrice','rice','seed']))
            for j in range(4):
                a=j*pi/2+.217
                u=x+cos(a)*.422;v=y+sin(a)*.422
                lathe((u,v,z+.838),[(0,.056),(.063,.106),(.091,.111)],'bone' if j%2 else 'china',12)
                post(u,v,z+.931,.004,.081,'pottery',9)
                if j<3:stool((x+.889*cos(a),y+.866*sin(a),z),.411)
            crock((x+.256,y-.224,z+.838),.082,'celadon',False)
def kitchen():
    with part('Steamer',K):
        for y in [-1.565,.8,3.439]:
            column(4.246,y,.311,2.406,.096,'mahogany')
        box((3.389,-.512,.676),(1.449,1.316,.79),'cliff')
        box((3.389,-.512,1.092),(1.559,1.416,.104),'inkstone')
        box((3.372,-1.176,.676),(.824,.034,.465),'soot')
        for i in range(7):
            cyl((3.051+i*.105,-1.269,.509),(3.066+i*.103,-1.072,.784),.055,'ember' if i%2 else 'fire',7)
        for i in range(4):
            post(3.486,-.54,1.151+i*.163,.155,.503,'bamboo',20)
            ring((3.486,-.54,1.193+i*.163),Z,.507,.017,'cane',24)
        post(3.486,-.54,1.806,.081,.532,'cane',24)
        ring((3.486,-.54,1.909),Y,.107,.025,'cane',14)
        table((3.368,1.891,.311),1.287,1.783,.788)
        for i in range(3):
            crock((3.451,1.245+i*.617,1.092),.272,'pottery',False)
        for y in [2.876,3.511]:
            crock((4.044,y,.289),.313)
        box((3.421,3.688,1.503),(1.75,.175,2.423),'plaster')
        box((4.246,.883,2.644),(.16,5.801,.189),'red')
        with space((4.26,2.114,1.331),pi*.5):window(O,2.32,1.24,'inner','mahogany',True,4)
    with part('KitchenRoof',R):
        for i in range(27):
            def pt(t,u):return P(2.606+1.978*t,-1.974+.229*u,3.596-.981*t+.19*t*t+.147*(abs(u/27-.5)*2)**4)
            grid([[pt(t,i),pt(t,i+1)] for t in sample(0,1,6)],choose(['roof','roof2','roof3']),True)
            tube([pt(t,i)+Z*.044 for t in sample(0,1,6)],.073,'seam',7)
            cyl(pt(1,i),pt(1,i)+X*.062,.081,'tileend',9)
        for i in [0,27]:tube([pt(t,i)+Z*.066 for t in sample(0,1,8)],.109,'ridge')
        tube([pt(1,i)-Z*.05 for i in range(28)],.104,'jade')
        for y in [-1.693,.516,3.614]:lantern((4.361,y,2.603),.669,'lamp')
def build():
    landing()
    shell('Restaurant',cx,cy,.536,6.465,5.975,3.132,3,3,True,style='red',sides='open')
    shell('Loft',cx,cy,4.079,6.465,5.975,3.392,3,3,True,style='red',sides='open')
    roof('Loft',(cx,cy,7.473),9.095,8.36,2.697,.737,.574,.247)
    with part('WaveCrest',T):
        aa=9.095/2-8.36*.5*.574
        for side in [-1,1]:
            for direction in [-1,1]:
                with space((cx+direction*(aa-.014),cy+side*.158,10.267)):
                    for k in [0,1]:
                        path=multi([(0,0,.064),(-.268*direction,0,.055+k*.092),(-.469*direction,0,.157+k*.098),(-.628*direction,0,.158+k*.098),(-.85*direction,0,.041+k*.075),(-1.428*direction,0,.013+k*.061)],4)
                        tube(path,.017,'gilt' if k else 'trim',6)
    eaves()
    balcony()
    kitchen()
    gourd()
    banquet()
    fishlamp()
    with part('Courtyard',L):
        for x,y in [(-4.929,-3.311),(-4.958,3.475),(3.364,-2.189),(3.281,4.64)]:
            basin((x,y,.076),.456)
        for x in [-4.99,-2.188,2.191]:
            scatter(x,-4.95,1.57,.887,.086,13)
        mossline((4.437,-5.477,.159),(4.434,5.488,.159),22)
        mossline((-5.489,-5.507,.081),(-5.553,5.512,.088),27)
    with part('RearGarden',VINE):
        for p in [(-4.39,4.96,.073),(-1.312,4.949,.077),(1.586,4.762,.074)]:
            boulder(p,.85)
        for j in range(11):
            a=P(-5.111+U(-.322,.139),U(.892,4.938),.077)
            b=a+P(U(-.58,.173),U(-.341,.814),U(3.377,6.061))
            cyl(a,b,.051,'olive',7)
            for k in range(4 if game else 10):
                c=lerp(a,b,U(.322,.983))
                d=c+P(U(-.776,.14),U(-.881,1.05),.522)
                tube([c,d],.02,'grove',5)
                for t in range(4 if game else 8):
                    leaf(lerp(c,d,U(.41,1)),P(U(-.573,.483),U(-.493,.458),U(-.396,.322)),.071,choose(['fern','pine','pine2']),.089)

