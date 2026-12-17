from garden import *
def writing(p,w=.37):
    with space(p):
        for s in [-1,1]:
            pt=[(0,-w*.365,.022),(w*.5*s,-w*.36,.024),(w*.5*s,w*.36,.024),(0,w*.365,.022)]
            box((w*.25*s,0,.011),(w*.49,w*.73,.022),'paper')
            strip([(x,y,z) for x,y,z in pt[:2]],[(x,y,z) for x,y,z in pt[2:][::-1]],'paper',s==-1)
            if game:continue
            for j in range(5):
                x=(.084+j*.069)*s*w
                for i in range(6):
                    box((x,(-.236+i*.088)*w,.0248),(w*.016,.013,.001),'inkblue')
def brushes(p):
    x,y,z=p
    box((x,y,z+.017),(.238,.085,.027),'walnut')
    for d in [-1,1]:post(x+.102*d,y,z,.216,.011,'dark',7)
    cyl((x-.135,y,z+.196),(x+.135,y,z+.196),.014,'oak2',7)
    for i in range(4):
        u=x-.067+i*.045
        post(u,y,z+.062,.137,.009,'bamboo',5)
        post(u,y,z+.031,.041,.0031,'inkstone',6,.0112)
def desks():
    with part('WritingDesks',K,bv=.006):
        for i in range(2):
            for j in [-1,1]:
                x=.245+1.277*j;y=-.231-i*2.023
                table((x,y,.605),1.672,.787,.574,'cedar')
                for t in range(2):post(x,y-.76,.623+t*.053,.06,.372-.033*t,'rope2' if t==0 else 'straw',24)
                ring((x,y-.76,.71),Z,.321,.018,'goldrice',24)
                writing((x-.071,y-.037,1.181),.49)
                brushes((x+.427,y+.175,1.181))
                box((x+.443,y-.138,1.201),(.185,.112,.052),'inkstone')
                box((x-.493,y+.062,1.21),(.208,.338,.075),choose(['book2','book','tan']))
                box((x-.446,y+.134,1.25),(.036,.11,.005),'cream')
        table((.39,1.707,1.137),1.73,.68,.761,'mahogany')
        writing((.4,1.671,1.899),.522)
        for t in [-.191,.985]:
            crock((t,1.783,1.902),.092,'celadon',False)
def library():
    with part('SutraShelves',K,bv=.006):
        with space((-4.956,-1.213,.963),pi*.5):
            for k in range(3):
                x=(k-1)*1.338
                for i in range(6):
                    z=i*.411
                    box((x,0,z+.041),(1.32,.466,.071),'oak2')
                    if i==5:break
                    for j in range(4):
                        u=x+(.5+j-2)*.295
                        if (k+i+j)%4==1:
                            for t in range(3):
                                for a in range(3-t):
                                    v=u+(.094*(a-1)+t*.048)
                                    cz=z+.127+t*.088
                                    cyl((v,-.217,cz),(v,.11,cz),.049,'straw' if t else 'linen',8)
                                    if not game:cyl((v,-.224,cz),(v,-.233,cz),.016,'oak2',7)
                        elif (k+i+j)%2:
                            for a in range(4):
                                v=u+(.063*(a-1.5))
                                box((v,-.068,z+.225),(.052,.263,.273),choose(['book','book2','purple','tan','inkblue']))
                                box((v,-.202,z+.244),(.024,.012,.087),'paper')
                        else:
                            for t in range(3+i%2):
                                box((u,-.047,z+.103+t*.063),(.254,.336,.057),choose(['book','book2','inkblue']))
                                box((u,-.219,z+.11+t*.063),(.213,.009,.027),'paper')
                for j in [-1,1]:box((x+.643*j,0,1.049),(.066,.509,2.12),'beam')
def scroll():
    sw['Tianshou']=((1,1,1),'scroll',0,0)
    with part('CloudScroll',K,at=(.444,2.721,2.026)):
        w,h=4.744,1.642
        with space((.444,2.721,2.026)):
            box((0,.035,h*.5),(w+.208,.037,h+.222),'linen')
            # Uninterrupted landscape with a subtle rolled lip and silk border
            n=29 if not low else 7
            def point(t,y):
                return P((t-.5)*w,-.11*abs(2*t-1)**15-.007*cos(t*3*pi),y)
            v=[point(i/n,z) for i in range(n+1) for z in [0,h]]
            f=[(i*2,i*2+2,i*2+3,i*2+1) for i in range(n)]
            uv=[[(i/n,0),((i+1)/n,0),((i+1)/n,1),(i/n,1)] for i in range(n)]
            fc(v,f,'Tianshou',True,uv=uv)
            for s in (-1,1):
                x=(w*.5+.039)*s
                post(x,-.112,-.157,h+.314,.093,'ochre',16)
                post(x,-.117,-.058,h+.116,.098,'linen',16)
                z=-.09 if s<0 else h+.09
                cyl((-w*.5,-.061,z),(w*.5,-.061,z),.045,'darkgold')
                for j in [-.196,h+.132]:
                    post(x,-.112,j,.094,.11,'br',12)
                    post(x,-.112,j+.019,.057,.119,'jade',12)
                tube([P(x,-.11,h+.246),P(x*.924,-.085,h+.613)],.015,'rope2',5)
