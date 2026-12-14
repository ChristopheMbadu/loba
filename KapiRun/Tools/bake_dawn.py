"""Bake the Blender plant generator without requiring Metal or Blender."""
from pathlib import Path
import math,random,struct
from math import sin,cos,pi
from numpy import array as V
root=Path(__file__).resolve().parents[1]
source=(root/'Tools/ituri_dawn.py').read_text()
rng=random.Random(41)
u,pick=rng.uniform,rng.choice
green=range(5)
def grid(shade,rows):
    f.write(bytes([shade]))
    for r in (0,2,4,6,8,10,12,13):
        for k in (0,2,4):
            x,y,z=rows[r][k]
            f.write(struct.pack('<3f',x-4,z,y-5))
# Use the very same geometry function as the Blender scene.
exec(source[source.index('def plant('):source.index('def orb(')].replace('d.y','d[1]').replace('d.x','d[0]'))
with (root/'Assets/Resources/Dawn.bytes').open('wb') as f:
    for i in range(12):
        f.write(bytes([8]))
        plant(4,5,0,u(1.05,1.82),8)
