"""Original instrumental game loops, composed for Loba. No sampled recordings."""
from pathlib import Path
import numpy as np
import wave
root=Path(__file__).resolve().parents[1]
for index,(bpm,notes) in enumerate([(96,[60,64,67,69,72,69,67,64]),(108,[62,65,69,72,74,72,69,65]),(88,[57,60,64,67,69,67,64,60])],1):
 rate=22050; beat=60/bpm; length=32*beat
 signal=np.zeros(round(length*rate))
 def tone(start,note,duration,volume,bass=False):
  t=np.arange(int(duration*rate))/rate; f=440*2**((note-69)/12)
  y=(np.sin(2*np.pi*f*t)+.25*np.sin(2*np.pi*f*2*t)+.08*np.sin(2*np.pi*f*3*t))
  y*=np.minimum(t/.008,1)*np.exp(-t*(3 if bass else 6))*volume
  n=int(start*rate)
  # Wrap decaying tails around the seam for a seamless musical cycle.
  np.add.at(signal,(np.arange(len(y))+n)%len(signal),y)
 for step in range(64):
  note=notes[(step+(step//16)*2)%len(notes)]
  tone(step*beat/2,note,1.5,.12 if step%2==0 else .075)
 for b in range(32):
  if b%2==0:tone(b*beat,notes[(b//8)*2%8]-24,1.8,.14,True)
  t=np.arange(int(.13*rate))/rate
  drum=np.sin(2*np.pi*(90*t-180*t*t))*np.exp(-t*32)*.06
  n=int(b*beat*rate);np.add.at(signal,(np.arange(len(drum))+n)%len(signal),drum)
 signal*=.7/max(1,np.max(np.abs(signal)))
 path=root/f'ios/Loba/Resources/Music/game-music-{index}.wav'
 with wave.open(str(path),'wb') as out:
  out.setnchannels(1);out.setsampwidth(2);out.setframerate(rate);out.writeframes((signal*32767).astype('<i2').tobytes())
 print(path.name,round(length,1),'seconds')
