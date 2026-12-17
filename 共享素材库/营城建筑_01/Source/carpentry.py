from kit import *
F='02 · 斗栱与窗扇'
R='03 · 屋面'
T='04 · 脊饰'
G='05 · 台基'
L='06 · 庭景'
K='07 · 器物'
W='08 · 动件'
E='09 · 水与灯'
VINE='10 · 草木'
def ridge_curl(p,side=1,scale=1):
    with space(p):
        pts=[(-.4,0,0),(-.15,0,.03),(.025,0,.17),(.145,0,.42),(.11,0,.61),(-.04,0,.66),(-.092,0,.56),(-.04,0,.49)]
        path=multi([(x*side*scale,0,z*scale) for x,y,z in pts],3 if game else 5)
        tube(path,[scale*(.195*(1-(i/(len(path)-1))**1.26)+.023) for i in range(len(path))],'sea',12)
        for d in [-1,1]:
            if not low:
                tube([p+Y*d*(.025+.195*(1-(i/(len(path)-1))**1.26))*scale for i,p in enumerate(path)],.022*scale,'trim',6)
            oval((.02*side*scale,d*.185*scale,.22*scale),(.07*scale,.025*scale,.067*scale),'gilt',10,6)
        for i in range(3):
            tube(bez([(-.21*side*scale,0,.12*scale),(-.04*side*scale,d*.16,.27*scale),((-.38-i*.09)*side*scale,0,(.47-i*.075)*scale)],5),[.086*scale,.078*scale,.065*scale,.05*scale,.03*scale,.004*scale],'verdi',7)
