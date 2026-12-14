"""Tileable basalt, fissure and hardwood grain channels for the Kapi highlands."""
import numpy as np
from PIL import Image
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'Assets/Resources'
rng=np.random.default_rng(433)
y,x=np.mgrid[:1024,:1024].astype('f')/1024
def n(k,l):
    a=rng.standard_normal((l,k),dtype='f')
    u=x*k; v=y*l
    i=u.astype(int); j=v.astype(int)
    u-=i; v-=j
    u*=u*(3-2*u);v*=v*(3-2*v)
    return ((1-u)*a[j,i]+u*a[j,(i+1)%k])*(1-v)+((1-u)*a[(j+1)%l,i]+u*a[(j+1)%l,(i+1)%k])*v
def fissure(k):
    u=x*k+.18*n(k,k)+.053*n(k*5,k*5)+.026*n(122,122)
    v=y*k+.18*n(k,k)+.053*n(k*5,k*5)+.026*n(122,122)
    i=np.floor(u).astype(int);j=np.floor(v).astype(int)
    points=rng.uniform(.03,.97,(k,k,2)).astype('f')
    near=second=np.ones_like(x)*10
    for a in [-1,0,1]:
        for b in [-1,0,1]:
            dx,dy=points[(i+a)%k,(j+b)%k].transpose(2,0,1)
            dist=np.hypot(i+a+dx-u,j+b+dy-v)
            second=np.minimum(second,np.maximum(near,dist))
            near=np.minimum(near,dist)
    return second-near
f=fissure(7);g=fissure(26)
crack=np.exp(-f*42)+.44*np.exp(-g*32)*np.clip(n(9,9)+.4,0,1)
grit=n(382,382)*.08+n(100,100)*.053+n(1024,1024)*.06
stone=.55+grit+.06*n(17,17)+.05*n(5,5)-crack*.4-.1*np.exp(-f*9)
wood=.52+.1*n(3,210)+.05*n(14,471)+.06*n(3,23)+.05*np.sin(6.283*y*67+2*n(3,12))+grit*.41
Image.fromarray((255*np.clip(np.stack([stone,crack,wood],-1),0,1)).astype('uint8')).save(out/'RidgeSurface.png')
