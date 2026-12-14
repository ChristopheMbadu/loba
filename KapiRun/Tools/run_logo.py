"""Draw the shared wordmark with the project's OFL Fredoka typeface."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
from shutil import copyfile
root=Path(__file__).resolve().parents[1]
assets=root/'Assets/Resources'
ios=root.parent/'ios/Loba/Resources'
def font(size,width):
    f=ImageFont.truetype(str(assets/'Fredoka.ttf'),size)
    f.set_variation_by_axes([700,width])
    return f
img=Image.new('RGBA',(1200,360))
d=ImageDraw.Draw(img)
navy='#0b1436'
ice='#60fff6'
for side in [-1,1]:
    for j in range(3):
        x=600+side*(545-j*19)
        y=98+j*36
        d.polygon([(x,y),(600,y),(600,y+24),(x-side*15,y+24)],fill=ice)
f=font(197,94)
x=(1200-f.getlength('KAPI')-f.getlength('RUN')-37)/2
words=[(x,'KAPI','#fffcde','#4fcfe8'),(x+f.getlength('KAPI')+37,'RUN','#ffdf49','#fe822b')]
for dy,stroke,c in [(17,27,ice),(18,22,navy),(0,22,navy),(14,2,None),(0,2,None)]:
    for x,txt,face,edge in words:
        d.text((x,193+dy),txt,font=f,anchor='ls',fill=c or (edge if dy else face),stroke_width=stroke,stroke_fill=c or (edge if dy else face))
d.rounded_rectangle((289,217,911,311),radius=41,fill=navy,outline=ice,width=5)
d.text((600,262),'K I N S H A S A   2 1 8 4',font=font(44,103),fill=ice,anchor='mm')
for cx in [345,855]:
    d.polygon([(cx,244),(cx+14,264),(cx,284),(cx-14,264)],fill='#ffce36')
img=img.transform(img.size,Image.Transform.AFFINE,(1,.19,-34,0,1,0),Image.Resampling.BICUBIC)
img=img.rotate(3,resample=Image.Resampling.BICUBIC)
img.resize((1000,300),Image.Resampling.LANCZOS).save(assets/'KapiTitle.png')
copyfile(assets/'KapiTitle.png',ios/'KapiTitle.png')
welcome=root/'Build/KapiWelcome.png'
with Image.open(welcome) as art:
    if art.width < 1500 or art.height < 3000:
        raise ValueError('Render welcome artwork in Unity before packaging')
copyfile(welcome,ios/'KapiWelcome.png')
