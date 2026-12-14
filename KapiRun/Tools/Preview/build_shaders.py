import json,sys,re
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from hlsl2glsl import translate
res=Path(sys.argv[1]);out={}
for f in sorted(res.glob('*.shader')):
    text=f.read_text()
    name=f.stem
    glsl,frag=translate(f)
    out[name]={'glsl':glsl,'frag':frag,'cull':'Off' if re.search(r'Cull\s+Off',text.split('CGPROGRAM')[0]) else 'Back',
      'transparent':'"Queue"="Transparent"' in text,'additive':bool(re.search(r'Blend\s+One\s+One\b',text)),
      'uniforms':re.findall(r'uniform\s+\w+\s+(_\w+)',glsl)}
extra=[]
for n,u,c in [('Canopy','_Canopy',False),('Frond','_Frond',True)]:
    if (res/(n+'.bytes')).exists(): extra.append({'file':n,'uniform':u,'clamp':c})
out['_textures']=extra
json.dump(out,open(sys.argv[2],'w'))
print(list(out))
