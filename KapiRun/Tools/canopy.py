"""Generate periodic multi-scale material data and the cutout canopy field."""
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parents[1]/'Assets/Resources'
rng=np.random.default_rng(719)
N=512
def value(nx,ny):
    a=rng.random((ny,nx))
    y,x=np.mgrid[0:N,0:N]/N
    x*=nx;y*=ny
    i=x.astype(int);j=y.astype(int)
    u=x-i;v=y-j
    u=u*u*(3-2*u);v=v*v*(3-2*v)
    return ((1-u)*a[j,i]+u*a[j,(i+1)%nx])*(1-v)+((1-u)*a[(j+1)%ny,i]+u*a[(j+1)%ny,(i+1)%nx])*v
def fbm(f):
    return sum(value(round(n*f),n)*w for n,w in [(4,.26),(9,.24),(19,.18),(41,.15),(93,.10),(190,.07)])
fine=rng.random((N,N))
rough=(fbm(1)-.5)*1.75+.5
bark=(sum(value(n,n//6)*w for n,w in [(31,.35),(87,.24),(158,.21),(240,.2)])-.5)*1.5+.5
shade=(fbm(1.25)-.5)*2+.5
weave=np.stack((fine,rough,shade,bark),axis=2)
(root/'Grain.bytes').write_bytes(np.clip(weave*255,0,255).astype('u1').tobytes())
# A bough of lanceolate leaves with individual tips, veins, shading and branching stems.
patch=np.zeros((N,N,4),float)
def draw(a,b,w,color,stem=False):
    lo=np.maximum(0,(np.minimum(a,b)-w-1).astype(int))
    hi=np.minimum(N,(np.maximum(a,b)+w+2).astype(int))
    if np.any(lo>=hi): return
    sl=np.s_[lo[1]:hi[1],lo[0]:hi[0]]
    y,x=np.mgrid[sl]
    dx,dy=b-a
    l=np.hypot(dx,dy)
    t=((x-a[0])*dx+(y-a[1])*dy)/(l*l)
    d=((x-a[0])*dy-(y-a[1])*dx)/l
    if not stem:d+=np.sin(t*np.pi)*w*rng.uniform(-.5,.5)
    r=np.maximum(0,np.sin(np.pi*np.clip(t,0,1)))**.76
    mask=(t>=0)&(t<=1)&(abs(d)<(w if stem else w*r))
    light=.67+.35*t+.14*(d>0)+.14*(abs(d)<.65)
    px=patch[sl]
    px[mask,:3]=light[mask,None]*color
    px[mask,3]=255
def branch(a,angle,length,level):
    b=a+np.array([np.sin(angle),np.cos(angle)])*length
    draw(a,b,level*1.13+.6,np.array([84,65,36]),True)
    for k in range(8 if level==0 else 5):
        center=a+(b-a)*(.23+.76*(k/(7 if level==0 else 4)))
        direction=angle+(-1)**k*rng.uniform(.48,1.19)
        if level:
            branch(center,direction,length*rng.uniform(.50,.70),level-1)
        else:
            tip=center+np.array([np.sin(direction),np.cos(direction)])*rng.uniform(23,53)
            draw(center,tip,rng.uniform(6,13),np.array([126,174,70])*rng.uniform(.56,1.28))
for i in range(5):branch(np.array([256.,4.]),(i-2)*.425,rng.uniform(158,218),2)
patch[:,:,:3]*=1+.22*(fine[:,:,None]-.5)
(root/'Bough.bytes').write_bytes(np.clip(patch,0,255).astype('u1').tobytes())