def crane(p,s):
    with space(p,0 if s==1 else pi):
        for d in [-1,1]:
            tube([(-.03,d*.072,.022),(.008,d*.084,.206),(-.061,d*.076,.364)],.023,'br',7)
        oval((0,0,.424),(.342,.162,.155),'verdi',16,8,rotate(-.17,'Y'))
        tube(multi([(.144,0,.459),(.303,0,.54),(.287,0,.754),(.221,0,.952),(.34,0,1.073)],5),list(sample(.099,.046,20)),'verd',9)
        oval((.353,0,1.08),(.119,.071,.069),'emerald')
        oval((.353,0,1.13),(.07,.058,.041),'red')
        cyl((.428,0,1.066),(.788,0,1.13),.044,'gilt',9,.004)
        for d in [-1,1]:
            knot((.396,.068*d,1.087),.021,'black')
            for i in range(5):
                q=P(-.49-i*.042,d*(.247+i*.064),.538+i*.112)
                path=bez([(.184,d*.071,.45),(-.303,d*.364,.387),q+X*.18-Z*.051,q],7)
                tube(path,[.022,.041,.059,.053,.05,.036,.028,.006],('emerald','verd','verdi','verd','trim')[i],7)
        for i in range(3):
            pts=multi([(-.12,0,.39),(-.47,.025*i,.328),(-.711,.052*i,.474+i*.095),(-.91,.044*i,.52+i*.114),(-1.28+i*.082,0,.451+i*.12)],4)
            tube(pts,list(sample(.063,.005,len(pts)-1)),'verd' if i!=2 else 'trim',8)
def lotus(p,k=1):
    x,y,z=p
    post(x,y,.054,z-.054,.012,'fern',6)
    for j in range(9):
        a=j*2.4
        u=P(cos(a),sin(a),0)
        leaf(p,u*.13*k+Z*U(.065,.219)*k,.052*k,'pink' if j%3 else 'bloom',-.022*k,0,True)
    knot((x,y,z+.095),.041*k,'seed')
def courtyard():
    with part('Flagstones',G,bv=.012):
        box((0,0,-.271),(11.51,11.52,.511),'cliff')
        pave(.02,-4.786,11.524,1.804,.053,.872)
        box((-1.167,.84,.184),(9.141,9.625,.57),'cliff')
        pave(-1.169,.841,9.156,9.667,.601,.812)
        box((.328,3.014,.768),(9.92,4.807,.421),'granite')
        pave(.328,3.014,10.019,4.913,1.032,.799)
        box((-4.242,-1.353,.666),(2.69,4.857,.359),'stone')
        pave(-4.242,-1.353,2.71,4.841,.887,.693)
        stairs(.314,-3.993,3.475,.047,.614,4,.372)
        stairs(.421,.55,4.569,.595,1.069,3,.297)
        for x in [-1.51,2.129]:
            beam((x,-3.91,.631),(x,-5.531,.109),.171,.157,'slab')
        box((4.516,-1.747,.014),(2.211,5.353,.077),'deep')
        for x in [5.494,3.395]:stonewall((x,-4.406,0),(x,1.025,0),.013,.524)
        for y in [-4.476,.856]:stonewall((3.361,y,0),(5.56,y,0),.003,.529)
        box((4.526,3.263,.26),(2.425,4.861,.59),'stone')
        for a,b in [((-5.569,-3.89,.593),(-1.541,-3.89,.593)),((2.125,-3.89,.593),(3.221,-3.89,.593)),((3.287,-3.88,.599),(3.287,-.05,.599)),((5.482,-4.461,.578),(5.482,.643,.578))]:rail(a,b,.644,stone=True)
        for x in [-1.533,2.172]:
            rail((x,-5.461,.122),(x,-3.916,.62),.668,stone=True)
    with part('KoiWater',E):
        box((4.447,-1.79,.199),(2.028,5.3,.212),'pool')
        for j in range(14):
            p=P(U(3.8,5.05),choose([U(-4.17,-3.217),U(-.86,.486)]),U(.314,.351))
            post(p.x,p.y,p.z,.018,U(.121,.259),choose(['fern','pine2','grove','leaf']),13)
            if j%3==0:lotus(p+Z*U(.136,.366),.94)
        for j in range(6):
            a=P(U(3.81,5.124),U(-2.973,-1.224),.309)
            with space(a,U(-pi,pi)):
                oval(O,(.158,.053,.029),'salmon' if j%2 else 'white')
                oval((.042,0,.018),(.048,.038,.021),'rouge')
                tri((-.122,0,0),(-.221,.063,0),(-.231,-.052,.002),'salmon')
            if j%2==0:ring(a+Z*.009,Z,.168,.007,'ripple',24,5,(.5,4.382))
    with part('ScholarRocks',L):
        for p,s in [((4.829,.128,.339),1.289),((-4.993,3.683,.605),1.24),((2.865,-3.118,.61),.726),((-2.663,-3.288,.62),.761)]:
            boulder(p,s)
        for x,y,z in [(-2.319,1.116,1.051),(3.271,1.256,1.053),(-2.512,-2.76,.627)]:
            basin((x,y,z),.322)
        scatter(.08,-1.623,5.312,4.112,.608,72)
        scatter(.04,-4.903,10.51,1.282,.061,61)
        for start,end in [((-5.43,-5.391,.069),(-1.769,-5.47,.069)),((2.461,-5.393,.069),(5.473,-5.461,.065)),((2.991,-3.383,.612),(2.921,-.592,.612))]:
            mossline(start,end,15)
