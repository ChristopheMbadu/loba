"""Bake our own volcanic relief, directional occlusion and material maps in world metres."""
from pathlib import Path
import numpy as np
from PIL import Image
out=Path(__file__).resolve().parents[1]/'Assets/Resources'
N=1024
z,x=np.mgrid[0:N,0:N].astype('f')/(N-1)
x=x*168-84;z=145-114*z
def noise(x,y,size):
    grid=rng.standard_normal((512,512),dtype='f')
    u=x/size;v=y/size
    a=np.floor(u).astype(int);b=np.floor(v).astype(int)
    u=(u-a).astype('f');v=(v-b).astype('f')
    u=u*u*(3-2*u);v=v*v*(3-2*v)
    return (1-v)*((1-u)*grid[b%512,a%512]+u*grid[b%512,(a+1)%512])+v*((1-u)*grid[(b+1)%512,a%512]+u*grid[(b+1)%512,(a+1)%512])
def sat(v):return np.clip(v,0,1)
def ramp(a,b,x):
    t=sat((x-a)/(b-a));return t*t*(3-2*t)
def mix(a,b,k):
    a=np.asarray(a,'f');b=np.asarray(b,'f')
    return a+(b-a)*k[...,None]
def bake(hot):
    global rng
    rng=np.random.default_rng(671 if hot else 702)
    u=x+1.4*noise(x,z,8)+.38*noise(x,z,2.5)
    v=z+1.1*noise(x,z,9)
    crags=sum((.6-np.abs(noise(u,v,s)))*s**.72 for s in [9,4,2,1,.5,.24])
    grit=noise(x,z,.195)
    h=np.zeros_like(x)-6
    peaks=[(0,98,42,1.08),(-42,118,36,.95),(53,131,33,.8)] if hot else [(6,102,45,.94),(-24,117,40,.92),(35,126,46,1.18),(-51,115,31,.72)]
    for i,(cx,cz,height,slope) in enumerate(peaks):
        dx=u-cx;dz=v-cz
        r=np.hypot(dx,dz)
        a=np.arctan2(dx,-dz)+.042*noise(u,v,6)
        ribs=np.abs(np.sin(16*a+2*np.sin(a*7)))**.65 + .42*np.sin(33*a)+.22*np.cos(57*a)
        m=height-slope*r+(.34*crags+(ribs-.66)*r*.14)*ramp(0,10,r)
        if i==0 and hot:
            m=np.minimum(m,34+.64*noise(x,z,3)+.16*crags-6*ramp(7,2,r))
        h=np.maximum(m,h)
    shoulder=(np.abs(x)-3)*.45+noise(u,v,12)*2.4+crags*.37+2
    h=np.maximum(h,shoulder*ramp(116,61,z)-2)
    h+=grit*(.064 if hot else .13)
    h*=ramp(31,50,z)
    h-=5*ramp(46,31,z)
    gy,gx=np.gradient(h,-114/(N-1),168/(N-1))
    norm=np.sqrt(1+gx*gx+gy*gy)
    light=sat((.82*gx-.19*gy+.49)/norm)
    shadow=np.zeros_like(h)
    for j in [2,4,7,11,17,23,31,44,58,77,104,135,172,213]:
        shadow=np.maximum(shadow,sat((np.roll(h,(int(j*.3),j),(0,1))-h-j*.079)/(1+.013*j)))
    surface=noise(u,v,1.4)+grit*.48
    if hot:
        color=mix([27,23,37],[103,66,59],sat(.44+surface*.26))
        color+=mix([69,32,12],[202,135,67],sat(.56+surface*.29))*(light*(1-shadow))[...,None]
        flow=np.abs(np.sin((x-1.4*noise(x,z,4)+.4*surface)*.38+2*np.sin(z*.19)))
        fire=(ramp(.108,.014,flow)*ramp(11,29,h)*ramp(22,3,np.abs(x))+ramp(31,34,h)*.84)*ramp(104,99,z)
        color+=fire[...,None]*[246,77,7]
        color=mix(color,[255,107,54],ramp(26,40,h)*ramp(24,4,np.abs(x))*.62)
        fog=[225,125,95]
    else:
        plant=sat((1/norm-.41)*3+surface*.26)
        color=mix([46,53,65],[13,62,55],plant)
        color+=mix([142,116,87],[114,141,42],plant)*(light*(1-shadow))[...,None]
        color+=grit[...,None]*6
        fog=[174,212,211]
    depth=.08+.34*ramp(55,135,z)+.57*ramp(21,2,h+noise(x,z,6)*2)
    color=mix(color,fog,sat(depth))
    name='Caldera' if hot else 'Massif'
    Image.fromarray(np.clip(color,0,255).astype('uint8')).save(out/(name+'.png'))
    # 257 columns and 193 rows, plus a second index stride for the mobile LOD.
    mesh=h[np.ix_(np.round(np.linspace(N-1,0,193)).astype(int),np.round(np.linspace(0,N-1,257)).astype(int))]
    (mesh*512).round().astype('<i2').tofile(out/(name+'Height.bytes'))
    print(name,mesh.min(),mesh.max())
for hot in [True,False]:bake(hot)
