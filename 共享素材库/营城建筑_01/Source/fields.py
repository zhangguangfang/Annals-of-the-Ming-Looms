"""Generate seamless surface fields from analytic periodic functions.
Run in the tools Python. No source images are read by this generator.
R = luminance multiplier, G = signed height remapped, B = roughness, A = 1.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
import zlib,struct
d=Path(__file__).resolve().parents[1]/'Maps'
d.mkdir(exist_ok=True)
n=768
rng=np.random.default_rng(1396)
y,x=np.mgrid[:n,:n].astype(np.float32)/n
def noise(nx,ny=None,xx=x,yy=y):
    ny=ny or nx
    a=rng.normal(size=(ny,nx)).astype(np.float32)
    return map_coordinates(a,[yy*ny,xx*nx],mode='grid-wrap',order=3,prefilter=True)
def fract(start=4,it=7,p=.60):
    return sum(noise(start*2**i)*p**i for i in range(it))
def chunk(t,arr):
    return struct.pack('>I',len(arr))+t+arr+struct.pack('>I',zlib.crc32(t+arr))
def write(name,c,h,r):
    im=np.stack([np.clip(v,0,1)*255 for v in (c,h,r)],axis=-1).astype('u1')
    dat=b''.join(b'\0'+row.tobytes() for row in im)
    png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',n,n,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(dat,6))+chunk(b'IEND',b'')
    (d/(name+'.png')).write_bytes(png)
    print(name,len(png))
F=fract()
V=fract(10,6,.81)
M=fract(3,8,.77)
s=rng.normal(size=x.shape)
# U runs with the tree. Deflect the annual rings around elliptical knots.
t=y+.008*noise(3,6)+.003*noise(7,14)
core=x*0
for i in range(15):
    u=(x-rng.random()+.5)%1-.5
    v=(y-rng.random()+.5)%1-.5
    rr=(u/.092)**2+(v/.024)**2
    t-=v*np.exp(-rr*.66)*.88
    core+=np.exp(-rr*7)
groove=noise(13,195,x,t)
stri=noise(23,440,x,t)
ring=(np.cos(2*np.pi*(t*77+.48*noise(4,27,x,t)))+.85*noise(4,80,x,t))
tone=noise(4,22,x,t)
split=np.clip((noise(10,312,x,t)+.22*groove-1.18)*2.2,0,1)
a=.060*tone+.067*groove+.043*stri+.045*ring+.019*V-.187*split-.32*core+.023*s
write('elm',.72+a,.56+a+.042*stri-.13*split,.60-.44*a+.042*V)
pits=np.clip((V+.42*s-2.2)*1.7,0,1)
edge=np.exp(-np.abs(M+.12)*14)
write('rock',.725+.069*M+.024*V-.18*pits+.038*s-.055*edge,.51+.026*F+.043*V-.23*pits+.064*s-.06*edge,.81+.042*V+.037*s)
fleck=np.clip((-M*1.6+V-2.2)*.84,0,1)
write('tile',.71+.067*M+.017*s+.034*V+.114*fleck,.47+.052*V+.067*fleck+.022*s,.61+.076*F+.052*V+.099*fleck)
write('bronze',.686+.066*M+.042*V-.197*fleck+.037*s,.5+.031*V-.091*fleck+.017*s,.41+.074*V+.060*F+.18*fleck)
warp=np.sin(x*162*2*np.pi)*np.sin(y*178*2*np.pi)
write('silk',.77+.055*warp+.034*F+.026*V+.021*s,.51+.20*warp+.064*s,.69+.095*warp+.02*F)
q=fract(6,5,.72)
w=(np.sin((x*19+q*.41)*2*np.pi)+np.cos((x*12+y*3+F*.24)*2*np.pi))*.14
write('ripples',.83+w*.28+.03*M,.5+w*.58+.085*M+.015*V,.167+w*.18+.022*V)
# A small neutral all-surface map for ordinary glTF viewers. The three
# packed relief bands in cityfield are used by the game shader.
n=384
grey=np.clip(.917+.39*a[::2,::2]+.016*M[::2,::2]+.009*s[::2,::2],.59,1)
write('grain',grey,grey,grey)
write('cityfield',(.53+a*1.23)[::2,::2],(.5+.085*M+.052*V-.18*pits)[::2,::2],(.58+.057*V+w*.64)[::2,::2])
