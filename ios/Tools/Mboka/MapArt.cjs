// Run with Node, @napi-rs/canvas and sharp. Output files go to the supplied directory.
// Province outlines © OpenStreetMap contributors. The river is illustrative.
const fs=require('node:fs'),path=require('node:path'),sharp=require('sharp')
const {createCanvas,Path2D}=require('@napi-rs/canvas')
const {Stage,clamp,rgb,mix}=require('./Relief.cjs')
const {names,model}=require('./Dioramas.cjs')
const data=require('../../Loba/Resources/drc-map.json')
const out=process.argv[2]||'.'
const {sin,cos,PI,sqrt,min,max,floor,round,hypot}=Math
const hex=x=>'#'+rgb(x).toString(16).padStart(6,'0')
let seed=93821
function random(){return (seed=seed*16807%2147483647)/2147483647}
const colors=['EEC049','34BF6B','90CA32','24B7A1','F89343','AACB3B']
const regions=names.map(name=>{
 const r=data.regions.find(g=>g.id===name.replace('_','-'))
 return new Path2D(r.provinces.map(id=>data.provinces.find(p=>p.id===id).d).join(' '))
})
const land=new Path2D(data.provinces.map(p=>p.d).join(' '))
const baseW=640,baseH=660
const pins=[[148,320],[242,149],[476,110],[523,287],[341,350],[456,520]]
const river='M26 375 Q39 374 51 377 T72 371 Q85 352 104 361 Q116 361 123 343 C122 322 156 328 151 303 S164 273 165 249 C165 228 184 216 185 190 Q193 185 212 180 C231 157 234 151 255 146 C272 140 275 125 307 127 C331 123 345 111 368 116 C388 120 385 142 407 154 Q431 171 443 190 Q440 205 452 219 C470 240 445 255 456 274 Q485 304 471 332 C459 351 479 370 469 398 T441 431 Q424 443 425 466 T402 518'
const paths=[river,'M150 309 Q179 305 206 320 Q226 328 240 315 T290 342 Q290 373 267 401','M317 126 Q308 105 295 95 T263 68','M443 189 Q427 208 409 210 Q375 223 332 204','M184 189 Q211 210 236 202 Q255 194 288 216 T325 232']
function stamp(ctx,x,y,r,a,color){
 ctx.fillStyle=color;ctx.beginPath();ctx.ellipse(x,y,r,a,0,0,2*PI);ctx.fill()
}
function stroke(ctx,p,color,width){ctx.strokeStyle=color;ctx.lineWidth=width;ctx.stroke(p)}
function background(w,h,s){
 const cv=createCanvas(w*s,h*s),g=cv.getContext('2d')
 g.scale(s,s);g.lineCap=g.lineJoin='round'
 const gradient=g.createLinearGradient(0,0,0,h)
 gradient.addColorStop(0,'#63D9DE');gradient.addColorStop(.60,'#27BACE');gradient.addColorStop(1,'#0E80B4')
 g.fillStyle=gradient;g.fillRect(0,0,w,h)
 for(let x=0;x<=w;x+=64)g.fillRect(x,0,.9,h)
 for(let y=10;y<h;y+=61){g.fillStyle='#EAFFFF25';g.fillRect(0,y,w,.9)}
 for(let i=0;i<320;i++)stamp(g,random()*w,random()*h,1+random()*9,.6+random()*.8,i%3?'#E9FFFF4D':'#066D9933')
 for(let i=0;i<40;i++){
   const x=random()*w,y=random()*h
   stroke(g,new Path2D('M'+x+' '+y+' q 6 5 12 0 q 6 5 12 0 q 6 5 12 0'),'#C3FDFF77',2.6)
 }
 return cv
}
function earth(hero,s){
 const w=640*s,h=660*s,mask=createCanvas(w,h),g=mask.getContext('2d')
 g.scale(s,s);g.lineJoin=g.lineCap='round'
 g.fillStyle='#000';g.fillRect(0,0,640,660)
 for(let i=0;i<6;i++){
   g.fillStyle='rgb('+((i+1)*30)+',0,0)'
   stroke(g,regions[i],g.fillStyle,1)
   g.fill(regions[i])
 }
 const ids=g.getImageData(0,0,w,h).data
 g.fillStyle='#000';g.fillRect(0,0,640,660)
 if(hero){
   paths.forEach((p,i)=>stroke(g,new Path2D(p),'white',i?3:8))
   stamp(g,213,277,6,15,'white');stamp(g,538,270,6,11,'white')
 }
 const water=g.getImageData(0,0,w,h).data
 const offsets=[-1,-w,-w-1,1-w,1,w,w+1,w-1]
 const dist=new Float32Array(w*h),z=new Float32Array(w*h)
 const at=k=>round(ids[k*4]/30)
 // Chamfer field, with a rounded bevel along the regional seams.
 for(const step of [1,-1]){
  for(let k=step===1?w+1:w*h-w-2;k>=w+1&&k<w*h-w-1;k+=step){
   let id=at(k)
   if(!id)continue
   if(!hero)id=1
   let best=step===1?s*18:dist[k]
   for(let a=0;a<4;a++){
     const j=k+offsets[a]*step,other=at(j)
     best=min(best,(hero?other===id:other!==0)?dist[j]+(a<2?1:1.414):.35)
   }
   dist[k]=best
  }
 }
 const slope=hero?.76:1,origin=hero?12:0
 const stage=new Stage(640,hero?540:660,s,slope)
 const grain=new Float32Array(w*h)
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    const k=y*w+x,id=at(k)
    if(!id)continue
    const a=x/s,b=y/s,edge=clamp(dist[k]/(s*5))
    grain[k]=sin(a*.103+b*.061)*cos(b*.21)+sin(a*.031-b*.033)+sin(a*.052+b*.119)*.3
    z[k]=sqrt(1-(1-edge)**2)*4+(hero?edge*grain[k]*.37:0)-water[4*k]*.009+random()*.039
 }
 for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++){
    const k=y*w+x,id=at(k)
    if(!id)continue
    const a=x/s,b=y/s,stream=water[4*k]>.5,edge=dist[k]/s
    let c=hero?colors[id-1]:'E8B870'
    if(stream)c=mix('0875C4','1AD8EE',.49+sin(a*.43+b)*.16)
    else if(edge<1.45)c=hero?'FFE99D':'FFF1AF'
    else {
      const lush=clamp(.2+grain[k]*.057+sin(b*.04+a*.03)*.053)
      c=mix(c,hero?'FFFB6D':'FFE9B9',lush)
      if(hero&&random()<.023)c=mix(c,'835221',.17)
    }
    const nx=(z[k-1]-z[k+1])*s/2,ny=(z[k-w]-z[k+w])*s/2,inv=1/hypot(nx,ny,1)
    const q=round(s*origin+y*slope)
    const j=q*w+x
    stage.depth[j]=y*stage.z/slope+z[k]*s
    stage.color[j]=rgb(c)
    stage.normal[j*3]=nx*inv;stage.normal[j*3+1]=ny*inv;stage.normal[j*3+2]=inv
 }
 if(hero){
  // Clusters of basin trees, with lower grasses in the south.
  stage.origin=[0,origin/slope,1]
  const objects=[]
  for(let i=0;i<300;i++){
   const x=random()*640,y=random()*650
   const k=round(y*s)*w+round(x*s)
   if(dist[k]<s*9||water[k*4]||pins.some(([a,b])=>hypot(a-x,b-y)<56))continue
   const count=y<270?4:2
   for(let r=0;r<count;r++)objects.push([x+random()*15-7,y+random()*12-6,3+random()*(y<275?6:4)])
  }
  objects.forEach(([x,y,r],i)=>{
    const trunk=r*.21
    stage.rod([x,y,1],[x,y,r*1.7],trunk,trunk,'A96129',7)
    stage.ball(x,y,r*1.9,r,r,r*1.14,['0B8950','14793C','54AE24','2C9C47','7CC918'][i%5],0,10)
  })
 }
 return stage.shade()
}
function board(hero,s){
 const height=hero?540:660
 const cv=background(640,height,s),g=cv.getContext('2d')
 g.lineJoin='round'
 g.save()
 if(hero){g.translate(0,12);g.scale(1,.76)}
 for(const [width,color] of [[56,'#CBF7F71A'],[37,'#D0FFFF34'],[24,'#CBFFFF61'],[14,'#D4FFFFDF']]){g.translate(0,16);stroke(g,land,color,width);g.translate(0,-16)}
 for(let i=19;i>=0;i--){
   g.save();g.translate(0,i)
   g.fillStyle=i>16?'#783D24':i>11?'#AE5627':i>6?'#EB893B':i>3?'#FFD67D':'#FFF8C2'
   stroke(g,land,g.fillStyle,6);g.fill(land);g.restore()
 }
 g.restore()
 g.drawImage(earth(hero,s),0,0,640,height)
 return cv
}
function compass(g,x,y){
 g.save();g.translate(x,y)
 stamp(g,0,4,38,38,'#1A62865C')
 stamp(g,0,0,37,37,'#A65327')
 stamp(g,0,-2,36,36,'#FFCD51');stamp(g,0,-2,31,31,'#FFF3CF')
 g.translate(0,-2)
 for(let i=0;i<24;i++){
  g.rotate(PI/12);g.fillStyle='#6B503D'
  g.fillRect(-1,-29,2,i%6===5?7:3)
 }
 g.rotate(.32)
 for(let i=0;i<2;i++){
   g.rotate(PI)
   g.fillStyle=i?'#F14B2D':'#233854';g.fill(new Path2D('M0 -27 L9 0 L-9 0 Z'))
   g.fillStyle='#FFFFFF4D';g.fill(new Path2D('M0 -27 L0 0 L-9 0 Z'))
 }
 stamp(g,0,0,5,5,'#F6AB30');stamp(g,-1,-1,3,3,'#FFFA9B')
 g.restore()
}
async function main(){
 const s=3,cv=board(true,s),ctx=cv.getContext('2d')
 compass(ctx,68,74)
 for(let i=0;i<6;i++){
   const art=model(i,4),[x,y]=pins[i]
   const w=[127,111,115,106,104,118][i],h=w*116/128,b=y*.76+12
   ctx.save();ctx.shadowColor='#39241072';ctx.shadowOffsetY=3*s;ctx.shadowBlur=9*s
   ctx.drawImage(art,x-w/2,b-h*.74,w,h)
   ctx.restore()
   await write(art,names[i],416)
 }
 // Distant swifts over the river.
 for(const [x,y,r] of [[50,158,1.05],[77,146,.63],[105,167,.8],[263,464,.87],[297,452,.6]]){
   ctx.save();ctx.translate(x,y);ctx.scale(r,r)
   ctx.fillStyle='#155172';ctx.fill(new Path2D('M-14 -6 Q-4 -7 0 -1 Q4 -7 14 -6 Q5 -4 0 5 Q-5 -4 -14 -6'))
   ctx.restore()
 }
 await write(cv,'board',1600)
 await write(board(false,3),'relief',1600)
}
async function write(cv,name,width){
 await sharp(cv.toBuffer('image/png')).resize({width}).png({palette:true,colours:256,dither:.36}).toFile(path.join(out,'mboka_'+name+'.png'))
}
main().catch(error=>{console.error(error);process.exitCode=1})
