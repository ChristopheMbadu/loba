"""One paddle stroke, water wash and a short scatter of rising air bubbles."""
from pathlib import Path
import wave,numpy as np
ios=Path(__file__).resolve().parents[2]
rate=24000
t=np.arange(int(rate*.85))/rate
gen=np.random.default_rng(210)
def wash(w,fade):
 a=np.convolve(gen.normal(size=len(t)),np.hanning(w)/np.sqrt(w),'same')
 return a*(1-np.exp(-50*t))*np.exp(-fade*t)
x=.29*wash(52,6)+.10*wash(9,8)+.045*wash(4,7)
for _ in range(64):
 u=np.maximum(t-gen.uniform(0,.48)**1.6,0)
 f=gen.uniform(350,2180)
 x+=.028*np.sin(2*np.pi*f*u*(1+3*u))*np.exp(-u*gen.uniform(35,145))
x*=np.minimum(1,(t[-1]-t)*40)
for p in [ios/'Loba/Resources/Sounds',ios.parents[1]/'ios-heritage/android/app/src/main/res/raw']:
 with wave.open(str(p/'river_paddle.wav'),'wb') as f:
  f.setparams((1,2,rate,0,'NONE',''));f.writeframes((x/max(abs(x))*13400).astype('<i2').tobytes())
