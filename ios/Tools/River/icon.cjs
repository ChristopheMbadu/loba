// Orthographic tile from the same Blender geometry as the live crossing.
const {createCanvas}=require('@napi-rs/canvas'),fs=require('fs'),data=require('./river-mesh.json')
const w=960,h=528,c=createCanvas(w,h),g=c.getContext('2d'),tris=[]
function model(name,x,y,z,angle=0,size=1){
 let m=data[name]
 for(let i=0;i<m.length;i+=10){
  let pts=[]
  for(let j=i;j<i+9;j+=3){
   let l=(Math.cos(angle)*m[j]+Math.sin(angle)*m[j+2])*size+x,v=m[j+1]*size+y,d=(-Math.sin(angle)*m[j]+Math.cos(angle)*m[j+2])*size+z
   pts.push([472+157*(.865*l+.502*d),389-157*(v*.925+.38*(.502*l-.865*d)),(.502*l-.865*d)*.925-.38*v])
  }
  tris.push({pts,color:'#'+m[i+9].toString(16).padStart(6,'0'),z:pts.reduce((a,p)=>a+p[2],0)})
 }
}
for(let j=0;j<4;j++){
 g.beginPath();g.ellipse(470,375+j*28,413-j*54,57-j*8,-.085,0,7);g.fillStyle=['#00b8c3','#11769e','#23c7d0','#99ecdc'][j];g.fill()
}
model('pirogue',0,0,0);model('kapi',0,0,0);model('head',0,1.45,0,.42);model('paddle',.39,.65,.26)
const buf=g.getImageData(0,0,w,h),zbuf=new Float32Array(w*h).fill(1e5)
for(const {pts,color} of tris){
 const [a,b,d]=pts,rgb=parseInt(color.slice(1),16)
 const den=(b[1]-d[1])*(a[0]-d[0])+(d[0]-b[0])*(a[1]-d[1])
 if(Math.abs(den)<.001)continue
 const xs=pts.map(p=>p[0]),ys=pts.map(p=>p[1]),x0=Math.max(0,Math.floor(Math.min(...xs))),x1=Math.min(w,Math.ceil(Math.max(...xs))),y1=Math.min(h,Math.ceil(Math.max(...ys)))
 for(let y=Math.max(0,Math.floor(Math.min(...ys)));y<y1;y++)for(let x=x0;x<x1;x++){
  const u=((b[1]-d[1])*(x-d[0])+(d[0]-b[0])*(y-d[1]))/den,v=((d[1]-a[1])*(x-d[0])+(a[0]-d[0])*(y-d[1]))/den
  if(u<0||v<0||u+v>1)continue
  let z=a[2]*u+b[2]*v+d[2]*(1-u-v),i=y*w+x
  if(z>=zbuf[i])continue
  zbuf[i]=z;buf.data.set([rgb>>16,rgb>>8&255,rgb&255,255],4*i)
 }
}
g.putImageData(buf,0,0)
for(let j=0;j<6;j++){g.beginPath();g.ellipse(90+j*139,414+38*Math.sin(j*2),31,4,-.09,0,7);g.fillStyle='#dbffff';g.fill()}
const tile=createCanvas(480,264);tile.getContext('2d').drawImage(c,0,0,480,264)
for(let dir of [process.env.R,process.env.D])fs.writeFileSync(dir+'/practice_river.png',tile.toBuffer('image/png'))
