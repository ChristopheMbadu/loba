// Units are metres, Y up, positive Z down the trail. No imported models.
import * as T from '../../Build/loom/node_modules/three/build/three.module.js';
import fs from 'node:fs';
let seed=2184;
const rand=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296);
const R=(a,b)=>a+(b-a)*rand(),V=(...a)=>new T.Vector3(...a),tau=2*Math.PI;
const layers=[], cyan=0x44ffff,amber=0xffac41,pink=0xff386e,ink=0x16233b,steel=0x405369;
let group;
function layer(name){group={name,v:[],t:[]};layers.push(group)}
function add(geo,x,y,z,col,kind=0){
 let p=geo.attributes.position,n=geo.attributes.normal,o=group.v.length;
 for(let i=0;i<p.count;i++)group.v.push([p.getX(i)+x,p.getY(i)+y,p.getZ(i)+z,n.getX(i),n.getY(i),n.getZ(i),col,kind]);
 for(let i=0;i<(geo.index?.count??p.count);i++)group.t.push(o+(geo.index?geo.index.getX(i):i));
 geo.dispose()
}
function box(x,y,z,w,h,d,c,k=0){add(new T.BoxGeometry(w,h,d),x,y,z,c,k)}
function tube(points,r,c,k=0,segments=9,sides=5){
 add(new T.TubeGeometry(new T.CatmullRomCurve3(points.map(a=>V(...a))),segments,r,sides,false),0,0,0,c,k)
}
function ell(x,y,z,w,h,d,col,k=0,tilt=0){add(new T.SphereGeometry(1,9,6).scale(w,h,d).rotateZ(tilt),x,y,z,col,k)}
function ring(x,y,z,r,t,c,k=2,flat=false){
 let geo=new T.TorusGeometry(r,t,5,64);if(flat)geo.rotateX(Math.PI/2);add(geo,x,y,z,c,k)
}
// Alternating folded leaves on pendant stems. Independent seed so existing
// district placement stays stable as the plant density changes.
function garden(x,y,z,side,span) {
 const saved=seed;
 seed=Math.abs(Math.floor(5711*x+913*y+191*z));
 for(let j=0;j<16;j++){
   let length=R(.48,2.82),az=R(-span,span),phase=R(0,tau);
   const node=t=>V(x-side*(.22+.14*Math.sin(phase+3*t)+t*.22),y-t*length,z+az+.08*Math.cos(5*t));
   tube([0,.33,.67,1].map(t=>node(t).toArray()),.016,0x346444,0,4,3);
   for(let i=0;i<10;i++){
     let t=i/10,a=phase+2.4*i,base=node(t),size=R(.21,.56)*(1-.67*t);
     let d=V(-side*(.63+.28*Math.sin(a)),R(-.86,.14),Math.cos(a)).normalize().multiplyScalar(size);
     let across=V(-d.z,0,d.x).multiplyScalar(.31);
     let mid=base.clone().addScaledVector(d,.44);
     let points=[base,mid.clone().add(across),mid.clone().add(V(0,size*.13,0)),mid.clone().sub(across),base.clone().add(d)];
     let g=new T.BufferGeometry().setFromPoints(points);
     g.setIndex([0,1,2,0,2,3,1,4,2,2,4,3]);g.computeVertexNormals();
     add(g,0,0,0,[0x246740,0x43954a,0x7ba536,0x177454,0x89bb62][i%5],6)
   }
 }
 seed=saved
}
function tower(x,z,w,h,beacon){
 let d=w*R(.65,1.16),col=rand()>.45?0x233350:0x274256;
 box(x,h*.5,z,w,h,d,col,1);
 let f=z-d/2;
 // Service floors, stepped crowns and sun screens on the river-facing elevations.
 let style=Math.floor(Math.abs(x*11+z*7))%3;
 if(style===0){
   for(let i=0;i<3;i++)box(x-w*.09*i,h+1.2+i*2,z,w*(.85-.24*i),2.4,d*(.86-.17*i),col,1);
 }else if(style===1){
   box(x+w*.22,h*.77,f-.34,w*.39,h*.56,1,ink,1);
   for(let i=0;i<6;i++)box(x+w*.22,h*(.63+.062*i),f-.9,w*.42,.081,.2,i===4?beacon:steel,i===4?2:0);
 }else{
   for(let i=0;i<5;i++)box(x+w*(i*.12-.14),h*.54,f-.28,.09,h*(.68+.05*i),.36,steel)
 }
 box(x-w*.31,h*.5,f,w*.12,h+.35,.32,ink);
 box(x+w*.38,h*.52,f,w*.06,h*.98,.38,steel);
 box(x-w*.28,h*.76,f-.17,.095,h*.44,.065,beacon,2);
 box(x+w*.38,h*.42,f-.21,.085,h*.31,.065,cyan,2);
 for(let i=0;i<4;i++){
   let y=h*(.21+.221*i);
   box(x,y,z,w*1.08,.5,d*1.09,ink);
   box(x,y+.23,z,w*1.09,.078,d*1.1,i%3===0?beacon:steel,i%3===0?2:0);
 }
 box(x+.08*w,h+.77,z,w*.61,1.54,d*.71,steel,1);
 box(x,h+2.72,z,.082,3.8,.082,steel);
 box(x,h+4.65,z,.13,.19,.13,pink,2);
}
layer('Skyline');
for(let i=0;i<46;i++){
 let x=R(-59,59),z=R(82,133);
 tower(x,z,R(3,9),R(11,36)+Math.abs(x)*.37,i%3?cyan:pink)
}
for(let side of [-1,1]){
 for(let j=0;j<6;j++)tower(side*(9+j*4.1),R(46,70),R(4,7),R(14,36),j%2?amber:cyan)
}
tower(-6,66,7,30,pink);tower(6,69,6,26,cyan);
for(let i=0;i<3;i++){
 let r=8.5+i*.51;
 ring(0,19.5,56,r,i===1?.36:.095,i===1?ink:i?amber:cyan,i===1?0:2)
}
for(let i=0;i<48;i++){
 let a=i*tau/48;
 add(new T.BoxGeometry(.095,i%4?.33:.78,.16).rotateZ(-a),9*Math.sin(a),19.5+9*Math.cos(a),55.54,i%4?cyan:pink,2)
}
for(let side of [-1,1]){
 tube([[side*37,22,49],[side*14,11,49],[0,10,50]],.36,ink);
 tube([[side*37,22.35,49],[side*14,11.35,49],[0,10.35,50]],.071,cyan,2)
}
// Flooded basalt escarpments frame the city foundations.
for(let bank of [-1,1]){
 for(let i=0;i<13;i++){
   let x=bank*(5.4+i*2.6),z=61+5*Math.sin(i*4.74),h=5+1.6*Math.sin(i*2)+i*.72;
   let g=new T.CylinderGeometry(2.36,4,h+4,10,7);
   let p=g.attributes.position;
   for(let j=0;j<p.count;j++){
     let a=p.getX(j),b=p.getZ(j),c=p.getY(j);
     let f=1+.095*Math.sin(a*4.2+c*.63+b*.57)+.046*Math.sin(c*7+a);
     p.setXYZ(j,a*f,c+.27*Math.sin(a+2*b),b*f)
   }
   g.computeVertexNormals();add(g,x,h*.5-2,z,0x263443,5);
   for(let k=0;k<3;k++)ell(x+Math.sin(k*3+i)*1.4,h-.12,z+Math.cos(k)*1.4,1.8,.89,1.67,k%2?0x285a47:0x183f35,5)
 }
}
box(0,-1.6,72,109,11,18,0x19363e,5);
for(let j=0;j<9;j++){
 let y=4+j*.23;
 box(0,y,66+j*.39,24-j,.22,.5,j===1?cyan:ink,j===1?2:0)
}
layer('Transit');
box(0,0,0,7,.82,1,steel);box(0,-.12,-.52,6.77,.38,.08,ink);
for(let i=0;i<12;i++)box(i*.54-3,.023,-.58,.43,.22,.03,amber,2);
box(0,-.4,-.49,7,.07,.15,cyan,2);
for(let i=0;i<2;i++)ell((i?1:-1)*3.44,0,0,.65,.43,.51,steel);
layer('Hornbill');
ell(0,0,0,.12,.115,.29,0x171932);ell(0,.09,.19,.091,.107,.128,0x242135);
ell(0,.095,.36,.049,.045,.126,0xffb439);ell(0,.147,.302,.039,.04,.078,0xee6121);
ell(0,-.02,-.28,.086,.041,.234,0xf5e9cd);
layer('Flight');
for(let i=0;i<7;i++)ell(.31+i*.052,.005,-.16+i*.046,.37-i*.028,.017,.049,i<2?0xffebcd:0x1b263b,0,.13);
ell(.24,.04,0,.30,.057,.19,0x202039);
// Forest elephants. Feet and trunk are separately articulated in the runtime.
layer('Tembo');
ell(0,1.32,0,.65,.80,1.13,0x70666c);
ell(0,1.60,.87,.56,.6,.56,0x82757b);
for(let sign of [-1,1]){
  ell(sign*.54,1.61,.74,.43,.58,.159,0x736369,0,sign*.31);
  ell(sign*.55,1.63,.79,.32,.42,.13,0x965f64,0,sign*.31);
  ell(sign*.31,1.68,1.31,.06,.052,.051,0x0d1020);
  tube([[sign*.22,1.39,1.21],[sign*.26,1.22,1.46],[sign*.33,1.24,1.68]],.043,0xf5dec2);
}
tube([[0,1.56,-.88],[0,1.02,-1.25],[.14,.53,-1.27]],.03,0x755d57);
layer('Leg');
ell(0,-.47,0,.203,.638,.228,0x635960);
ell(0,-1.01,.02,.202,.14,.237,0x595258);
layer('Trunk');
for(let i=0;i<12;i++){
 let r=.18-.009*i;
 ell(0,-.092*i,.11*Math.sin(i*.26)+.32*Math.pow(i/11,4),r,r+.05,r,0x796a70)
}
layer('Butterfly');
ell(.069,.012,.048,.078,.013,.071,0x18cbff,2);ell(.05,0,-.037,.054,.009,.047,0x4744da,2);
// A flooded concrete aqueduct with hanging gardens and spillways.
for(let j=0;j<5;j++){
 layer('District'+j);
 for(let s of [-1,1]){
   let b=s<0?cyan:pink;
   let z=j===2?10:j===0?11:6;
   let x=s*(j===2?8.6:6.6);
   let H=R(10,20);
   tower(x+s*3,z,4.8,H,b);
   for(let y of [3.8,7.6]){
     box(x,y,z,3.3,.42,5.1,steel);
     garden(x-s*1.61,y+.2,z,s,2.42);
     box(x,y-.25,z-2.55,3.31,.068,.07,b,2);
     for(let i=0;i<13;i++){
       let h=R(.26,2);
       let tx=x-s*1.57,tz=z+R(-2.47,2.47);
       tube([[tx,y+.18,tz],[tx-s*.22,y-.11,tz],[tx-s*.14,y-h,tz+.11]],.045,0x296640,0,4,3)
     }
   }
   // Flood lamps and capillary light guides.
   for(let i=0;i<3;i++){
     let a=s*3.04, t=.44+i*5;
     box(a,.42,t,.19,1.1,.26,ink);
     box(a,.87,t,.2,.16,.27,b,2);
     box(a,.39,t-.14,.063,.66,.025,b,2);
   }
   box(s*2.91,.028,7.5,.049,.036,15,b,2);
   box(s*3.00,.025,7.5,.097,.069,15,steel);
   for(let i=0;i<15;i++)box(s*2.78,.016,i+.5,.053,.016,.28,i%5?b:amber,2);
   if(j===2 || (j===0&&s===1) || (j===4&&s===-1)){
     // Vertical curtains, rolled lip, rippled silhouette and foam.
     let tx=s*(j===2?5.9:5.55);
     box(tx,8.8,z,3.3,.52,2.1,ink);box(tx,9.09,z-1.075,3.31,.08,.07,cyan,2);
     for(let k=0;k<3;k++){
       let g=new T.PlaneGeometry(2.5-k*.22,9.55,24,20);
       let p=g.attributes.position;
       for(let q=0;q<p.count;q++){
         let u=p.getX(q),v=4.775-p.getY(q);
         p.setX(q,u*(1+.12*v/9)+.045*Math.sin(u*16+v*1.7+k));
         p.setZ(q,-.4*Math.sqrt(Math.max(0,v))-.12*Math.sin(9*u+v)-.058*Math.cos(u*21-v*1.7))
       }
       g.computeVertexNormals();g.rotateY(s*.39);
       add(g,tx,4.32,z-1-k*.17,0x80faff,3)
     }
     for(let k=0;k<13;k++)ell(tx+R(-1.31,1.31),.02,z-2.5+R(-.45,.32),R(.19,.52),R(.09,.43),.54,0xc5ffff,4)
   }
   if(j%2===0){
     for(let i=0;i<3;i++)tube([[s*9,11+i,z],[s*4,8.9+i*.45,z+2],[0,8.3+i*.33,z+2.5]],.031,ink);
   }
 }
}
let chunks=[],header=Buffer.alloc(4);header.writeUInt32LE(layers.length);chunks.push(header)
for(let {name,v,t} of layers){
 let buf=Buffer.alloc(28+v.length*13+t.length*2);buf.write(name);buf.writeUInt32LE(v.length,20);buf.writeUInt32LE(t.length,24);
 let i=28;
 for(let [x,y,z,a,b,c,rgb,k] of v){
   for(let f of [x,y,z]){if(!Number.isFinite(f)||Math.abs(f)>163)throw Error(name+" bad coordinates");buf.writeInt16LE(Math.round(f*200),i);i+=2}
   for(let f of [a,b,c])buf.writeInt8(Math.round(127*f),i++);
   buf.writeUIntBE(rgb,i,3);i+=3;buf[i++]=k
 }
 for(let f of t){buf.writeUInt16LE(f,i);i+=2}
 chunks.push(buf);console.log(name,v.length,t.length/3)
}
fs.writeFileSync('Assets/Resources/Kin.bytes',Buffer.concat(chunks))