def roof(tag,c,w,depth,rise,up=.52,hip=.61,tile=.242,orn=True):
    # Xieshan: the vertical gable ends at a sloping hipped skirt.
    a=w*.5;b=depth*.5
    t0=1-hip
    rr=a-b*hip
    def lift(x):
        return up*(.13*(abs(x)/a)**2+.87*max(0,(abs(x)-rr*.64)/(a-rr*.64))**2.4)
    def h(t,x):
        return rise*max(0,1-t)**1.58+.13*rise*(1-t)*t+lift(x)*(.66+.34*t)+.13*(abs(x)/a)**4
    def bound(t):return rr+max(t-t0,0)*b
    def at(s,x,t,z=0):return P(x,s*b*t,h(t,x)+z)
    def shoulder(s,t):return at(1,s*bound(t),t)
    with space(c):
        with part(tag+'_RoofDeck',R):
            for s in (-1,1):
                ts=list(sample(0,t0,4))+list(sample(t0,1,8))[1:]
                for z,m in [(0,'roof'),(-.136,'beam')]:
                    if game and z<0:continue
                    grid([[at(s,x,t,z) for x in sample(-bound(t),bound(t),16)] for t in ts],m,(s<0)^(z<0))
                    grid([[at(j,s*bound(t),t,z) for j in sample(-1,1,12)] for t in ts[4:]],m,(s>0)^(z<0))
                for i in (-1,1):
                    # The gable spans only the vertical section above the hip.
                    grid([[P(s*(rr-.07),i*b*t,z) for z in (h(t0,rr)-.16,h(t,rr)-.08)] for t in sample(0,t0,6)],'mahogany',s*i>0)
                    tube([at(i,s*rr,t,-.025) for t in sample(0,t0,6)],.13,'ridge',10)
                    tube([at(i,s*rr,t,-.155) for t in sample(0,t0,6)],.053,'ochre',8)
                    tube([at(i,s*bound(t),t,.098) for t in sample(t0,1,9)]+[P(s*(a+.14),i*(b+.14),h(1,a)+.26)],.134,'ridge',10)
                    tube([at(i,s*bound(t),t,.224) for t in sample(t0,1,9)]+[P(s*(a+.14),i*(b+.14),h(1,a)+.39)],.029,'bronze',6)
                    if not game:
                        for t in sample(.04,t0-.03,max(2,int(t0*b/.17))):
                            box((s*(rr-.022),i*t*b,(h(t,rr)+h(t0,rr))/2-.11),(.043,.055,max(.03,h(t,rr)-h(t0,rr))),'cedar')
                if not game:
                    for t in sample(.1,.96,6):
                        tube([at(s,x,t,-.16) for x in sample(-bound(t),bound(t),14)],.065,'beam',8)
        with part(tag+'_Clay',R):
            for side in (False,True):
                for s in (-1,1):
                    d=b if side else a
                    k=round(d*2/tile)
                    vals=list(sample(-d,d,k))
                    def left(x):return max(t0,abs(x)/b) if side else (0 if abs(x)<=rr else t0+(abs(x)-rr)/b)
                    def pt(x,t,z=0):
                        return at(x/(b*t),s*bound(t),t,z) if side else at(s,x,t,z)
                    direction=X*s if side else Y*s
                    for j,(x,x1) in enumerate(zip(vals,vals[1:])):
                        # Separate overlapping fired pans and cylindrical cover courses
                        tstart=max(left(x),left(x1))
                        if not game:
                            nt=max(1,round(b*(1-tstart)/.274))
                            for kk in range(nt):
                                t=tstart+(1-tstart)*kk/nt;u=t+(1-tstart)/nt
                                if u-t<.02:continue
                                m=choose(['roof','roof','roof2','roof3','roof','roof4','slate','roof2','roof'])
                                grid([[pt(q,timeoff,.014+off) for q in (x,x1)] for timeoff,off in [(t,0),(u,.025)]],m,(s<0)^side,False)
                                strip([pt(q,u,.04) for q in (x,x1)],[pt(q,u,.005) for q in (x,x1)],'slate',(s>0)^side)
                        if j==0:continue
                        ts=list(sample(left(x),1,max(2,int((1-left(x))*(5 if game else 13)))))
                        path=[pt(x,t,.054) for t in ts]
                        path.append(pt(x,1,.044)+direction*.076)
                        r=min(.082,tile*.301)
                        if not low or j%2==0:
                            tube(path,r,choose(['seam','seam','slate','eave','ridge']),8,False)
                        if not game:
                            tube([pt(x,t,-.165) for t in ts],.046,'oak',6)
                            for t in ts[1:-1]:
                                e=pt(x,t,.054)
                                f=pt(x,t+.005,.054)
                                cyl(e,f,r+.006,'eave',8)
                            p=path[-1]
                            cyl(p-direction*.022,p+direction*.027,r*1.13,'tileend',12)
                            cyl(p+direction*.028,p+direction*.033,r*.78,'ridge',10)
                            cyl(p+direction*.031,p+direction*.044,r*.31,'darkgold',8)
                        elif not low:
                            cyl(path[-2],path[-1]+direction*.012,r*1.09,'tileend',8)
                    for z,r,m in [(-.038,.075,'ridge'),(-.124,.05,'red'),(-.187,.026,'ochre'),(-.241,.047,'jade')]:
                        if low and z<-.12:continue
                        tube([pt(x,1,z) for x in vals],r,m,8)
        with part(tag+'_Crest',T):
            xs=list(sample(-rr,rr,24))
            for r,z,m in [(.174,.08,'ridge'),(.081,.24,'darkgold'),(.074,.3,'sea')]:
                tube([at(1,x,0,z) for x in xs],r,m,12)
            for s in (-1,1):
                if orn:ridge_curl(at(1,rr*s,0,.18),s,min(1,rise*.57))
                for d in [-1,1]:
                    p=at(d,a*s,1,.22)+P(s*.08,d*.08,0)
                    tip=p+P(s*.22,d*.22,.34)
                    tube(bez([p,p+P(.23*s,.23*d,.035),tip],6),[.133,.124,.111,.096,.068,.041,.009],'sea',10)
                    if orn:
                        tube([p-Z*.31,p-Z*.56],.014,'bronze',6)
                        lathe(p-Z*.7,[(0,.097),(.047,.066),(.108,.048),(.14,.015)],'br',10)
                        knot(p-Z*.737,.037,'gilt')
    return rr,rise+h(0,rr)-rise
def column(x,y,z,h,r=.153,paint='red'):
    lathe((x,y,z),[(0,r*1.5),(.11,r*1.5),(.16,r*1.25),(.23,r*1.17),(.29,r*1.36),(.33,r*1.15)],'granite',12)
    post(x,y,z+.31,h-.31,r,paint,16,r*.92)
    for dz,mm in [(.34,'iron'),(.41,'br'),(h-.42,'jade'),(h-.36,'ochre'),(h-.13,'darkgold')]:
        post(x,y,z+dz,.046,r*1.06,mm,12)
