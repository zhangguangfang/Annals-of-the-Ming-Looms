"""Masonry, repair patches and district-specific environmental finishing."""
from garden import *
def facing(a,b,high=.02,rain=False):
    a=V(a);b=V(b)
    run=b-a
    out=norm(run.cross(Z))
    length=run.length
    h=(high+.528)/2
    for row in range(2):
        bottom=-.526+row*h
        n=max(1,int(round(length/(.952 if row else .807))))
        pts=[0]+[(j+(.347 if row else 0)+U(-.133,.143))/n for j in range(1,n)]+[1]
        for i,(p,q) in enumerate(zip(pts,pts[1:])):
            u=a+run*p;v=a+run*q
            t=norm(v-u)
            bias=out*U(-.006,.016)+Z*(bottom+h*.5)
            m=choose(['stone','patina','granite','cliff','ash','cliff'] if row else ['cliff','crag','pondwall','cliff','stone'])
            if rain:m=choose(['stone','pondwall','cliff','crag','patina'])
            beam(u+bias+t*.008,v+bias-t*.008,.113,h-.009,m)
            if game:continue
            if row==0 and U(0,1)<.56:
                c=lerp(u,v,U(.15,.88))+out*.066+Z*(-.264)
                for j in range(8):
                    x=c+t*U(-.137,.137)
                    stone(x,(U(.014,.055),.021,U(.017,.049)),choose(['moss','crag','fern','stone']),5)
def finish():
    # Run counter-clockwise with front edge first.
    if low:return
    with part('StoneCourses',G,bv=.012):
        if key=='A':
            for x0,x1 in [(-5.763,2.331),(5.017,5.784)]:
                facing((x0,-5.711,0),(x1,-5.711,0),.017)
                facing((x1,5.711,0),(x0,5.711,0),.017)
            for s,x in [(-1,-5.76),(1,5.784)]:facing((x,-s*5.71,0),(x,s*5.71,0),.023)
        else:
            x0,x1,y,h=(-5.753,5.753,5.757,-.023) if key=='B' else (-5.677,4.464,5.653,-.023)
            p=[P(x0,-y,0),P(x1,-y,0),P(x1,y,0),P(x0,y,0)]
            for i in range(4):
                if key=='C' and i==1:continue
                facing(p[i],p[(i+1)%4],h,key=='C')
    if key=='A':waterworks()
    elif key=='B':autumn()
    else:quay()
def waterworks():
    with part('BambooBench',K,bv=.006):
        with space((-1.858,-2.356,.121),.125):
            table((0,-.581,0),1.09,.488,.757,'walnut')
            for i in [-1,0,1]:
                y=-.577+i*.117
                cyl((-.377,y,.817),(.42,y,.817),.052,'bamboo',10)
                cyl((.421,y,.817),(.425,y,.817),.033,'dark',9)
                for x in [-.273,.259]:cyl((x,y,.817),(x+.022,y,.817),.056,'cane',10)
            for a in [-.211,.173]:box((a,-.558,.876),(.056,.323,.021),'rope2')
            for i in range(4):
                z=.12+i*.101
                cyl((-.52,-.615,z),(.412,-.615,z),.047,'bamboo',9)
    with part('Waterline',L):
        for x,s in [(2.53,1),(4.832,-1)]:
            for i in range(24 if not game else 9):
                y=U(-5.486,5.49)
                if abs(y+.521)<1.39:continue
                c=P(x,y,.031)
                stone(c,(U(.066,.134),U(.064,.191),U(.048,.117)),choose(['moss','olive','grove','pondwall']),6)
                if not game:
                    for j in range(6):
                        p=c+Y*U(-.151,.151)+Z*.032
                        leaf(p,P(.12*s,U(-.091,.091),U(-.057,.24)),.016,choose(['fern','green','sage','moss']),.062)
        for line in [-5.272,-2.266]:
            for i in range(4 if not game else 2):
                p=P(-5.413+i*.61,line,.334)
                tuft(p,.241)
        for i in range(8 if game else 32):
            p=P(U(4.899,5.143),U(-5.342,-2.316),.233)
            tuft(p,U(.108,.301))
    with part('PaddleFoam',E):
        for i in range(16 if game else 89):
            p=P(U(3.236,4.311),U(-1.971,-1.427),U(.006,.077))
            r=U(.013,.052)
            oval(p,(r,r*U(1.04,2.92),r*U(.424,1.12)),choose(['foam','mist','water','ripple']),7,4)
        for i in range(3 if game else 7):
            p=P(3.742,-1.374,-.023)
            tube([p+P(.54*cos(t),-.541*sin(t)-.062*i,.017+.021*sin(t*6+i)) for t in sample(.126,pi-.233,17)],.011,'foam' if i%2 else 'mist',5)
