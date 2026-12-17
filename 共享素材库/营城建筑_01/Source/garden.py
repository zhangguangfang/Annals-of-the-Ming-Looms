from carpentry import *
def twig(p,delta,w,mm='bark',bias=0):
    q=V(p);d=V(delta);k=5 if not game else 3
    l=q+d+P(U(-.09,.09),U(-.09,.09),0)
    pts=bez([q,q+d*.56+P(U(-.184,.184),U(-.154,.154),bias),l],k)
    tube(pts,list(sample(w,.39*w,k)),mm,6)
    return l
def leaf(p,d,sz,col,droop=-.003,theta=0,fold=False):
    p=V(p)
    d=V(d); u=d.normalized()
    s=u.cross(Z)
    if s.length<.018:s=X
    s=Quaternion(u,theta)@s.normalized()*sz
    e=p+d*.428+Z*droop
    h=p+d
    if game or not fold:fc([p,e+s,h,e-s],[(0,1,2),(0,2,3)],col)
    else:fc([p,e+s,h,e-s,e+Z*sz*.54],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],col)
def willow(p,z=1):
    # Smooth trunk forks carry cascading whips. Separate leaves project varied shadows.
    with space(p):
        pts=multi([O,(.075,.08,.64*z),(-.21,.11,1.89*z),(-.39,.015,2.76*z),(-.03,.12,3.6*z),(.09,.15,4.65*z),(-.15,.22,5.06*z)],4)
        tube(pts,[.328*(1-i/len(pts))**.76+.043 for i in range(len(pts))],'bark',12)
        for f in range(9):
            a=f*2.4;d=P(cos(a),sin(a),0)
            tube(bez([Z*.72,Z*.134+d*.12,d*U(.36,.738)],5),list(sample(.129,.018,5)),'bark2',8)
        tips=[]
        for k in range(10):
            a=k*2.399;d=P(cos(a),sin(a),0)
            q=pts[(k*3)%17+7]
            r=q+d*U(.66,1.61)+Z*U(1.24,2.19)
            if r.y<-.63 and r.z<4.29:r.y=.04
            path=multi([q,q+d*.374+Z*.447,q+d*.731+Z*1.316,r+Z*.069],3)
            tube(path,list(sample(.143-.003*k,.05,9)),'bark2',9)
            for j in range(4 if not game else 3):
                b=a+U(-1.36,1.36)
                v=P(cos(b),sin(b),0)
                e=twig(path[6+j],v*U(.432,1.142)+Z*U(.198,.81),.044,'bark2',.327)
                tips.append(e)
                if not game:
                    twig(path[6+j],v*.28+Z*.28,.023,'bark3',.186)
        for p in tips:
            for j in range(6 if not game else (2 if low else 3)):
                a=U(0,pi2);d=P(cos(a),sin(a),0)
                l=U(.68,2.585)
                p1=p+d*U(.15,.488)
                q=p1-Z*l+P(.187,.022,0)
                k=14 if not game else (5 if low else 8)
                path=bez([p,p1+Z*.206,p1-Z*l*.726,q],k)
                if not low:tube(path,list(sample(.013,.004,k)),'olive',4)
                for i in range(1,k+1):
                    a+=2.418
                    dc=P(cos(a),sin(a),0)
                    m=choose(['olive','liu','willow','leaf','light'] if j%2 else ['leaf','olive','green','sage'])
                    for s in [-1,1]:
                        delta=s*dc*U(.094,.244)-Z*U(.14,.341)
                        leaf(path[i],delta,U(.026,.058)*(1.62 if game else 1),m,.046,U(-1,1))
def stone(p,r,col='cliff',n=7):
    x,y,z=r
    vs=[];fs=[]
    if game:n=5
    for i,(t,f) in enumerate([(-.31,.74),(.31,1),(.76,.866),(1,.48)]):
        for j in range(n):
            a=j*pi2/n+.19*i
            vs.append(V(p)+P(x*(cos(a)*f*U(.85,1.168)+t*.236),y*sin(a)*f*U(.858,1.12),z*(t+U(-.139,.084))))
            if i:
                h=(i-1)*n+j;k=(i-1)*n+(j+1)%n
                fs.extend([(h,k,k+n),(h,k+n,h+n)])
    fs.extend([tuple(range(n*3,n*4)),tuple(reversed(range(n)))])
    fc(vs,fs,col)
def shrub(p,r,flowers=0,green=False):
    p=V(p)
    for j in range(13 if not game else 5):
        a=j*2.44;d=P(cos(a),sin(a),0)
        b=p+d*r*U(.22,.91)
        mh=U(.32,.92)*r
        t=b+Z*mh+d*mh*.31
        if not game:tube([b,t],.007,'green',3)
        l=6 if not game else 3
        for i in range(l):
            k=U(0,pi2)
            dr=P(cos(k),sin(k),0)*r*U(.255,.653)+Z*U(.117,.592)*r
            c=choose(['grove','pine2','fern','leaf'] if green else ['sage','light','leaf','olive','willow'])
            leaf(lerp(b,t,U(.122,.91)),dr,r*U(.083,.148),c,mh*.24,U(-1.16,1.16),True)
        if flowers and j%3==0:
            if not game:
                for a in sample(0,pi2*.8,4):
                    leaf(t,P(cos(a),sin(a),U(-.31,.723))*.075,.033,flowers,.018,0)
            knot(t,.024 if not game else .061,'seed' if not game else flowers)
