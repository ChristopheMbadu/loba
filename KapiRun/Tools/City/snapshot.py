"""Decode the shared pose. Unity and Three use Y up. Three's forward is -Z."""
from pathlib import Path
import numpy as np,struct
root=Path(__file__).resolve().parents[2]
names={0:'Paint',1:'Rain tiles',2:'Palm fronds',3:'Canopy',4:'Deck',5:'Litter',6:'Rings',7:'Bark',8:'Marantaceae',9:'Ground',10:'River',11:'Basalt',13:'Ferns',20:'Structure',21:'Glass',22:'Neon',23:'Cascade',24:'Foam',25:'Gorge',26:'Hanging gardens',40:'Kapi'}
def groups():
 data=[];faces=[];n=0
 with (root/'Build/kin-model.bin').open('rb') as f:
  while h:=f.read(8):
   v,t=struct.unpack('<II',h)
   d=np.frombuffer(f.read(v*15),np.dtype([('p','<i2',3),('n','i1',3),('c','u1',3),('m','u1'),('uv','u1',2)]))
   tri=np.frombuffer(f.read(4*t),'<u4').reshape(-1,3)
   assert len(d)==v and len(tri)*3==t and tri.max()<v
   data.append(d);faces.append(tri+n);n+=v
 d=np.concatenate(data);tri=np.concatenate(faces)
 for k,name in names.items():
  sub=tri[d['m'][tri[:,0]]==k]
  if not len(sub):continue
  indices,remap=np.unique(sub.ravel(),return_inverse=True)
  yield k,name,d[indices],remap.astype('<u4').reshape(-1,3)
if __name__=='__main__':
 import gzip
 with gzip.open(root/'Build/city.gz','wb',compresslevel=6) as out:
  for k,name,d,t in groups():
   print(k,name,len(t));out.write(struct.pack('<III',k,len(d),t.size));out.write(d.tobytes());out.write(t.tobytes())
