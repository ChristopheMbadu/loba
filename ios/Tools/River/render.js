// Y is up, +Z is upriver. One mesh set is shared by the sun, reflected and main views.
function riverRenderer(canvas,meshes){
 const g=canvas.getContext('webgl',{antialias:true,alpha:true,depth:true,preserveDrawingBuffer:false})
 if(!g)throw Error('WebGL')
 const {sin,cos,sqrt,PI,min,max,abs,floor}=Math, clamp=x=>max(0,min(1,x)),mix=(a,b,u)=>a+(b-a)*u,ease=u=>clamp(u)**2*(3-2*clamp(u))
 function shader(v,f){
  const p=g.createProgram()
  for(const [type,src] of [[g.VERTEX_SHADER,v],[g.FRAGMENT_SHADER,f]]){
   let s=g.createShader(type);g.shaderSource(s,src);g.compileShader(s)
   if(!g.getShaderParameter(s,g.COMPILE_STATUS))throw Error(g.getShaderInfoLog(s))
   g.attachShader(p,s);g.deleteShader(s)
  }
  ;['point','normal','paint','kind'].forEach((n,i)=>g.bindAttribLocation(p,i,n))
  g.linkProgram(p);if(!g.getProgramParameter(p,g.LINK_STATUS))throw Error(g.getProgramInfoLog(p))
  let o={p}
  for(const n of 'view frame boat dip animal sun model pass outfit pool shade'.split(' '))o[n]=g.getUniformLocation(p,n)
  return o
 }
 const common=`
 precision highp float;
 uniform vec4 view,frame,boat,sun;
 uniform sampler2D shade;
 const vec3 lamp=vec3(0.467,0.784,0.408);
 vec3 projectSun(vec3 p){
   p.z-=8.;
   return vec3(dot(p,vec3(.658,0.,-.753)),dot(p,vec3(-.590,.620,-.516)),-dot(p,lamp))/vec3(10.,10.,16.);
 }
 float shadow(vec3 p,float bias){
   vec3 h=projectSun(p)*.5+.5;
   float z=h.z-bias;
   vec2 delta=vec2(.00054,.00054);
   vec4 s=vec4(texture2D(shade,h.xy+delta).r,texture2D(shade,h.xy-delta).r,texture2D(shade,h.xy+vec2(delta.x,-delta.y)).r,texture2D(shade,h.xy+vec2(-delta.x,delta.y)).r);
   return 1.-dot(smoothstep(vec4(z-.0016),vec4(z+.0016),s),vec4(.25));
 }
 float hash(vec2 p){
   vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);
 }
 float noise(vec2 p){
   vec2 u=fract(p);u=u*u*(3.-2.*u);vec2 j=floor(p);
   return mix(mix(hash(j),hash(j+vec2(1,0)),u.x),mix(hash(j+vec2(0,1)),hash(j+1.),u.x),u.y);
 }
 vec3 horizon(){return mix(vec3(1.,.882,.645),vec3(1.,.567,.38),sun.w);}
 vec3 air(vec3 c,float d){
   float haze=1.-exp(-max(0.,d-6.)*.032);
   return mix(c,mix(vec3(.235,.617,.723),horizon(),.34+sun.w*.44),haze);
 }
 `
 const vertex=`
 precision highp float;
 attribute vec3 point,normal,paint;attribute float kind;
 uniform mat4 model;uniform float pass,outfit;
 varying vec3 pos,n,col,local;
 varying float mat;
 vec3 world(){
   vec3 p=point/2700.;
   local=p;
   vec3 normalBend=normal;
   if(kind>=17.&&kind<=19.){
    // A wave travels from the shoulder into the propulsive lobe. Bend normals too.
    float phase=frame.x*12.1+model[0].w-6.55*p.z;
    float a=max(p.z+.26,0.);
    float bend=.205*a*a*sin(phase);
    if(kind==18.)p.z+=.022*sin(phase+p.y*9.)*smoothstep(.16,.28,abs(p.y));
    float slope=.41*a*sin(phase)-1.34*a*a*cos(phase);
    p.x+=bend-.009*sin(phase+2.4);
    normalBend.z-=slope*normal.x;
    if(kind==18.)p.x+=.036*sin(phase*1.35+p.y*11.)*smoothstep(.093,.174,abs(p.x));
   }
   if(kind==21.){
    float w=smoothstep(-.015,.81,-p.y);
    p.x+=w*.13*sin(frame.x*2.38+p.y*2.8);
    p.z+=w*.082*sin(frame.x*1.65+p.y*3.8);
   }
   if(kind==24.)p.y+=.033*p.x*sin(1.46*frame.x+model[3].x*3.8+p.x*4.);
   if(kind==23.)p.x+=.127*p.y*sin(1.53*frame.x+p.y*2.93+model[3].x);
   pos=(model*vec4(p,1.)).xyz;
   if(kind==16.)pos.x+=.106*p.y*sin(frame.x*1.74);

   if(kind==8.)pos.xy+=vec2(.026,.063)*p.z*sin(p.z*9.+frame.x*5.);
   if(kind==6.)pos.yz+=vec2(.026,.047)*p.x*sin(p.x*8.+frame.x*5.);
   if(kind==5.||kind==9.){
    float gust=sin(frame.x*1.36+pos.x*.58+(pos.z+frame.y)*.45+frame.w*.58);
    float flex=kind==9.?length(p.xz-vec2(.79,-.12))*.098:max(0.,p.y)*.032;
    pos.xz+=flex*vec2(gust,.39*sin(frame.x*2.1+pos.x));
    pos.y+=flex*.43*sin(frame.x*3.+p.x);
   }
   if(kind==13.){
    float breeze=sin(frame.x*1.7+pos.x*.72+frame.w*.72+(pos.z+frame.y)*.65);
    pos.xz+=vec2(.058,.021)*breeze;
    pos.y+=.042*sin(p.x*3.5+p.z*2.9+frame.x*3.)*breeze;
   }
   if(kind==15.)pos.y+=.085*sin(frame.x*6.+p.z*6.+p.x*8.);
   if(kind==10.)pos.y+=.034*sin(frame.x*1.43+.71*(frame.y+pos.z)+.66*(pos.x+frame.w));
   if(kind==11.)pos.y+=.19*abs(p.x)*sin(frame.x*6.+model[3].z);
   col=paint;mat=kind;
   if(outfit>1.5&&paint.r>paint.b*1.27)col=outfit>2.5?paint.gbr:paint.brg;
   n=mat3(model)*normalBend;
   return pos;
 }
 `
 const depth=shader(common+vertex+`void main(){gl_Position=vec4(projectSun(world()),1.);}`,`
 precision highp float;
 void main(){gl_FragColor=vec4(vec3(gl_FragCoord.z),1.);}`)
 const solid=shader(common+vertex+`
 void main(){
   vec3 p=world();p.y=p.y*min(pass,1.)-frame.z;
   float z=p.z*view.z-p.y*view.w;
   gl_Position=vec4(p.x*view.x,(p.y*view.z+p.z*view.w)*view.y,z*1.002-.25,z);
 }`,common+`
 varying vec3 pos,n,col,local;
 varying float mat;
 uniform float pass;
 void main(){
   if(pos.y<-.005)discard;
   vec3 eye=normalize(vec3(0.,frame.z*pass,0.)-pos);
   vec3 N=normalize(n+vec3(.00002));
   if(dot(N,eye)<0.)N=-N;
   float light=dot(lamp,N);
   float occlusion=0.;
   if(pass>0. && pos.z<19.)occlusion=shadow(pos+N*.027,.002)*(1.-smoothstep(13.,19.,pos.z));
   float diffuse=smoothstep(-.37,1.,light)*(1.-occlusion*.86);
   vec3 accent=mix(vec3(1.04,.91,.72),vec3(1.1,.56,.34),sun.w);
   vec3 ambient=vec3(.692,.685,.792)+.122*N.y;
   vec3 base=col;
   if(mat>3.5&&mat<4.5){
    float grain=noise(vec2(local.z*5.+local.x*9.,local.y*101.+sin(local.z*6.)*1.4));
    base*=.915+.154*grain;
   }
   if(mat>4.5&&mat<5.5)base*=.78+min(1.,max(0.,local.y))*.21;
   vec3 halfV=normalize(eye+lamp);
   float spec=pow(clamp(dot(halfV,N),0.,1.),32.);
   float edge=pow(1.-max(0.,dot(N,eye)),3.);
   if(mat>11.5&&mat<12.5)base*=.82+.26*noise(local.xz*28.+local.y*.9);
   if(mat>12.5&&mat<13.5)base*=.89+.2*noise(local.xz*6.);
   if(mat>6.5&&mat<7.5){
    float patch=noise(local.xz*4.+local.y*.84)+.32*noise(local.xz*15.);
    base=mix(base,vec3(.247,.463,.136),smoothstep(.64,.97,patch+.24*N.y));
   }
   vec3 c=base*(ambient+accent*diffuse*.60);
   c+=accent*(.09*spec+.13*edge)*(.27+.73*diffuse);
   if(mat>.5&&mat<3.5){
    // Edge light on velvet, broad key on the face and sharp reflections on the eyes.
    float fur=hash(floor(local.xy*680.+local.z*121.))-.5;
    c=base*(vec3(.942,.868,.852)+.145*N.y+.365*diffuse*accent+.028*fur-.119*occlusion);
    c+=vec3(1.,.79,.48)*edge*(.12+.64*diffuse)+spec*.061;
    if(mat>1.5&&mat<2.5)c=base*(.96+.092*N.y)+vec3(.3,.30,.29)*spec+.095*edge;
    if(mat>2.5)c+=.135*spec;
   }
   c*=.8+.2*smoothstep(.00,.32,pos.y);
   if(mat>12.5&&mat<13.5)c+=base*vec3(.48,.31,.04)*max(0.,-light)*(1.-occlusion);
   if(mat>13.5&&mat<14.5){
    float spray=noise(vec2(local.x*15.,local.y*1.3+frame.x*6.));
    c=mix(vec3(.32,.76,.79),vec3(.92,1.,.98),spray+.18*sin(local.x*37.)+.18);
   }
   if(mat>14.5&&mat<15.5)c=vec3(.82,.989,.97);
   if(mat>16.5&&mat<19.5){
    float roll=dot(N,normalize(vec3(.24,.72,-.9)));
    float sheen=pow(max(0.,roll),5.);
    vec3 film=.52+.48*cos(vec3(2.1,4.2,5.7)+roll*4.7+local.z*2.);
    if(mat<17.5){
     vec2 st=local.zy*vec2(27.,32.);
     st.x+=.5*mod(floor(st.y),2.);
     vec2 cell=fract(st)-.5;
     float line=smoothstep(.38,.54,cell.x+cell.y*cell.y*.78);
     float metallic=(1.-smoothstep(.024,.075,abs(local.y-.032)))*.33;
     float scales=smoothstep(-.31,-.23,local.z)*(1.-smoothstep(.26,.35,local.z));
     float glint=hash(floor(st));
     c=base*(.88+.22*N.y+.18*diffuse+.15*sheen);
     c*=1.+scales*((glint-.52)*.18-.17*line);
     c+=film*(.12+.17*sheen)*(1.-metallic*2.6)+vec3(.91,1.,1.)*(spec*.75+.14*edge);
     c+=scales*vec3(.65,.95,1.)*pow(max(0.,sin(glint*27.+frame.x*2.2)),24.)*.23*sheen;
    }else if(mat<18.5){
     c=base*(.72+.31*abs(light))+.072*film;
    }else c=base*(.94+.13*N.y)+.38*spec;
   }
   if(mat>19.5&&mat<21.5){
    vec2 f=vec2(local.x+.34*local.z,local.y);
    f.x+=.018*sin(f.y*27.+f.x*5.);
    float tufts=noise(f*vec2(110.,19.))-.5;
    float fibre=noise(f*vec2(580.,94.))-.5;
    float wrap=.43+.57*max(0.,light);
    float contact=1.-.15*(1.-smoothstep(.01,.19,local.y+.12))-.16*max(0.,-N.y);
    c=base*(vec3(.78,.74,.75)+.14*N.y+accent*(.54*wrap+.13*diffuse)+tufts*.16+fibre*.23-occlusion*.20)*contact;
    c+=vec3(1.,.69,.29)*edge*(.18+.69*diffuse)+.037*spec;
   }
   if(mat>23.5&&mat<24.5){
    c=base*(.75+.46*abs(light)+.11*noise(local.xy*74.))+.21*edge*vec3(.6,.93,.41);
   }
   if(mat>21.5&&mat<22.5){
    float groove=noise(vec2(local.x*7.,local.y*63.+sin(local.x*11.)+local.z*21.))+noise(local.xy*165.+local.z*83.)*.31;
    c*=.67+.5*groove;
    c*=.71+.29*smoothstep(.04,.32,abs(local.x));
   }
   if(sun.z>.01){
    vec2 q=(pos.xy+pos.z*vec2(.7,.66))*vec2(5.,6.);
    float caustic=abs(noise(q+frame.x*.46)-noise(q*1.26-frame.x*.61));
    float glimmer=.108*(1.-smoothstep(.0,.1,caustic))*smoothstep(-.3,.9,N.y);
    c=c*vec3(.88,1.,1.05)+vec3(.45,.94,1.)*glimmer;
    float floorMask=1.-smoothstep(.89,1.27,pos.y);
    float grit=noise(pos.xz*78.)*.142+noise(pos.xz*11.)*.28;
    float shadeBed=.44+.34*smoothstep(.4,2.3,abs(pos.x)+abs(pos.z-4.66));
    c*=mix(1.,shadeBed+grit,floorMask);
    c=mix(c,vec3(.019,.222,.282),.57*floorMask);
    c=mix(c,vec3(.027,.41,.47),1.-exp(-.198*max(pos.z-3.4,0.)));
   }else c=air(c,pos.z);
   gl_FragColor=vec4(c,1.);
 }`)
 const env=shader('attribute vec2 point;varying vec2 uv;void main(){uv=point;gl_Position=vec4(point,0.,1.);}',common+`
 varying vec2 uv;
 uniform sampler2D pool;uniform vec4 dip,animal;
 vec3 sky(vec2 ray){
  float d=length(ray-sun.xy);
  vec3 zenith=mix(vec3(.053,.56,.86),vec3(.319,.212,.587),sun.w);
  vec3 c=mix(horizon(),zenith,smoothstep(.028,.47,ray.y));
  vec2 q=ray*vec2(6.,14.)+vec2(frame.x*.006,0.);
  float cloud=noise(q)+.48*noise(q*2.7)+.15*noise(q*6.);
  c=mix(c,vec3(1.,.924,.812),smoothstep(.91,1.31,cloud)*.68);
  c+=vec3(1.,.633,.217)*(.61*exp(-d*10.)+.89*(1.-smoothstep(.052,.054,d)));
  for(int i=0;i<3;i++){
   float k=2.-float(i);
   float u=ray.x*4.+k*9.+frame.y*.008;
   float h=.012+.063*k+.10*noise(vec2(u,k))+.024*noise(vec2(u*4.,k))+.01*noise(vec2(u*15.,k));
   h*=.49+.48*smoothstep(.0,.3,abs(ray.x-.11));
   vec3 ridge=mix(vec3(.036,.282,.365),horizon(),.42+.184*k);
   ridge+=vec3(.21,.132,.07)*exp(-abs(ray.x-sun.x)*9.);
   ridge=mix(ridge,horizon(),.6*(1.-smoothstep(-.07,.077,ray.y)));
   c=mix(c,ridge,1.-smoothstep(h-.002,h+.002,ray.y));
  }
  return c;
 }
 void main(){
  float t=frame.x;
  if(sun.z>.01){
    vec2 w=uv+vec2(.24,-.02);
    float a=.75*w.x-.44*w.y;
    float beams=noise(vec2(a*15.+.43*t,.11*t))*.38+noise(vec2(a*5.-.18*t,.19*t))*.49;
    float depth=clamp(.45+.45*uv.y,0.,1.);
    vec3 color=mix(vec3(.012,.078,.18),vec3(.013,.69,.68),depth);
    color+=vec3(.48,.96,.72)*beams*depth*depth;
    vec2 wave=vec2(uv.x*9.,1./max(.05,1.15-uv.y)*5.);
    color+=smoothstep(.52,.98,uv.y)*vec3(.32,.7,.59)*smoothstep(.4,.8,noise(wave+vec2(t,-t)));
    gl_FragColor=vec4(color*(1.-.12*dot(uv,uv)),1.);return;
  }
  if(sun.z<-.5){
    // Out-of-focus canopy with soft pools of light behind the perched guenon
    vec2 p=uv*vec2(.53,1.)+vec2(.027*sin(.63*t),.009*t);
    float halo=exp(-1.32*length(p-vec2(.39,.59)));
    float grove=noise(p*3.8)+.46*noise(p*7.);
    vec3 forest=mix(vec3(.014,.106,.125),vec3(.075,.42,.289),grove*.79);
    forest+=vec3(.78,.68,.24)*halo*grove*.78;
    for(int i=0;i<3;i++){
     vec2 q=p*(3.8+float(i)*3.1)+float(i)*.44;
     float b=hash(floor(q));
     float disc=length(fract(q)-.5+.34*vec2(b-.5,hash(floor(q)+2.)-.5));
     forest+=vec3(.89,1.,.58)*(.035+.291*halo)*smoothstep(.42,.93,b)*(1.-smoothstep(.17*b,.32,disc));
    }
    gl_FragColor=vec4(forest*(1.-.21*dot(uv,uv)),1.);return;
  }
  vec2 q=uv/view.xy;
  float o=q.y*view.z-view.w,z=view.z+q.y*view.w;
  vec2 ray=vec2(q.x,o)/max(.012,z);
  vec3 c;
  if(ray.y>=-.061)c=sky(ray);
  else{
   vec2 p=vec2(q.x,z)*frame.z/(-o);
   vec2 w=p+vec2(frame.w,frame.y);
   vec2 coord=w*vec2(1.6,6.8);
   float fine=noise(coord*2.27+vec2(t*.76,t*.92));
   float ripple=noise(coord+vec2(-t*.38,t*1.5)+vec2(fine*.5));
   float swell=noise(coord*.42+vec2(t*.32,t*.68));
   float n=.27*fine+.42*ripple+.31*swell;
   vec2 b=p-boat.xy;
   float bow=b.y*cos(boat.z)+b.x*sin(boat.z);
   float side=b.x*cos(boat.z)-b.y*sin(boat.z);
   float ow=length(vec2(side,bow*.35));
   float fo=abs(side)-(.69-.183*bow);
   float splash=(1.-smoothstep(.01,.18,abs(fo+(n-.5)*.44)))*smoothstep(-5.,-1.8,bow)*(1.-smoothstep(-.4,1.33,bow));
   float sm=(1.-smoothstep(.53,1.5,ow));
   float lens=clamp(8./p.y,.20,1.12);
   float fresnel=.043+.86*pow(1.-clamp(-o/length(vec3(q,1.)),0.,1.),4.);
   float rough=.62+.82*splash*boat.w+.57*(1.-smoothstep(.0,.66,length(p-dip.xy)))*dip.z;
   vec2 offset=vec2(swell+ripple-1.,n-.5)*vec2(.032,.071)*lens*rough;
   vec4 r=texture2D(pool,clamp(uv*.5+.5+offset,vec2(.002),vec2(.998)));
   float x=abs(ray.x-sun.x+(.5-swell)*.155);
   vec3 deep=mix(vec3(.014,.292,.403),vec3(.086,.647,.641),clamp(.28+n*.68+p.y*.004,0.,1.));
   deep=mix(deep,vec3(.16,.245,.477),sun.w*.74);
   float shine=exp(-x*10.)*smoothstep(3.,16.,p.y);
   vec3 reflected=mix(horizon()*.86+shine*.18,r.rgb,r.a);
   c=mix(deep,reflected,.11+.34*r.a+fresnel*(.41+.22*r.a));
   float sh=shadow(vec3(p.x,0.,p.y),.003)*(1.-smoothstep(13.,17.,p.y));
   c*=1.-sh*.25-.37*sm;
   c+=vec3(.96,.684,.349)*shine*(.2+smoothstep(.535,.72,n))*(1.-r.a*.86);
   c+=vec3(.62,.923,.971)*smoothstep(.735,.846,n)*.35;
   float line=abs(sin(ow*19.-t*4.8+n*6.));
   float bladeD=length(p-dip.xy);
   float radial=abs(fract(bladeD*3.9-t*1.87+.18*n)-.5);
   float arc=(1.-smoothstep(.02,.103,radial))*(1.-smoothstep(.1,.84,bladeD))*dip.z;
   float hd=length((p-animal.xy)*vec2(1.,.70));
   float hr=abs(fract(hd*2.45-t*.9+.13*n)-.5);
   float surface=(1.-smoothstep(.015,.076,hr))*(1.-smoothstep(.56,1.68,hd))*animal.z;
   float ring=.46*surface+arc*.69+sm*(1.-smoothstep(.02,.24,line))*.215;
   c=mix(c,vec3(.78,1.,.934),min(1.,ring+splash*boat.w*(.03+n)*smoothstep(.21,.73,n)));
   c=mix(c,sky(ray),smoothstep(-.112,-.061,ray.y));
  }
  c*=1.-.095*dot(uv,uv);
  gl_FragColor=vec4(c,1.);
 }`)
 function buffer(target,data){
  const b=g.createBuffer();g.bindBuffer(target,b);g.bufferData(target,data,g.STATIC_DRAW);return b
 }
 const quad=buffer(g.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]))
 const shapes={}
 for(const [key,[count,encoded]] of Object.entries(meshes)){
  const bytes=Uint8Array.from(atob(encoded),c=>c.charCodeAt(0))
  const v=buffer(g.ARRAY_BUFFER,bytes.subarray(0,count*14))
  const tri=new Uint16Array(bytes.buffer,count*14)
  shapes[key]={v,ix:buffer(g.ELEMENT_ARRAY_BUFFER,tri),n:tri.length}
 }
 function target(w,h){
  let tex=g.createTexture(),depth=g.createRenderbuffer(),fbo=g.createFramebuffer()
  g.bindTexture(g.TEXTURE_2D,tex)
  for(let n of [g.TEXTURE_WRAP_S,g.TEXTURE_WRAP_T])g.texParameteri(g.TEXTURE_2D,n,g.CLAMP_TO_EDGE)
  for(let n of [g.TEXTURE_MIN_FILTER,g.TEXTURE_MAG_FILTER])g.texParameteri(g.TEXTURE_2D,n,g.LINEAR)
  g.texImage2D(g.TEXTURE_2D,0,g.RGBA,w,h,0,g.RGBA,g.UNSIGNED_BYTE,null)
  g.bindRenderbuffer(g.RENDERBUFFER,depth);g.renderbufferStorage(g.RENDERBUFFER,g.DEPTH_COMPONENT16,w,h)
  g.bindFramebuffer(g.FRAMEBUFFER,fbo)
  g.framebufferTexture2D(g.FRAMEBUFFER,g.COLOR_ATTACHMENT0,g.TEXTURE_2D,tex,0)
  g.framebufferRenderbuffer(g.FRAMEBUFFER,g.DEPTH_ATTACHMENT,g.RENDERBUFFER,depth)
  if(g.checkFramebufferStatus(g.FRAMEBUFFER)!==g.FRAMEBUFFER_COMPLETE)throw Error('River surface')
  g.bindTexture(g.TEXTURE_2D,null)
  return {w,h,fbo,tex}
 }
 const shade=target(1024,1024),pool=target(512,928)
 const bend=z=>1.32*sin(.083*z)+.42*sin(.168*z)
 const add=(a,b)=>a.map((v,i)=>v+b[i]),scale=(a,s)=>a.map(v=>v*s),sub=(a,b)=>add(a,scale(b,-1))
 const unit=a=>scale(a,1/(Math.hypot(...a)||1)),cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a]
 function axes(y,p=0,r=0){
  let A=[cos(y),0,-sin(y)],B=[sin(y)*sin(p),cos(p),cos(y)*sin(p)]
  return [add(scale(A,cos(r)),scale(B,sin(r))),sub(scale(B,cos(r)),scale(A,sin(r))),cross(A,B)]
 }
 const apply=(m,[x,y,z])=>add(add(scale(m[0],x),scale(m[1],y)),scale(m[2],z))
 const mult=(a,b)=>b.map(v=>apply(a,v))
 const identity=axes(0)
 function draw({time:t,distance:d,x,heading,gate,stage,still,home,turnIn=0,finish,portrait=false,travel=0,speed=0,bankAngle=0,drive=0,hand=1,expedition=false,sightings=null,sunlight=0,watch=0,dive=0,paintID=0,scarfID=0,low=false}){
  let intro=portrait||home||finish?1:ease(turnIn)
  const ratio=canvas.width/canvas.height,f=portrait?1.39:min(.858,max(.44,ratio*1.235))
  const fast=expedition?ease((d-114)/17)*ease((170-d)/11):0
  const sway=still||!expedition?0:sin(PI*travel/6.7)
  const pitch=(dive||watch)?0:portrait?.301:mix(.343,.25,intro)+sway*(.021*sin(t*1.64)+fast*.012*sin(t*8)),sy=sin(pitch),cy=cos(pitch)
  const height=watch?2.38:dive?2:portrait?2.34:mix(3.52,2.34,intro)-sway*.38,boat=portrait?5.13:mix(6.56,5.56,intro)
  const lag=sway*(.35*heading+.135*sin(t*.97)),cx=x*.69-lag+bend(d+boat),bx=x*.31+lag-.28*intro,evening=sunlight+(1-sunlight)*ease((d-100)/50)
  const zoom=watch?1+.11*ease((4.6-watch)/4.6):dive?1+.036*sin(PI*dive/5.4):1+.062*sway,view=[2*f*zoom/ratio,2*f*zoom,cy,sy],frame=[t,d,height,cx],sun=[.144,.153-.066*evening,watch?-1:dive,watch||dive?0:evening]
  const groups={};let animal=[0,-20,0,0]
  function place(k,p,size=1,m=identity){
   let [x,y,z]=p
   if(z < -3||z>49||abs(x)>(z+3)*ratio/(2*f)+9)return
   let S=typeof size==='number'?[size,size,size]:size
   ;(groups[k]??=[]).push([...scale(m[0],S[0]),0,...scale(m[1],S[1]),0,...scale(m[2],S[2]),0,x,y,z,1])
  }
  function guenon(origin,scaleFactor,angle,clock){
   const base=axes(angle)
   function part(name,offset,rotation=identity,size=[1,1,1]){
    place(name,add(origin,apply(base,scale(offset,scaleFactor))),scale(size,scaleFactor),mult(base,rotation))
   }
   part('bough',[0,0,0])
   part('guenonTail',[0,0,0])
   const breath=.012*sin(clock*3.1)
   part('guenon',[0,0,0],identity,[1,1+breath,1])
   const age=clock%4.6
   const nod=ease((age-.55)/.38)-ease((age-3.52)/.69)
   const pick=ease((age-1.18)/.46)-ease((age-2.04)/.47)
   const lift=ease((age-1.56)/.75)-ease((age-3.1)/.96)
   const taste=lift*(.5+.5*sin(17*age))
   const look=axes(-angle-.59+.64*nod+.055*sin(age*2*PI/4.6)-pick*.61,-.086+.066*sin(age*4*PI/4.6)-.31*pick-.084*lift+.054*taste,.153*sin(2.17*age)*nod)
   const skull=[0,.742+breath*.65-.016*pick,-.09]
   part('guenonHead',skull,look)
   const blink=1-.987*max(ease(1-abs(age-.69)/.117),ease(1-abs(age-2.44)/.103),ease(1-abs(age-3.67)/.113))
   part('guenonEyes',add(skull,apply(look,[.004*sin(age*3.),.018-.009*pick,0])),look,[1,blink,1])
   const start=[.353,.112,-.047], mouth=add(skull,apply(look,[.021,-.214+.016*taste,-.315]))
   const wrist=add(add(scale(start,1-lift),scale(mouth,lift)),[.046*sin(PI*lift),.046*sin(PI*lift),-.094*sin(PI*lift)])
   const shoulder=[.138,.523+breath*.52,-.052]
   const delta=sub(wrist,shoulder), reach=Math.hypot(...delta), line=unit(delta)
   const pole=cross(line,cross([.83,-1,.04],line))
   const elbow=add(add(shoulder,scale(delta,.5)),scale(unit(pole),sqrt(max(0,.232**2-reach**2*.25))))
   function link(name,a,b){
    const y=unit(sub(b,a)),x=unit(cross(y,[0,0,1]))
    part(name,a,[x,y,cross(x,y)],[1,Math.hypot(...sub(b,a))/.232,1])
   }
   link('guenonUpper',shoulder,elbow);link('forearm',elbow,wrist)
   const grip=axes(.31*lift,-.13*lift,.21*lift)
   part('paw',wrist,grip);part('fig',wrist,grip)
  }
  function tetra(p,size,rotation,seed){
   const num=groups.tetra?.length||0
   place('tetra',p,size,rotation)
   // Unused homogeneous component carries a per-fish tail beat offset.
   if(groups.tetra?.length>num)groups.tetra[num][3]=seed
  }
  if(!portrait&&!watch&&!dive){
   if(expedition){
    for(const j of [0,1,2,3,4,5,6,7,8]){
     const dz=j*21-d, z=dz+14, mid=bend(j*21+14)-cx
     if(z<.5||z>38)continue
     if(j===0||j===5||j===8){
      if(sightings?.[j]!==3)place('market',[mid-4.96,.35,z],1.12,axes(-1.02))
      if(sightings?.[j]!==2)place('ferry',[mid+4.23,.04+.055*sin(t*2),z+3+1.26*sin(t*.47)],.91,axes(.18,.034*sin(t)))
      if(!j)for(let i=-2;i<=2;i++)place('tower',[mid+i*5,0,z+19+abs(i)*2],.8+.17*sin(i))
     }
     const subject=sightings?.[j]
     if(subject===2||(!sightings&&(j===2||j===3||j===1))){
      const s=j===2?-1:1,a=s*.94+.09*sin(t*.81),q=axes(a)
      const base=[mid+s*4.52,.045,z+1.5]
      place('elephant',base,1.12,q)
      place('trunk',add(base,apply(q,[0,1.557,-1.14])),1.12,mult(q,axes(.19*sin(t*1.61),.15+.55*ease(.5+.5*sin(t*1.32)))))
     }
     if(subject===3||(!sightings&&j===3))guenon([mid-3.19,2.17,z+.76],1.44,-.33,t)
     if(subject===5)for(let f=0;f<3;f++)place('bird',[mid+1.72*sin(t*.8+f*.66),1.68+.44*cos(f+t),z+f*.68],.93,axes(.34,0,.19*sin(t*3+f)))
     if(subject===1){
      const sink=ease((10.8-z)/4.4),hx=mid-2.49+.13*sin(t*.63)
      place('hippo',[hx,-.12+.042*sin(t*1.93)-sink*.88,z],.99,axes(-.52,-.25*sin(PI*sink)))
      if(z<17)animal=[hx,z,1-sink,sink]
     }
     if(subject===4||(!sightings&&(j===4||j===5||j===8))){
      // A single short breach. Paired impact jets mark entry and exit.
      const age=(t+j*.83)%4.8,way=j===5?-1:1
      for(let h=0;h<2;h++){
       const u=age-h*.71, tz=z-1.39+h*1.77,tx=mid-way*(1.77-h*.51)
       if(u>=0&&u<1.22){
        const vy=4.52-9.81*u
        tetra([tx+way*3.38*u,-.31+u*(4.52-4.905*u),tz],.79,axes(-way*1.57,Math.atan2(vy,3.38)),j+h)
       }
       for(const hit of [.077,.846]){
        const v=u-hit
        if(v<0||v>.53)continue
        for(let i=0;i<13;i++){
         const a=i*2.4,y=v*(1.81+.66*sin(a*4.3)-4.905*v)
         if(y>0)place('drop',[tx+way*3.38*hit+v*(cos(a)*1.4+.64*way),y,tz+v*1.34*sin(a)],1.11-.94*v)
        }
       }
      }
     }
     if(j===6||j===7)for(let h=0;h<18;h++)
      place('drop',[mid+sin(h*41)*3.16,.024+.12*Math.max(0,sin(h*45+t*4)),z+(h*5.2-t*1.3)%8],2.1)
    }
    for(let i=0;i<6;i++){
     const a=t*.94+i*2.4, o=[2.59*sin(a*.71),1.75+.43*sin(a*1.42),8+2*cos(a)]
     for(const s of [-1,1])place('wing',o,.63,axes(a,0,(s<0?PI:0)+s*(.48+.75*sin(t*14+i))))
     place('drift',[2.47*sin(i*71),max(.027,3.7-((t*.66+i*.81)%5)),7+i*1.73-.49*(t%5)],.87,axes(a))
    }
   }
   const base=floor(d/6)
   for(let j=base;j<=base+8;j++){
    if(expedition&&j>=32)continue
    let z=j*6+1-d,mid=bend(z+d)-cx
    for(const k of [-1,1]){
     let r=sin(j*171.56+k*76.81),u=z+1.23*k,bank=mid+k*(8.85+.5*r)
     const coast=(name,off,h,along,s,a=0)=>place(name,[bank+k*off,h,u+along],s,axes(a))
     coast('bank',0,-.19,0,[1,.96,1.09])
     const canyon=j>=12&&j<=(expedition?28:21), village=j>=(expedition?29:22)
     if(canyon&&j!==15&&j!==18)coast('cliff',.36,-.32,0,1.02+.36*r,j)
     coast('canopy',1.35,.76,0,1.37+.28*r,j)
     const falls=canyon&&((j===15&&k===1)||(j===18&&k===-1))
     if(falls){
      const yaw=k<0?1.33:-1.76
      coast('ledge',-3.17,0,0,1,yaw)
      coast('falls',-3.17,0,0,1,yaw)
      coast('fern',-3.12,4.22,1.55,.61,j)
      continue
     }
     if(u<(low?21:34)&&u>-.4&&!canyon&&(!village||j%2)){
      coast((j+k+7)%3?'silkTree':'grove',-1.81+.36*r,.33,.11,[.82+.06*r,1.11+.16*r,.97+.12*r],1.76*j+k)
     }
     if(u>35)continue
     coast('canopy',-.85,.07,1.16,.78+.22*r,2*j)
     const hut=(village?j%3!==1:(j+2*k+5)%6===0)&&!canyon
     if(hut&&(!expedition||![2,6,9,13,20,30].includes(j)))coast('home',-3.68,.35,1.05,.91,-k*1.24)
     if((!hut||r<.35)&&(j%3!==1||k===1))coast('palm',-3.26,.23,-1.48,1.14+.24*r,-k*.86+j*.66)
     if(u>26)continue
     coast('reeds',-4.53,.015,-.62,.79+.22*r,j)
     coast('reeds',-4.23,.015,1.44,1.02-.26*r,j+.9)
     if(!hut)coast('fern',-3.72,.43,.84,.93+.23*r,j)
     coast('fern',-3.68,.34,-2.35,.8-.31*r,j*.47)
     coast('ginger',-4.09,.34,-1.39,.92+.17*r,j)
     if(j%2)coast('ginger',-3.94,.32,-2.56,.77-.15*r,-j)
     coast('rock',-4.19,-.11,.03,.91+.34*r,1.3*j)
     coast('pads',-4.94,.01,-1.46,.91,j)
     if(u<21)coast('pads',-4.82,.01,1.27,1.19,-j)
    }
    if(!sightings&&j%4===2){
     const dz=z-.35-boat,side=j%8===2?1:-1
     const dive=ease((5.55-dz)/4.3),bob=.044*sin(t*1.74+j)
     const hx=mid+side*(2.64+.17*sin(t*.56)+dive*.29),hz=z-.35+.23*sin(t*.63)
     const angle=side*(.59+.22*sin(t*.84)+.34*dive)
     place('hippo',[hx,-.123+bob-dive*.82,hz],.99,axes(angle,-.23*sin(PI*dive)+.033*sin(t*2)))
     if(dz>-4&&dz<14)animal=[hx,hz,1-dive,dive]
    }
   }
   for(let j=0;j<5;j++)place('bird',[6*sin(t*.28)+j,5.15+.25*sin(j+t*3),17+j*1.73],.68,axes(.66,0,.11*sin(j+t*2)))
   for(const rel of [gate,gate-21,gate+21]){
    const z=rel+boat,mid=bend(d+z)-cx
    if((expedition&&d+rel>180)||z<1||z>38)continue
    place('island',[mid,-.11,z],.86)
    place('rock',[mid+.255,.005,z-.41],.59,axes(.143))
    place('rock',[mid-.322,-.13,z-.52],.54,axes(1.7))
    place('ginger',[mid,.299,z],.941,axes((z+d-boat)*2))
    place('pads',[mid-.61,0,z-.85],.69)
    for(let s of [-1,1])place('marker',[mid+s*3.57,.01,z],1,axes(s===1?PI:0))
   }
  }
  const stroke=travel*2*PI/1.34
  const moving=ease(travel/.38)*ease((6.7-travel)/.65)
  const yaw=2.39*intro+heading+.019*sin(t*1.7)
  const wave=(l,h)=>.033*sin(1.43*t+.71*(d+h)+.66*l)+.016*sin(t*2.53-.94*(d+h)+1.4*l)
  const pitchBoat=(wave(0,-1.7)-wave(0,1.7))/3.4-.0038*drive
  const root=axes(yaw,pitchBoat,bankAngle+.51*(wave(.75,0)-wave(-.75,0))-.026*moving*sin(stroke))
  const center=[bx,.023+wave(0,0),boat]
  function part(k,p,size=1,m=identity){place(k,add(center,apply(root,p)),size,mult(root,m))}
  part('pirogue',[0,0,0]);part('pennant',[0,1.38,-1.88])
  const rock=.058*sin(stroke)*moving+.01*sin(t*2.4)
  const neck=[0,1.122+.012*sin(t*2.8),-.102+rock]
  part('body',neck,1,axes(0,rock*.86))
  part('scarf',neck,1,axes(0,rock*.86))
  part('silk',add(neck,[-.115,-.059,-.176]),1,axes(.32+.12*sin(t*2),.23+.095*sin(t*4)+.37*moving))
  const head=axes(intro*.67+.112*sin(t*1.62)+heading*.71,-.048+.048*sin(t*2.4),-.036+.041*cos(t*1.7))
  function facial(k,o=[0,0,0],s=1,m=identity){part(k,add(neck,apply(head,o)),s,mult(head,m))}
  facial('face');facial('brows',[0,.014*sin(t*3.7),0])
  const blink=still?0:Math.pow(max(0,cos(t*1.72-2.34)),180)
  facial('eyes',[0,.335*blink,0],[1,1-.96*blink,1])
  for(const s of [-1,1]){
   let pivot=[s*.279,.57,-.13],twist=axes(0,0,s*(.033*sin(t*3)+.096*Math.pow(max(0,sin(t*3.6+s)),13)))
   facial(s===1?'ear0':'ear1',sub(pivot,apply(twist,pivot)),1,twist)
  }
  function segment(k,a,b,width=1){
   let v=sub(b,a),axis=unit(v),across=unit(cross(axis,[0,0,1]))
   part(k,a,[width,Math.hypot(...v),width],[across,axis,cross(across,axis)])
  }
  const clearanceLift=ease((7.15-Math.abs(gate-.62))/2.65)*moving
  const lift=Math.max(clearanceLift,moving*Math.max(0,-sin(stroke)))
  const top=[.038+.029*sin(t)+.111*clearanceLift,1.047+.023*cos(t*2)+.12*lift-.21*clearanceLift,.39+rock-.09*clearanceLift]
  const blade=add(top,scale(unit([1.71-1.55*clearanceLift,-1.20+.54*lift+.56*clearanceLift,(-.18+moving*.914*cos(stroke)+.06*sin(t*2))*(1-clearanceLift)+2*clearanceLift]),2.143))
  segment('oar',top,blade)
  for(const side of [-1,1]){
   const hand=add(top,scale(sub(blade,top),side===1?.326:0))
   const shoulder=[side*.205,.96,-.12+rock]
   const elbow=add(scale(add(shoulder,hand),.5),[.152*side,-.086,.004])
   segment('upper',shoulder,elbow);segment('fore',elbow,hand)
   part('hoof',hand,1.18,axes(side*.54,-.59))
  }
  const dip=add(center,apply(root,blade))
  const contact=clamp(.63-5*dip[1])
  if(moving>.15&&!still&&clearanceLift<.01){
   for(let j=0;j<9;j++){
    const u=(travel/1.34+.565-j*.013)%1
    if(u<.26){
     const a=u/.26,r=a*(.15+.048*j),h=(.15+.055*(j%4))*4*a*(1-a)
     const local=[1.58+r*cos(j*2.41),h,-.52+r*sin(j*2.41)-a*speed*.34]
     const drop=add(center,apply(root,local))
     place('drop',drop,.66+.3*sin(j*3))
    }
   }
  }
  function bind(o,pass){
   g.useProgram(o.p);g.uniform4fv(o.frame,frame);g.uniform4fv(o.view,view);g.uniform4fv(o.sun,sun)
   g.uniform4fv(o.animal,animal);g.uniform4f(o.dip,dip[0],dip[2],contact,0);g.uniform4f(o.boat,bx,boat,yaw,.035+.96*clamp(speed/4.2));g.uniform1f(o.pass,pass)
   g.uniform1i(o.shade,0);g.uniform1i(o.pool,1)
  }
  function paint(pass){
   bind(pass===0?depth:solid,pass)
   g.enable(g.DEPTH_TEST)
   for(const i of [0,1,2,3])g.enableVertexAttribArray(i)
   for(const k in groups){
    if(pass<0&&['bird','pads','drop'].includes(k))continue
    if(!pass&&['eyes','brows','pads','bird','drop'].includes(k))continue
    if(pass!==0)g.uniform1f(solid.outfit,1+(k==='pirogue'?paintID:(k==='silk'||k==='scarf'?scarfID:0)))
    const b=shapes[k];g.bindBuffer(g.ARRAY_BUFFER,b.v);g.bindBuffer(g.ELEMENT_ARRAY_BUFFER,b.ix)
    g.vertexAttribPointer(0,3,g.SHORT,false,14,0);g.vertexAttribPointer(1,3,g.BYTE,true,14,6)
    g.vertexAttribPointer(2,3,g.UNSIGNED_BYTE,true,14,9);g.vertexAttribPointer(3,1,g.UNSIGNED_BYTE,false,14,12)
    for(const m of groups[k]){
     if(pass!==1&&((k==='silkTree'||k==='grove')&&m[14]>15))continue
     if(pass!==1&&(m[14]>21||m[14]<-.6))continue
     g.uniformMatrix4fv(pass===0?depth.model:solid.model,false,m)
     g.drawElements(g.TRIANGLES,b.n,g.UNSIGNED_SHORT,0)
    }
   }
  }
  function clear(o,a){
   g.bindFramebuffer(g.FRAMEBUFFER,o?.fbo||null);g.viewport(0,0,o?.w||canvas.width,o?.h||canvas.height)
   g.clearColor(a,a,a,a);g.clear(g.COLOR_BUFFER_BIT|g.DEPTH_BUFFER_BIT)
  }
  function texture(i,v){g.activeTexture(g.TEXTURE0+i);g.bindTexture(g.TEXTURE_2D,v)}
  if(watch||dive){
   for(const k of Object.keys(groups))delete groups[k]
  }
  if(watch){
   const age=4.6-watch
   guenon([.032*sin(.95*age),2.02,2.65],1,-.24,age)
   for(let i=0;i<4;i++){
    const s=i%2?1:-1
    const z=i<2?2.52:2.28, outside=z*ratio/(2*f)
    place('foliage',[s*(outside+.063+.084*(i%2)),i<2?3.59+.15*s:1.18+.17*s,z],i===0||i===3?.97:.72,axes(s<0?0:PI,0,i<2?.04:.62))
    place('foliage',[s*(3.92*ratio/(2*f)+.05),i<2?2.98+.16*s:1.65,3.92],.86,axes(s<0?0:PI,0,i<2?.6:-.7))
   }
  }
  if(dive){
   const age=5.4-dive
   place('gravel',[0,0,6.45],1)
   place('snag',[.81,.88,7.3],1.3,axes(PI-.31))
   place('snag',[-1.28,.82,6.55],1.06,axes(-.76))
   for(let j=0;j<6;j++)place('eelgrass',[j*.87-2.24,.95,7.7+.72*sin(j)],[.93,1.68+.54*sin(j*2),.84],axes(j))
   place('treasure',[.11,1.213,4.65],.92,axes(.36,-.12))
   for(let i=0;i<12;i++){
    const s=i%2?1:-1
    place('eelgrass',[s*(.75+.096*i),.91,3.28+i*.37],.68+.44*(.5+.5*sin(i*3.8)),axes(i*.54))
    if(i%3!==2)place('riverPlant',[s*(.82+.06*i),.89,3.7+i*.35],.62+.24*cos(i*2),axes(i))
    place('rock',[s*(1.61+.36*cos(i)),.81,4+i*.34],.57+.27*sin(i),axes(i*3.4))
   }
   for(let i=0;i<(low?7:12);i++){
    const u=age*.73+i*2.41
    tetra([2.5*sin(u),3.17+.47*sin(1.22*u+i*.5),6.07+1.06*cos(u)+.078*i],.64+.11*sin(i),axes(Math.atan2(-2.5*cos(u),1.06*sin(u)),Math.atan2(.5734*cos(1.22*u+i*.5),Math.hypot(2.5*cos(u),1.06*sin(u)))),i*4.82)
   }
   // Foreground shoal follows curved paths. Align the nose with the tangent.
   function swim(x,y,z,vx,vy,vz,w,i){
    tetra([x,y,z],w,axes(Math.atan2(-vx,-vz),Math.atan2(vy,Math.hypot(vx,vz)),.105*sin(i+age*3.2)),i)
   }
   const a=age*1.22
   swim(-1.12+.706*age+.102*sin(a),2.22+.123*sin(a),3.14+.26*cos(a),.706+.124*cos(a),.15*cos(a),-.317*sin(a),.951,3.3)
   swim(-1.92+.774*age,2.88+.095*cos(a),4.55-.18*sin(a),.774,-.116*sin(a),-.22*cos(a),.73,2)
   swim(3.38-.872*age,1.77+.103*sin(a+.42),3.41+.16*sin(a),-.872,.126*cos(a+.42),.195*cos(a),.82,7)
  }
  texture(0,null);texture(1,null)
  clear(shade,1);paint(0);texture(0,shade.tex)
  if(!portrait&&!watch&&!dive){clear(pool,0);paint(-1);texture(1,pool.tex)}
  clear(null,0)
  if(!portrait){
   g.disable(g.DEPTH_TEST)
   for(const i of [1,2,3])g.disableVertexAttribArray(i)
   bind(env,1);g.bindBuffer(g.ARRAY_BUFFER,quad);g.vertexAttribPointer(0,2,g.FLOAT,false,0,0);g.drawArrays(g.TRIANGLES,0,3)
  }
  paint(1)
 }
 return draw
}
