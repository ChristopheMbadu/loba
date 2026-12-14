// Offline orthographic renderer. Coordinates are east, south and height above the board.
// The pixel buffer stores camera depth, a unit normal and albedo for each visible sample.
const {createCanvas}=require('@napi-rs/canvas')
const {sin,cos,sqrt,max,min,hypot,PI}=Math
const rgb=c=>typeof c==='string'?parseInt(c,16):c
const clamp=x=>min(1,max(0,x))
const norm=([a,b,c])=>{const n=hypot(a,b,c)||1;return [a/n,b/n,c/n]}
const cross=([a,b,c],[x,y,z])=>[b*z-c*y,c*x-a*z,a*y-b*x]
const sub=(a,b)=>a.map((v,i)=>v-b[i])
const add=(a,b,f=1)=>a.map((v,i)=>v+b[i]*f)
const mix=(a,b,t)=>{a=rgb(a);b=rgb(b);return ((a>>16)*(1-t)+(b>>16)*t)<<16 | ((a>>8&255)*(1-t)+(b>>8&255)*t)<<8 | ((a&255)*(1-t)+(b&255)*t)}
class Stage{
  constructor(w,h,s,tilt=.76){
    this.s=s; this.w=w*s;this.h=h*s;this.y=tilt;this.z=sqrt(1-tilt*tilt)
    const n=this.w*this.h
    this.depth=new Float32Array(n).fill(-1e4)
    this.normal=new Float32Array(n*3)
    this.color=new Int32Array(n)
    this.origin=[0,0,0];this.size=1
  }
  transform([x,y,z]){
    return [x,y*this.y-z*this.z,z*this.y+y*this.z]
  }
  point(p){
    const [x,y,z]=this.transform(add(this.origin,p,this.size))
    return [x*this.s,y*this.s,z*this.s]
  }
  surface(rows,cols,color,vertex,flat=false){
    let last=[]
    for(let i=0;i<=rows;++i){
      const row=[]
      for(let j=0;j<=cols;++j){
        const [p,n]=vertex(i/rows,j/cols)
        row.push([this.point(p),this.transform(norm(n))])
        if(i&&j){
          const c=typeof color==='function'?color((i-.5)/rows,(j-.5)/cols):color
          this.triangle(last[j-1],last[j],row[j],rgb(c),flat)
          this.triangle(last[j-1],row[j],row[j-1],rgb(c),flat)
        }
      }
      last=row
    }
  }
  triangle([a,na],[b,nb],[c,nc],tint,flat){
    const w=this.w, lo=max(0,Math.ceil(min(a[0],b[0],c[0]))),hi=min(w-1,Math.floor(max(a[0],b[0],c[0])))
    const top=max(0,Math.ceil(min(a[1],b[1],c[1]))),bottom=min(this.h-1,Math.floor(max(a[1],b[1],c[1])))
    if(lo>hi||top>bottom)return
    const u=sub(b,a),v=sub(c,a),det=u[0]*v[1]-u[1]*v[0]
    if(Math.abs(det)<1e-7)return
    if(flat){na=nb=nc=norm(cross(u,v));if(na[2]<0)na=nb=nc=na.map(x=>-x)}
    for(let y=top;y<=bottom;y++)for(let x=lo;x<=hi;x++){
      const f=((x-a[0])*v[1]-(y-a[1])*v[0])/det,g=(u[0]*(y-a[1])-u[1]*(x-a[0]))/det
      if(f<-.00001||g<-.00001||f+g>1.00001)continue
      const z=a[2]+u[2]*f+v[2]*g, k=y*w+x
      if(z<=this.depth[k])continue
      this.depth[k]=z;this.color[k]=tint
      for(let d=0;d<3;d++)this.normal[k*3+d]=na[d]*(1-f-g)+nb[d]*f+nc[d]*g
    }
  }
  // Sphere, ovoid or polished pebble.
  ball(x,y,z,a,b,h,c,spin=0,lod=18){
    const cs=cos(spin),sn=sin(spin)
    this.surface(lod/2,lod,c,(u,v)=>{
      const r=sin(u*PI),i=cos(v*PI*2)*r,j=sin(v*PI*2)*r,k=cos(u*PI)
      return [[x+i*a*cs-j*b*sn,y+j*b*cs+i*a*sn,z+h*k],[i/a*cs-j/b*sn,j/b*cs+i/a*sn,k/h]]
    })
  }
  rod(a,b,r,s,c,sides=18,flat=false){
    const axis=sub(b,a),l=hypot(...axis),up=norm(axis),i=norm(cross(up,Math.abs(up[2])<.98?[0,0,1]:[0,1,0])),j=cross(up,i)
    const dir=v=>add(i.map(x=>x*cos(v*2*PI)),j,sin(v*2*PI))
    this.surface(1,sides,c,(u,v)=>{const d=dir(v);return [add(add(a,axis,u),d,(1-u)*r+s*u),add(d,up,(r-s)/l)]},flat)
    for(const [p,rad,sign] of [[a,r,-1],[b,s,1]])if(rad>0)this.surface(1,sides,typeof c==='function'?c(0,0):c,(u,v)=>[add(p,dir(v),u*rad),up.map(x=>x*sign)])
  }
  shade(){
    const {w,h,depth:d,normal:n,color:col}=this
    const cv=createCanvas(w,h),ctx=cv.getContext('2d'),img=ctx.createImageData(w,h),pixels=img.data
    const rays=Array.from({length:10},(_,i)=>[cos(i*.6283),sin(i*.6283)])
    for(let y=0;y<h;y++)for(let x=0;x<w;x++){
      const k=y*w+x,z=d[k]; if(z<-9999)continue
      const nx=n[3*k],ny=n[3*k+1],nz=n[3*k+2],albedo=col[k]
      let ao=0,shade=0
      for(const [dx,dy] of rays){
        let angle=0
        for(let r=2;r<17*this.s;r*=2.1){
          const px=Math.round(x+r*dx),py=Math.round(y+r*dy)
          if(px<0||py<0||px>=w||py>=h)continue
          const dz=d[py*w+px]-z
          if(dz<0)continue
          angle=max(angle,(nx*dx*r+ny*dy*r+nz*dz-1)/sqrt(r*r+dz*dz)*clamp(1-r/(19*this.s)))
        }
        ao+=angle
      }
      // Area key from the upper left, warm edge light, cool sky fill.
      for(let r=1.4;r<43*this.s;r*=1.32){
        const px=Math.round(x-r*.635),py=Math.round(y-r*.77)
        if(px<0||py<0)break
        shade=max(shade,clamp((d[py*w+px]-z-r*.83-2)/(4+r*.62))*clamp(1-r/(43*this.s)))
      }
      const key=max(0,-.48*nx-.58*ny+.653*nz)
      const light=(.70-.115*ny+.50*key*(1-shade*.84))*(1-ao*.059)
      const spec=35*Math.pow(max(0,-.259*nx-.316*ny+.91*nz),20)*(1-shade)+20*Math.pow(1-clamp(nz),3)
      pixels[4*k]=(albedo>>16)*light+spec
      pixels[4*k+1]=(albedo>>8&255)*light+spec*.94
      pixels[4*k+2]=(albedo&255)*(.17+light*.83)+spec*.8+max(0,(1-light)*13)
      pixels[4*k+3]=255
    }
    ctx.putImageData(img,0,0)
    return cv
  }
}
module.exports={Stage,clamp,norm,mix,rgb}