def bracket(x,y,z,scale=1):
    with space((x,y,z)):
        t=scale
        for i in range(3):
            w=.43+.30*i
            box((0,0,t*(.058+i*.174)),(.30*t,.30*t,.115*t),('jade','red','greenblue')[i])
            for ang in (0,pi/2):
                with space((0,0,0),ang):
                    box((0,0,t*(.128+i*.174)),(w*t,.146*t,.128*t),['greenblue','oldred','jade'][i])
                    for s in (-1,1):
                        box((s*t*w*.43,0,t*(.204+i*.174)),(.144*t,.176*t,.084*t),'ochre' if i!=1 else 'jade')
                        if not game:
                            box((s*t*w*.43,0,t*(.128+i*.174)),(.105*t,.153*t,.021*t),'gilt')
                            beam((s*t*w*.24,0,t*(.052+i*.174)),(s*t*w*.48,0,t*(.165+i*.174)),.116*t,.08*t,'red')
def rail(a,b,h=.86,style='red',stone=False):
    a,b=V(a),V(b);l=(a-b).length
    n=max(1,round(l/1.35))
    u=(b-a).normalized()
    m='slab' if stone else style
    for i in range(n+1):
        p=lerp(a,b,i/n)
        box(p+Z*h*.49,(.15,.15,h*.98),m)
        box(p+Z*h,(.196,.196,.097),'cream' if stone else 'jade')
        lathe(p+Z*(h+.044),[(0,.063),(.078,.089),(.118,.056),(.16,.023)],'stone' if stone else 'trim',8)
        if i==n:break
        q=lerp(a,b,(i+1)/n)
        for f,r in [(.13,.092),(.78,.063),(.939,.105)]:
            beam(p+Z*h*f,q+Z*h*f,.119,r,m if f!=.78 or stone else 'darkgold')
        if stone:
            beam(p+Z*h*.391,q+Z*h*.391,.088,.42,'pave')
            beam(p+Z*h*.42+u*.14,q+Z*h*.42-u*.14,.104,.23,'slab')
        else:
            for t in [.16,.29,.71,.84]:
                c=lerp(p,q,t)
                beam(c+Z*.13*h,c+Z*.78*h,.05,.05,m)
            A=lerp(p,q,.5)+Z*h*.45
            if not low:
                for f in (-1,1):
                    for s in (-1,1):
                        beam(A+u*.203*f,A+Z*h*.297*s,.047,.047,'ochre')
def window(p,width,height,glass='pane',style='oldred',dense=True,panels=2):
    with space(p):
        w=width;h=height
        if glass:box((0,.053,h*.5),(w,.047,h),glass)
        for s in [-1,1]:
            box((s*w*.5,0,h*.5),(.091,.13,h+.06),style)
        for t in [0,.18,.78,1]:
            box((0,0,t*h),(w+.066,.125,.079),style)
        n=panels
        for i in range(n):
            x0=-w*.5+w/n*i
            if i:box((x0,0,h*.5),(.058,.102,h),style)
            if low:continue
            xn=max(2,round(w/n/.179)) if dense else 3
            for j in range(1,xn):
                x=x0+w/n*j/xn
                box((x,.005,h*.5),(.025,.039,h),style)
            for t in [.088,.888]+([.35,.60] if dense else []):
                box((x0+w*.5/n,.007,t*h),(w/n,.041,.028),style)
            if not game:
                for t in [.09,.89]:
                    box((x0+w*.5/n,-.014,t*h),(.063,.04,.077),'trim')