def build():
    courtyard()
    shell('Hall',.442,3.356,1.036,8.72,3.364,3.721,2,2,True,light='canvas',style='red')
    rr,rh=roof('Hall',(.442,3.356,4.757),10.49,5.291,2.512,.583,.57,orn=False)
    with part('OpenBay',F):
        # The center front is clear, so the full silk painting can be seen.
        for s in [-1,1]:
            x=.442+2.866*s
            column(x,1.658,1.123,3.281,.136,'mahogany')
            with space((x,1.605,1.186),s*.91):
                window((s*.336,0,0),.672,2.69,'linen','mahogany',True,2)
            window((x+s*.766,1.66,1.156),1.232,2.708,'canvas','mahogany',True,3)
            lantern((x+s*.172,1.131,3.893),.622,'warm',False)
    with part('TwinCranes',T):
        for s in [-1,1]:
            crane((.442+rr*s,3.356,4.757+rh+.331),s)
    with space((-4.272,-1.245,.889),pi*.5):
        shell('Stacks',0,0,0,4.046,1.922,2.671,2,1,True,'pane','mahogany')
        roof('Stacks',(0,0,2.671),5.024,2.898,1.179,.283,.476,.212)
    library()
    scroll()
    desks()
    with part('WelcomingPine',VINE,at=(-4.961,3.719,.616)):
        pine((-5.219,3.582,.616))
    with part('PurpleRain',VINE,at=(-4.635,-3.528,.599)):
        wisteria()
    with part('Leaves',VINE):
        for i in range(61 if not game else 12):
            x=U(-3.058,-1.945);y=U(-3.344,1.214)
            if i%5==0:shrub((x,y,.626),.201,'lilac')
            else:
                a=U(0,pi2)
                leaf((x,y,.619),P(cos(a),sin(a),.023)*.091,.033,choose(['lilac','wisteria','mauve']),.017)
        for p in [(5.179,-3.924,.55),(3.85,.148,.81),(-4.92,-3.536,.884)]:
            shrub(p,.437,'white')
        for i in range(3):
            boulder((4.216+.19*i,5.112,.611),.571)
    with part('RareVolumes',K):
        for p in [(-2.943,-2.449,.606),(-2.779,-1.523,.608)]:
            table(p,.581,.567,.61)
            for i in range(4):
                q=V(p)+Z*(.632+i*.091)
                with space(q,U(-.26,.26)):
                    box(O,(.422,.307,.075),choose(['book','book2','mahogany']))
                    box((0,-.154,0),(.386,.009,.032),'paper')
                    box((.128,.063,.04),(.041,.126,.004),'linen')
            if p[1]<-2:
                for j in range(3):
                    cyl((p[0]+.063*j,p[1]-.204,1.563),(p[0]+.063*j,p[1]+.21,1.563),.032,'linen',9)
        for y in [-2.889,.426]:
            lantern((-3.135,y,2.98),.632,'lightgold',False)
