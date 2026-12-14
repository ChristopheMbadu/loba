"""Render short musical signatures and an ink-stamp accent for both mobile apps."""
import numpy as np
import wave
import sys
from pathlib import Path

RATE=44100
rng=np.random.default_rng(1729)
def save(name,y):
    fade=int(.018*RATE)
    y[-fade:]*=np.linspace(1,0,fade)
    raw=(y*(15000/max(1,max(abs(y))))).astype('<i2').tobytes()
    for directory in sys.argv[1:]:
        with wave.open(str(Path(directory)/(name+'.wav')),'wb') as f:
            f.setparams((1,2,RATE,0,'NONE','not compressed'))
            f.writeframes(raw)

# Interlocking dry thumb-piano tones, a low skin strike and offbeat shaker.
def beat(notes,stamp=False):
    y=np.zeros(int(RATE*(.91 if stamp else .62)))
    t=np.arange(len(y))/RATE
    def strike(start,hz,gain):
        x=np.maximum(0,t-start)
        y[:]+=gain*(1-np.exp(-x*780))*np.exp(-x*26)*np.sin(2*np.pi*(hz*x+1.9*(1-np.exp(-x*48))))
    strike(.01,92 if stamp else 142,.62 if stamp else .3)
    if stamp: strike(.062,210,.38)
    noise=rng.normal(0,1,len(y))
    y+=(noise-np.roll(noise,1))*(.063 if stamp else .021)*np.exp(-abs(t-(.015 if stamp else .065))*102)
    for i,note in enumerate(notes):
        x=np.maximum(0,t-i*(.108 if stamp else .086)-(.084 if stamp else 0))
        p=2*np.pi*440*2**((note-69)/12)*x
        y+=(1-np.exp(-x*940))*(np.sin(p)*np.exp(-x*10)*.36+np.sin(2.013*p)*np.exp(-x*14)*.087+np.sin(5.91*p)*np.exp(-x*56)*.079)
    for delay,gain in [(78,.09),(121,.052)]:
        start=int(RATE*delay/1000)
        y[start:]+=y[:-start].copy()*gain
    return y

for i,notes in enumerate([(60,67),(62,69),(64,72),(67,76),(69,74),(72,79)]):
    save('mboka'+str(i),beat(notes))
save('mboka_stamp',beat((64,67,72,76),True))