def tuft(p,r=.217):
    p=V(p)
    for j in range(9 if not game else 4):
        a=U(0,pi2);u=P(cos(a),sin(a),0)
        leaf(p+u*r*.26,u*r*U(.39,.96)+Z*r*U(.41,1.64),r*U(.046,.096),choose(['olive','sage','fern','leaf']),r*.39,U(-.54,.54))
def scatter(x,y,w,d,z,n):
    for j in range(n if not game else n//5):
        a=U(0,pi2)
        p=P(x+U(-.5,.5)*w,y+U(-.5,.5)*d,z+U(.002,.018))
        leaf(p,P(cos(a),sin(a),.046)*U(.059,.173),U(.011,.048),choose(['rustleaf','wheat','olive','sage','goldrice','moss']),.014)
def mossline(a,b,count=30):
    if low:return
    a,b=V(a),V(b)
    for i in range(count if not game else count//3):
        p=lerp(a,b,U(0,1))
        if i%3==0:tuft(p,U(.045,.229))
        else:stone(p,(U(.047,.19),U(.067,.162),U(.011,.038)),choose(['moss','olive','granite','pave','patina','fern']),5)
def boulder(p,s=.8):
    p=V(p)
    for i in range(5):
        t=i*pi2/5
        a=P(cos(t),sin(t),0)
        q=p+a*.212*s
        stone(q,(.29*s,.334*s,U(.216,.7)*s),choose(['crag','cliff','stone','patina']))
        shrub(q+a*.212*s,.274*s,'bloom' if i==2 else 0)
def lantern(p,s=.8,style='lampred',tassel=True):
    with space(p):
        post(0,0,-.176*s,.181*s,.011*s,'metal',6)
        profile=[(-.791,.082),(-.738,.174),(-.622,.236),(-.404,.236),(-.267,.172),(-.228,.071)]
        lathe(O,[(z*s,r*s) for z,r in profile],style,18)
        for z in [-.789,-.223]:
            post(0,0,z*s-.03*s,.063*s,.129*s,'iron',10)
            post(0,0,z*s-.013*s,.017*s,.137*s,'gilt',10)
        if not game:
            for a in sample(0,pi2*11/12,11):
                tube([P(cos(a)*r,sin(a)*r,z)*s for z,r in profile],.0056*s,'darkgold',4)
            for z,r in profile[1:-1]:ring((0,0,z*s),Z,r*s,.007*s,'ochre',16,4)
        if tassel:
            knot((0,0,-.834*s),.052*s,'trim')
            post(0,0,-1.121*s,.25*s,.044*s,'ribbon',8,.023*s)
def crock(p,r=.284,m='jar',cover=True):
    x,y,z=p
    lathe(p,[(a*r,b*r) for a,b in [(0,.621),(.096,.714),(.51,.902),(1.06,1),(1.341,.898),(1.689,.462),(1.82,.432),(1.93,.538),(1.985,.516)]],m,16)
    post(x,y,z+1.07*r,.067*r,r*1.026,'ochre' if m!='jar' else 'bronze',16)
    if cover:
        lathe(p,[(a*r,b*r) for a,b in [(1.652,.729),(1.869,.519),(2.003,.641),(2.07,.384)]],'redcloth',12)
        ring((x,y,z+r*1.839),Z,.628*r,.024,'rope',16,5)
    else:post(x,y,z+1.991*r,.004,r*.432,'soot',12)
def basin(p,s,plant=True):
    x,y,z=p
    lathe(p,[(a*s,b*s) for a,b in [(0,.75),(.722,1.02),(.881,1.08),(1,1.08)]],'pottery',16)
    post(x,y,z+s*1.012,.024,s*.958,'soil',16)
    if plant:shrub(P(x,y,z+s),s*.979,'petal')
def stool(p,s=.468):
    x,y,z=p
    box((x,y,z+s),(s*.867,s*.867,.08),'oak')
    for a in [-1,1]:
        for b in [-1,1]:beam((x+s*.397*a,y+s*.397*b,z),(x+s*.288*a,y+s*.288*b,z+s),.056,.057,'walnut')
def table(p,w,d,h,m='wood'):
    with space(p):
        box((0,0,h-.06),(w,d,.103),m)
        box((0,0,h-.135),(w-.127,d-.127,.067),'mahogany')
        for a in [-1,1]:
            for b in [-1,1]:
                x=(w/2-.112)*a;y=(d/2-.109)*b
                box((x,y,h*.46),(.079,.079,h*.92),'beam')
                box((x,y,.092),(.095,.095,.159),'bronze')
                if not game:beam((x,y,h*.53),(x-a*.16,y,h-.102),.047,.051,m)
            beam(((w/2-.113)*a,-d*.5+.083,.171),((w/2-.113)*a,d*.5-.083,.171),.047,.048,'oak2')