def pine(p):
    # Irregular pads of needles grow out of a crooked aged trunk.
    with space(p):
        path=multi([(0,0,0),(.123,.02,.76),(-.286,.21,2.211),(-.748,.064,3.073),(-.595,-.027,4.577),(-.788,.177,5.616),(-.261,.059,6.404),(.461,.079,6.885),(.538,.126,7.452)],4)
        path=[P(q.x*1.057-.137*q.z,q.y,q.z*.875) for q in path]
        tube(path,[.346*(1-i/len(path))**.811+.042 for i in range(len(path))],'bark4',13)
        for i in range(5):
            a=i*pi2/5
            dr=P(cos(a),sin(a),0)
            tube([dr*.793,dr*.306+Z*.24,dr*.064+Z*.659],[.037,.18,.157],'bark',7)
        for k,(i,d) in enumerate([(13,(-1.86,-.12,.884)),(15,(-1.005,-1.621,.848)),(17,(.988,-.304,.511)),(20,(-1.886,.462,.531)),(20,(-.386,-1.179,.84)),(22,(1.761,.781,.899)),(24,(-1.475,-.562,.73)),(25,(.394,-.719,.648)),(28,(1.37,.304,.723)),(30,(-.777,-.472,.586)),(31,(.41,.38,.583))]):
            a=path[i];b=a+V(d)
            branch=multi([a,a+V(d)*.418-Z*.047,a+V(d)*.811+Z*.051,b+Z*.113],4)
            tube(branch,list(sample(.121,.034,len(branch)-1)),'bark',8)
            for j in range(5 if not game else 3):
                r=k+.644*j*pi
                v=P(cos(r),sin(r),0)
                c=b+v*U(.38,.941)+Z*U(.021,.267)
                tube([branch[7],lerp(branch[7],c,.74)-Z*.084,c],[.058,.027,.017],'bark3',5)
                for t in range(11 if not game else (4 if low else 7)):
                    a=U(0,pi2);h=P(cos(a),sin(a),0)
                    pt=c+h*U(.136,.69)+Z*U(-.079,.121)
                    if not game:tube([c,pt],.017,'bark',4)
                    col=choose(['pine','pine2','grove'])
                    for j in range(7 if not game else 4):
                        alpha=U(0,pi2);u=P(cos(alpha),sin(alpha),0)
                        leaf(pt,u*U(.197,.366)+Z*U(.016,.197),.074 if not game else .115,col if j>1 else choose(['pine3','fern','sage']),.069,U(-1,1))
                    if not game:
                        for j in range(7):
                            u=P(cos(2.4*j),sin(2.4*j),0)
                            leaf(pt+Z*.131,u*U(.1,.249)+Z*U(.038,.17),.018,choose(['pine2','pine3','grove','olive']),.016)
def wisteria():
    for k in range(3):
        path=multi([(-5.196+k*.118,-3.531,.705),(-5.21,-3.73,1.71),(-5.091+k*.026,-3.658,2.942),(-4.861,-3.828,3.784),(-4.342,-3.806,4.573),(-3.77,-3.213,4.249),(-3.36,-2.279,3.822),(-2.975,-1.718,3.608)],5)
        tube([p+P(sin(i*.731+k)*.062,cos(i*.791+k)*.061,0) for i,p in enumerate(path)],list(sample(.064,.016,len(path)-1)),'bark2',7)
    for i in range(42 if not game else 24):
        if i<15:q=P(U(-5.234,-3.506),-3.784,U(3.679,4.04))
        else:
            y=U(-3.563,.234)
            q=P(-2.805+U(-.212,.056),y,3.663+.247*max(0,(-y-2.548)))
        if q.x> -3.5:
            tube([q-X*.699+Z*.437,q-X*.318+Z*.208,q],.015,'bark2',5)
        for j in range(16 if not game else 7):
            a=j*2.4;v=P(cos(a),sin(a),0)
            c=q+v*U(.059,.411)+Z*U(-.092,.227)
            leaf(c,v*U(.131,.306)-Z*U(.097,.234),.067,choose(['leaf','sage','olive','fern','grove']),.123,U(-1,1),True)
        h=U(.396,1.282)
        for j in range(24 if not game else 11):
            t=j/(24 if not game else 11);a=j*2.398
            u=P(cos(a),sin(a),0)
            v=q-Z*(h*t)+P(.071*sin(t*4),0,-.029)+u*(1-t)*.097
            f=(1-.654*t)
            col=choose(['wisteria','lilac','violet','mauve'] if j%2 else ['violet','wisteria','lilac'])
            if game:leaf(v,u*.107*f-Z*.131,.091*f,col,.069)
            else:
                oval(v,(.075*f,.077*f,.068*f),col,6,4)
                leaf(v,u*.082*f-Z*.085*f,.056*f,'mauve' if j%3==1 else col,.028)


