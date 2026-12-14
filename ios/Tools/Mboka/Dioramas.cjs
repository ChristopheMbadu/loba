// Six souvenir miniatures, built from the landmarks and crafts in drc-map.json.
const {Stage,mix}=require('./Relief.cjs')
const {sin,cos,PI}=Math
const TURN=PI*2
function sculpt(s,id){
 const ball=s.ball.bind(s),rod=s.rod.bind(s)
 function stem(x,y,z,h,r,r2,c,n=24,f=false){rod([x,y,z],[x,y,z+h],r,r2,c,n,f)}
 const cocoa='6D3021',cream='FFF2BE',tan='DE863C',leaf='62AF23',pine='06804D',blue='13AEDA',gold='FFBA20'
 function palm(x,y,z,h,sway=6){
   for(let i=0;i<7;i++){
     const p=u=>[x+sway*u*u,y,z+h*u]
     rod(p(i/7),p((i+1)/7),h*.051,h*.037,i%2?'84451F':'A95F29',9)
   }
   x+=sway;z+=h
   for(let i=0;i<10;i++){
     const a=i*2.4, l=h*(i<6?.51:.34),rise=i<6?.34:.68
     s.surface(10,6,[pine,'39AE36','76C82D','159338','8DCF22'][i%5],(u,v)=>{
       const w=sin(PI*u)**.6*(v-.5)*.46,r=u*l,t=w*l
       return [[x+cos(a)*r-sin(a)*t,y+sin(a)*r+cos(a)*t,z+l*(u*rise+.19*sin(PI*u)-.5*u*u-.6*Math.abs(w))],
               [cos(a)*(u-.4)-sin(a)*(v-.5)*3,sin(a)*(u-.4)+cos(a)*(v-.5)*3,1]]
     })
   }
   ball(x,y+1,z-2,h*.07,h*.07,h*.07,tan)
 }
 function bush(x,y,z,a){ball(x,y,z,a,a*.9,a*.85,pine);ball(x+a*.62,y+a*.33,z+a*.35,a*.76,a*.8,a*.74,leaf)}
 function pool(){ball(0,3,1,54,29,3,'0986B2',0,48);ball(0,3,3,51,27,2.3,'25D1DA',0,48)
   for(const [x,y,w] of [[27,18,8],[-27,15,6],[-7,22,10],[37,-7,6],[-42,4,4]])ball(x,y,5,w,1,.65,'ACFFFF')
 }
 function island(){ball(0,0,1,51,28,7,'BA5A30',0,48);ball(0,0,5,51,27,6,'8CBC28',0,48)}
 function building(x,y,h,r){
   stem(x,y,6,h,r,r,'DCF9EE',8,true)
   for(let n=9;n<h+4;n+=5)stem(x,y,n,3.6,r+.1,r+.1,n%2?'216886':'2687AD',8,true)
   stem(x,y,h+5,2,r+.4,r+.5,cream,8,true)
   stem(x,y,h+7,3,r*.55,r*.55,'608FA6',8,true)
 }
 // A folded strip of raffia-inspired geometric diamonds on the wood.
 function diamonds(x,y,z,r){
   for(let j=0;j<10;j++){
      const a=j*TURN/10
      const p=(t,h)=>[x+cos(a+t)*r,y+sin(a+t)*r,z+h]
      for(const d of [-1,1])for(const l of [-1,1])rod(p(0,5*l),p(.27*d,0),1.1,1.1,cream,7)
      ball(...p(0,0),1.7,1.7,2.5,'CE3722')
   }
 }
 function drum(x,y,z,h,r){
   stem(x,y,z,6,r*.87,r*.78,cocoa)
   stem(x,y,z+6,h*.42,r*.74,r*.6,tan)
   stem(x,y,z+h*.34,h*.35,r*.62,r,'BB481F')
   stem(x,y,z+h*.62,h*.38,r,r,cocoa,40)
   for(const [p,c] of [[.2,cocoa],[.3,gold],[.58,'EA542A'],[.65,gold],[.91,tan],[.97,'E3A356']])stem(x,y,z+h*p,2,r*(p<.4?.79:1.04),r*(p<.4?.79:1.04),c,40)
   diamonds(x,y,z+h*.8,r+.5)
   ball(x,y,z+h+1,r*1.04,r*1.04,3,'FFCC75',0,36)
   ball(x,y,z+h+2,r*.9,r*.9,2.7,cream,0,36)
 }
 switch(id){
 case 0:{ // Kinshasa, a stylised Tour de l’Échangeur and the riverfront
   pool();ball(2,-6,6,48,20,4,'8CBE34')
   building(-28,-9,33,9);building(-15,-15,49,11);building(26,-8,36,11);building(36,0,18,8)
   for(let i=0;i<3;i++){
     const x=4+cos(i*TURN/3+.45)*6,y=sin(i*TURN/3+.45)*6
     stem(x,y,6,64,4.4,3.7,'F2DDBB')
     stem(x,y,9,57,3.55,3.55,'FFF8DB')
   }
   stem(4,0,62,4,10,15,'CC8248');stem(4,0,66,5,16,16,'295674')
   stem(4,0,71,3,17,16,cream);stem(4,0,74,4,12,9,'CCE8E8');stem(4,0,77,14,1.4,.6,'283F60')
   ball(4,0,91,2,2,2,'FF5B39')
   for(let i=0;i<8;i++)bush(-36+i*10,10,10,5+i%3)
   palm(-36,4,7,41,-4);palm(39,6,7,30,7)
   break
 }
 case 1:{ // Wooden pirogue on the river, with a load of bananas and a paddle
   pool();ball(12,-11,6,38,15,5,'91B62A')
   palm(19,-13,9,64,13);palm(7,-11,8,42,-13)
   bush(27,-3,11,11);bush(5,-9,12,10)
   function hull(u,k,side){
     const x=u*2-1
     return [x*54,11+x*6+side*(5+k*6)*(1-x*x),5+14*Math.pow(x,4)+k*12]
   }
   for(const side of [-1,1]){
     s.surface(36,8,(_,v)=>v<.15?cocoa:v<.42?'DB4226':v<.65?gold:'A04A23',(u,k)=>[hull(u,k,side),[u-.5,side,.22]])
     for(let j=0;j<28;j++)rod(hull(j/28,1,side),hull((j+1)/28,1,side),1.8,1.8,'67341C')
   }
   ball(1,11,12,41,9,4,cocoa,.11)
   for(let j=0;j<4;j++)for(let i=0;i<5-j;i++)ball(-24+7*i+j*3,9+j,17+j*4,3.5,6,3.5,(i+j)%3?'FFB716':'ADD617',.32)
   rod([-35,29,5],[24,17,48],1.8,1.8,cocoa)
   rod([-36,29,5],[-22,26,15],5,3,tan)
   break
 }
 case 2:{ // Ituri okapi
   island();bush(-34,0,13,12);bush(36,-9,14,10)
   for(const x of [-17,17])for(const y of [-7,7]){
     stem(x,y,8,24,4.7,6.4,'FFDEA6');stem(x,y,7,6,5,4.7,'35172A')
     for(let i=0;i<3;i++)stem(x,y,17+5*i,2.8,5.7+i*.4,6+i*.4,'3E1928')
   }
   ball(-1,0,38,29,16,19,'9E3824',0,32)
   rod([16,0,38],[26,2,63],12,8,'753127')
   rod([-24,-1,39],[-33,5,26],2,1,cocoa)
   ball(-33,5,25,3,3,6,'4E1B26')
   for(const side of [-1,1]){
     const x=26+side*13
     ball(x,-2,77,7,4,13,cocoa);ball(x,1,78,5,2,9,'FA8357')
     stem(26+side*5,0,76,9,2.5,1.7,'5A2B1C')
   }
   ball(26,4,66,17,15,16,'883223',0,32)
   for(const x of [18,34]){
     ball(x,13,65,8.6,7,10.5,'FFE6B5')
     ball(x,19,68,3.5,2,4.5,'250F21')
     ball(x-.8,20.9,70,1,.8,1,'FFFFFF')
   }
   ball(26,20,61,10,8,7,'532330')
   for(const x of [22,30])ball(x,27,62,1.4,1,1.6,'230F19')
   break
 }
 case 3:{
   island()
   stem(-24,-3,8,32,25,3,'17805D',10,true)
   stem(11,0,5,47,42,20,'475069',14,true)
   stem(11,0,7,23,41,31,'258C59',14,true)
   stem(11,0,51,3,20,19,'803232',24)
   ball(11,0,54,16,16,2,'FF4214',0,32);ball(10,-2,55,11,11,2,'FFAF17')
   for(let j=0;j<3;j++){
     let p=[11,0,55]
     for(let i=0;i<=12;i++){
       const a=1+j*.61+sin(i*.53)*.078,r=i?19+i*1.25:0,q=[11+cos(a)*r,sin(a)*r,54-i*2.3]
       rod(p,q,2.9-i*.17,2.9-i*.17,i<3?gold:'FF5C15',10);p=q
     }
   }
   for(const [x,z,r] of [[11,63,5],[8,71,7],[2,78,10],[-9,81,10],[-19,79,6]])ball(x,0,z,r,r*.8,r*.86,'FFF7DF')
   for(let i=0;i<8;i++)bush(i*10-35,24,12,9-i%3)
   break
 }
 case 4:{
   island()
   drum(9,-5,7,58,25);drum(-24,10,7,39,18)
   for(const [x,y,dx] of [[35,27,-21],[34,16,-13]]){rod([x,y,12],[dx,y,46],2,2,tan);ball(dx,y,46,4,4,4,cocoa)}
   break
 }
 case 5:{
   pool()
   for(const [x,y,h,r] of [[-28,-9,43,20],[24,-10,48,22],[-4,-16,58,25],[-41,3,26,11],[37,1,16,14]]){
     stem(x,y,5,h,r,r*.88,'9B4629',9,true);stem(x,y,h*.64,3,r*.97,r*.97,'C66932',9,true)
     stem(x,y,h+3,4,r*.93,r*.91,'548D29',12,true)
     bush(x-5,y-4,h+7,9)
   }
   for(let i=-3;i<4;i++){
     const x=i*4.35-3,y=12+sin(i*13)*1.2
     const col=['06A8DC','54E9FF','BEFAFC'][Math.abs(i+3)%3]
     rod([x,y-15,65],[x,y,63],3.2,3.2,col)
     rod([x,y,63],[x,y+2,7],3.2,3.7,col);ball(x,y,63,3.3,3.3,3.3,col)
     ball(x,y+3,9,5,6,6+i%3,'DDFFFF')
   }
   bush(-35,12,11,9);bush(34,7,11,9)
   break
 }
 }
}
const names=['ouest','equateur','nord_est','est','centre','sud_est']
function model(id,scale=5){
  const s=new Stage(128,116,scale,.58)
  s.origin=[64,88/.58,0]
  sculpt(s,id)
  return s.shade()
}
module.exports={model,sculpt,names}