def autumn():
    with part('Osmanthus',L):
        for p,r in [((4.975,1.168,1.069),.456),((-4.658,-4.661,.066),.368)]:
            p=V(p)
            basin(p,r,False)
            b=p+Z*r
            for i in range(5):
                a=i*2.4;d=P(cos(a),sin(a),0)
                mid=b+d*U(.056,.16)+Z*.398
                q=b+d*U(.311,.619)+Z*U(.81,1.62)
                tube([b,mid,q],[.033,.022,.009],'bark',7)
                for j in range(8 if not game else 4):
                    t=(j+1)/8
                    u=P(cos(2.417*j),sin(2.417*j),.26)
                    s=lerp(mid,q,t)
                    m=s+u*.287+Z*U(.082,.314)
                    tube([s,m],[.011,.004],'bark2',5)
                    for l in range(6 if not game else 2):
                        a1=l*2.418;t1=P(cos(a1),sin(a1),U(-.386,.678))
                        v=lerp(s,m,U(.463,1.))
                        leaf(v,t1*U(.091,.164),.036,choose(['leaf','olive','fern','rustleaf','goldrice','sage']),.049,U(-1,1))
                        if l%2==0:knot(v+Z*.026,.028,'wheat')
        if not game:
            for i in range(4):
                y=-2.134+i*.743
                p=P(4.989,y,.307)
                ring(p,Z,.134+i*.029,.005,'ripple',24,5,(.31,2.741))
            scatter(.117,-4.816,8.916,1.346,.061,133)
    with part('ReadingStand',K):
        p=P(-3.972,-1.531,.995)
        table(p,.723,1.157,.69,'walnut')
        with space(p+Z*.69,pi*.5):
            for i in range(4):
                box((-.231,.096,.027+i*.053),(.363,.231,.054),'book2' if i%2 else 'inkblue')
                box((-.234,-.015,.027+i*.053),(.302,.018,.041),'paper')
            for i in range(4):
                cyl((.078+.096*i,-.212,.062),(.078+.096*i,.207,.062),.05,'linen',9)
                cyl((.078+.096*i,.016,.062),(.078+.096*i,.057,.062),.053,'cord',9)
def quay():
    with part('Mooring',K,bv=.006):
        for y in [-4.592,3.969]:
            post(4.568,y,.162,.557,.131,'wet',12)
            post(4.568,y,.703,.035,.142,'metal',12)
            for i in range(4):ring((4.568,y,.346+.048*i),Z,.154,.024,'rope2',16,5)
            for i in range(3):
                ring((4.013,y-.356,.124+.028*i),Z,.242-i*.017,.024,'rope',17,5)
            tube(bez([(4.451,y,.371),(4.341,y-.139,.576),(4.225,y-.386,.142),(4.089,y-.603,.124)],10),.021,'rope',5)
    with part('LotusFerry',L):
        for i in range(9 if not game else 4):
            p=P(U(4.871,5.632),U(2.731,5.071),-.059)
            post(p.x,p.y,p.z,.029,U(.097,.178),'fern' if i%3 else 'leaf',11)
            if i%4==0:
                for j in range(8):
                    a=j*pi/4
                    leaf(p+Z*.024,P(cos(a)*.113,sin(a)*.113,.112),.041,'bloom',.016,a*.1)
                knot(p+Z*.083,.03,'goldrice')
        for i in range(13 if game else 42):
            p=P(U(4.352,4.443),U(-5.341,-1.991),.149)
            tuft(p,U(.079,.141))

