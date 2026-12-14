import sys
from PIL import Image
out,cols,scale,*names=sys.argv[1:];cols=int(cols);scale=float(scale)
ims=[Image.open(n).convert('RGB') for n in names]
w,h=int(ims[0].width*scale),int(ims[0].height*scale)
rows=(len(ims)+cols-1)//cols
s=Image.new('RGB',(w*cols,h*rows))
for k,i in enumerate(ims): s.paste(i.resize((w,h)),((k%cols)*w,(k//cols)*h))
s.save(out)
