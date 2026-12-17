from garden import *
# Suspended lamp built ribs first. Its pivot stays at the hook while it sways.
hook=P(2.807,-3.501,7.086)
ang=.537
def ribbon(path1,path2,col,ed='trim'):
    strip(path1,path2,col)
    # Both Cycles and the runtime materials shade both faces of the silk.
    if ed:
        for edge in [path1,path2]:tube(edge,.012,ed,6)
def fishlamp():
    pal('silk','koi:f55b19',0,1.382)
    pal('silk','blood:c32e13',0,.749)
    pal('silk','gauze:f78834',0,1.83)
    pal('silk','coral:f83b0b',0,.842)
    pal('silk','fin:ed6023',0,1.387)
    pal('silk','wire:ffcf69',0,2.09)
    pal('silk','thread:ffad38',0,1.19)
    def fishpoint(t,phi,pad=0):
        # t from mouth to tail, phi from spine over the near cheek.
        x=-1.422+2.375*t
        r=.534*(sin(pi*max(.00001,min(.99999,t)))**.615)*(1.36-.803*t)+.084+pad
        a=.122*cos(t*pi*1.378)+.076*sin(2*pi*t)
        return P(x,-.646*r*sin(phi),a+r*cos(phi))
    with part('Carp',W,at=hook):
        with space(hook,ang):
            with space((0,0,-1.031)):
                n,m=(16,18) if game else (30,38)
                for k in range(n):
                    for j in range(m):
                        t=k/n;u=(k+1)/n
                        a=pi2*j/m;b=pi2*(j+1)/m
                        color=('blood' if cos(a)>.4 else 'coral') if cos(a)>-.17 else ('koi' if cos(a)>-.6 else 'gauze')
                        if t<.29:color='koi' if cos(a)<.14 else 'coral'
                        fc([fishpoint(t,a),fishpoint(u,a),fishpoint(u,b),fishpoint(t,b)],[(0,1,2,3)],color,True)
                for t in [.06,.312,.352,.914,.985]:
                    tube([fishpoint(t,a,.009) for a in sample(0,pi2,m)],.015 if t!=.352 else .009,'wire',6,False)
                # Mouth, glass eyes, paper gill plates, and whiskers at both sides
                ring((-1.421,0,.124),X,.099,.021,'wire',18)
                cyl((-1.435,0,.124),(-1.406,0,.124),.086,'blood',12)
                for side in [-1,1]:
                    q=fishpoint(.197,side*1.38,.018)
                    oval(q,(.15,.047,.156),'trim',19,9)
                    oval(q-Y*side*.039,(.122,.041,.126),'inkstone',18,8)
                    knot(q+P(-.038,-side*.073,.041),.036,'whitehot')
                    ring(q-Y*side*.051,Y,.146,.014,'wire',24)
                    path=bez([(-1.37,-.061*side,.142),(-1.66,-.26*side,.123),(-1.57,-.45*side,.568),(-1.22,-.559*side,.532)],12)
                    tube(path,list(sample(.018,.005,12)),'thread',5)
                    tube([fishpoint(.274+.013*cos(a*6),side*a,.016) for a in sample(.67,2.49,14)],.017,'thread',5)
                    if not low:
                        for j in range(5):
                            for k in range(6):
                                t=.334+j*.098+.049*(k%2)
                                if t>.831:continue
                                phi=.435+.421*k
                                pts=[fishpoint(t+.118*sin(h),side*(phi-.241*cos(h)),.019) for h in sample(0,pi,5 if game else 9)]
                                tube(pts,.012,'thread' if k<4 else 'wire',5)
                    root=fishpoint(.379,side*1.931)
                    p1=bez([root,root+P(.18,-.13*side,-.36),root+P(.444,-.22*side,-.482),root+P(.698,-.239*side,-.399)],9)
                    p2=bez([root,root+P(.14,-.19*side,.08),root+P(.562,-.269*side,-.434),root+P(.698,-.239*side,-.399)],9)
                    ribbon(p1,p2,'fin','wire')
                # Separate dorsal sail and two sinuous caudal lobes
                p1=[fishpoint(t,0) for t in sample(.172,.834,19)]
                p2=bez([p1[0],(-.611,0,1.176),(.309,.06,1.133),(.691,.101,.724),(.498,.079,.766),p1[-1]],19)
                ribbon(p1,p2,'blood','wire')
                for i in range(2,len(p1)-2,2):
                    b=lerp(p1[i],p2[i],.531)
                    tube([p1[i],b-X*.026,p2[i]],.011,'thread',6)
                for s in [1,-1]:
                    q=P(.761,0,-.133)
                    tip=P(1.918+.099*s,-.073*s,.076+.643*s)
                    p1=bez([q-Z*.156*s,(1.107,.078*s,-.191-.062*s),(1.566,.083*s,-.151+.336*s),tip+P(-.162,.122*s,-.234*s),tip],19)
                    p2=bez([q+Z*.148*s,(1.124,-.037*s,-.133+.187*s),(1.476,.053*s,.109+1.312*s),tip+P(-.081,.109*s,.139*s),tip],19)
                    ribbon(p1,p2,'koi' if s==1 else 'fin','wire')
                    for f in [.246,.49,.748]:
                        tube([lerp(a,b,f) for a,b in zip(p1,p2)],.007,'thread',5)
                for t in [.155,.361,.525]:
                    p=fishpoint(t,pi)
                    h=.531 if t==.361 else .36
                    tube([p,p-Z*h*.52],.012,'bronze',6)
                    knot(p-Z*.49*h,.039,'gilt')
                    post(p.x,p.y,p.z-h,h*.43,.044,'redcloth',10,.02)
                for t in [.157,.63]:
                    p=fishpoint(t,0)
                    tube([p,P(p.x,0,.918),P(0,0,1.03)],.014,'br',7)
                    knot((p.x,0,.916),.044,'br')
                knot((0,0,1.03),.064,'trim')
    with part('LampBracket',K):
        beam((2.141,-2.299,6.989),hook+Z*.198,.09,.125,'walnut')
        beam((2.141,-2.299,6.379),hook+Z*.151,.061,.066,'br')
        with space(hook,ang):
            box((0,0,.177),(2.094,.125,.136),'jade')
            for s in [-1,1]:
                path=multi([(0,-.062,.227),(.454*s,-.081,.211),(.818*s,-.072,.389),(1.101*s,-.061,.382),(1.159*s,-.062,.224),(1.046*s,-.061,.194),(.993*s,-.071,.251)],4)
                tube(path,.039,'gilt',8)
                tube([q+P(0,.116,0) for q in path],.037,'trim',8)
