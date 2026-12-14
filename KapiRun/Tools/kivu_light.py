"""Bake a tileable irradiance field by concentrating rays through a periodic wave surface."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageFilter
n=1536
y,x=np.mgrid[0:n,0:n].astype('f')/n
rng=np.random.default_rng(924)
dx,dy=np.zeros_like(x),np.zeros_like(y)
for j in range(31):
    a,b=rng.integers(-9,10,2)
    freq=max(1,np.hypot(a,b))
    tilt=np.cos(2*np.pi*(a*x+b*y+rng.random()))*.009/(1+.001*freq**3)
    dx+=tilt*a/freq
    dy+=tilt*b/freq
idx=(np.floor((y+dy)*n).astype(int)%n)*n+np.floor((x+dx)*n).astype(int)%n
power=np.bincount(idx.ravel(),minlength=n*n).reshape(n,n)
img=Image.fromarray((np.clip(power,0,15)*17).astype('uint8')).filter(ImageFilter.GaussianBlur(3.1))
field=np.asarray(img).astype('f')
field=np.clip((field-5)*3.9,0,255)
Image.fromarray(field.astype('uint8')).resize((512,512),Image.Resampling.LANCZOS).save(Path(__file__).resolve().parents[1]/'Assets/Resources/KivuLight.png')