def shell(tag,x,y,z,w,d,h,n,side_n=2,opened=False,light='warm',style='red',sides='solid',e=.0):
    # h is to roof deck at the eave.
    with space((x,y,z)):
        with part(tag+'_Frame',bv=.012):
            box((0,0,.018),(w+.52,d+.51,.18),'oak2')
            for i in range(n+1):
                for j in range(side_n+1):
                    if i not in (0,n) and j not in (0,side_n): continue
                    if tag=='Hall' and j==0 and i==1:continue
                    u=w*(i/n-.5);v=d*(j/side_n-.5)
                    column(u,v,.08,h-.28,.145,style)
                    if j==side_n and i<n:
                        box((u+w/n*.5,v,h*.5),(w/n,.14,h-.18),'plaster')
            for angle,l,deep,count in [(0,w,d,n),(pi,w,d,n),(pi*.5,d,w,side_n),(-pi*.5,d,w,side_n)]:
                with space(O,angle):
                    for dz,wd,ht,m in [(-.52,.26,.19,'mahogany'),(-.41,.277,.048,'ochre'),(-.328,.256,.11,'fjord'),(-.199,.255,.15,'beam')]:
                        box((0,-deep*.5,h+dz),(l+.51,wd,ht),m)
                    if angle!=0 and angle!=pi and sides=='solid':
                        box((0,-deep*.5+.077,h*.5),(l,.105,h-.13),'plaster')
                    for i in range(count):
                        u=l*((i+.5)/count-.5)
                        if angle==pi or (angle!=0 and sides=='solid'):
                            box((u,-deep*.5,.516),(l/count-.1,.185,.84),'oldred')
                            box((u,-deep*.5-.018,.96),(l/count-.092,.222,.092),'cedar')
                        box((u,-deep*.5-.145,h-.529),(l/count-.185,.035,.129),'jade')
                        if not low:
                            for a in range(-2,3):
                                box((u+a*.181,-deep*.5-.169,h-.52),(.089,.029,.087),'trim',rotate(.785,'Y'))
        with part(tag+'_Dougong',F):
            for i in range(n+1):
                for j in range(side_n+1):
                    if i in (0,n) or j in (0,side_n):
                        bracket(w*(i/n-.5),d*(j/side_n-.5),h-.79,.87)
        with part(tag+'_Windows',F):
            for angle,l,deep,count in [(0,w,d,n),(pi,d,d,0),(pi*.5,d,w,side_n),(-pi*.5,d,w,side_n)]:
                with space(O,angle):
                    for i in range(count):
                        u=l*((i+.5)/count-.5)
                        if angle==0 and (opened==True or (isinstance(opened,tuple) and i in opened)):continue
                        if angle!=0 and sides=='open':continue
                        if angle==0 or sides=='window':box((u,-deep*.5,.528),(l/count-.155,.136,.87),'oldred')
                        if angle!=0 and sides=='solid':
                            window((u,-deep*.5-.138,1.24),l/count*.68,h-2.11,light,style)
                        else:window((u,-deep*.5-.083,.97),l/count-.23,h-1.64,light,style)
def pave(x,y,w,d,z,step=.67,colors=('paving','pave','pave2','granite'),base='mortar'):
    box((x,y,z-.145),(w-.006,d-.006,.211),base)
    rows=max(1,round(d/(step*.59)));dh=d/rows
    for j in range(rows):
        cols=max(1,round(w/step))
        pts=[0]+[(k+(.39 if j%2 else 0)+U(-.081,.08))*w/cols for k in range(1,cols)]+[w]
        for a,b in zip(pts,pts[1:]):
            box((x-w/2+(a+b)/2,y-d/2+(j+.5)*dh,z-.06+U(-.005,.005)),(b-a-.015,dh-.011,.12),choose(colors))
def stairs(x,y,w,z0,z1,k,depth=.35):
    for j in range(k):
        h=(z1-z0)*(1-j/k)
        box((x,y-depth*(j+.5),z0+h*.5),(w,depth+.002,h),'stone')
        box((x,y-depth*(j+.5)-.016,z0+h-.042),(w+.076,depth+.061,.089),'slab')
def stonewall(a,b,bottom,high,step=.87):
    a,b=V(a),V(b)
    n=max(1,int((b-a).length/step))
    for i in range(n):
        p,q=lerp(a,b,(i+.009)/n),lerp(a,b,(i+.991)/n)
        beam(p+Z*(bottom+high*.5),q+Z*(bottom+high*.5),.256,high,choose(['stone','cliff','paving','crag']))
        beam(p+Z*(bottom+high),q+Z*(bottom+high),.316,.101,'pave2')
def paving(tag,c,w,d,z=0):
    with part(tag,G,bv=.014):
        box((*c,z-.315),(w-.06,d-.06,.42),'cliff')
        pave(*c,w,d,z)