def waves(c,l):
    with space(c):
        for s in [-1,1]:
            path=multi([(.03*s,0,0),(.197*s,-.013,.179),(.357*s,0,.211),(.477*s,0,.105),(.411*s,0,.041),(.354*s,0,.089)],3)
            tube([P(q.x*l,q.y,q.z) for q in path],.021,'gilt',6)
            tube([P(q.x*l,q.y,q.z+.085) for q in path],.014,'darkgold',5)
def swag(a,b,fall=.477):
    a,b=V(a),V(b)
    n=10 if game else 21
    def path(s):
        return [lerp(a,b,t)+P(0,-.087*sin(t*pi)-.029*cos(s*3.4),-(fall+s*.042)*sin(pi*t)**.814-s*.009+sin(t*6.28)*.032) for t in sample(0,1,n)]
    paths=[path(i) for i in range(7)]
    for k in range(6):
        strip(paths[k],paths[k+1],['ribbon','flag','redcloth','flag','ribbon','redcloth'][k],True)
        # No doubled coplanar cloth surfaces.
    for k in [0,6]:tube(paths[k],.009,'darkgold',5)
    for p in [a,b]:
        for i in range(6):
            t=i*pi/3
            oval(p+P(cos(t)*.076,-.048,sin(t)*.076),(.068,.083,.073),'ribbon' if i%2 else 'flag',8,5)
        knot(p-Y*.123,.043,'gilt')
        for j in [-1,1]:
            pts=bez([p,p+P(j*.051,-.119,-.218),p+P(j*.092,-.05,-.253),p+P(j*.073,-.061,-.474)],5)
            ribbon(pts,[q+X*.064*j for q in pts],'flag',None)

