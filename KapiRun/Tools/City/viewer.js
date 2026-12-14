import * as T from '../../Build/loom/node_modules/three/build/three.webgpu.js';
import {OrbitControls} from '../../Build/loom/node_modules/three/examples/jsm/controls/OrbitControls.js';
const read=id=>document.getElementById(id);
async function unpack(id){
 const bytes=Uint8Array.from(atob(read(id).textContent),v=>v.charCodeAt(0));
 return new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer()
}
async function start(){
 const renderer=new T.WebGPURenderer({antialias:true,alpha:false});
 await renderer.init();
 document.body.appendChild(renderer.domElement);
 const scene=new T.Scene(),cam=new T.PerspectiveCamera(66,1,.05,200);
 const orbit=new OrbitControls(cam,renderer.domElement);
 orbit.maxPolarAngle=Math.PI*.527;orbit.minDistance=1;orbit.maxDistance=44;
 scene.background=new T.Color(0xffb197);scene.fog=new T.FogExp2(0x586e93,.015);
 renderer.toneMapping=T.ACESFilmicToneMapping;renderer.toneMappingExposure=1.18;
 renderer.setPixelRatio(Math.min(devicePixelRatio,1.65));
 let draw=()=>renderer.render(scene,cam);
 function size(){renderer.setSize(innerWidth,innerHeight);cam.aspect=innerWidth/innerHeight;cam.updateProjectionMatrix();draw()}
 scene.add(new T.HemisphereLight(0xcfe5ff,0xfbd7b3,1.75));
 const sun=new T.DirectionalLight(0xffda94,2.6);sun.position.set(-3,6,-6);scene.add(sun);
 for(const i of [-1,1]){
    const l=new T.PointLight(i<0?0x29faff:0xff296c,30,8,2);
    l.position.set(i*2.5,1.25,.2);scene.add(l)
 }
 const b=new DataView(await unpack('model'));
 const canopy=new T.DataTexture(new Uint8Array(await unpack('canopy')),512,512);
 canopy.needsUpdate=true;canopy.generateMipmaps=true;canopy.minFilter=T.LinearMipmapLinearFilter;
 let offset=0;
 function u32(){offset+=4;return b.getUint32(offset-4,true)}
 while(offset<b.byteLength){
    const kind=u32(),count=u32(),n=u32(),p=new Float32Array(count*3),c=new Float32Array(count*3),norm=new Float32Array(count*3),uv=new Float32Array(count*2);
    for(let i=0;i<count;i++){
      for(let j=0;j<3;j++){
        const sign=j===2?-1:1;
        p[3*i+j]=sign*b.getInt16(offset+j*2,true)/200;
        norm[3*i+j]=sign*b.getInt8(offset+6+j)/127;
        c[3*i+j]=(b.getUint8(offset+9+j)/255)**2.2;
      }
      if(kind===1){c[i*3]*=.2;c[i*3+1]*=.31;c[i*3+2]*=.47}
      uv[i*2]=b.getUint8(offset+13)/255;uv[i*2+1]=b.getUint8(offset+14)/255;
      offset+=15;
    }
    const geo=new T.BufferGeometry(),indices=new Uint32Array(n);
    for(let i=0;i<n;i+=3){indices[i]=u32();indices[i+2]=u32();indices[i+1]=u32()}
    geo.setIndex(new T.BufferAttribute(indices,1));
    for(let [key,data,len] of [['position',p,3],['normal',norm,3],['color',c,3],['uv',uv,2]])geo.setAttribute(key,new T.BufferAttribute(data,len));
    const mat=kind===22?new T.MeshBasicMaterial({toneMapped:false}):new T.MeshStandardMaterial({metalness:[20,21,1].includes(kind)?.42:.03,roughness:[10,1,21].includes(kind)?.21:.6});
    mat.vertexColors=true;mat.side=T.DoubleSide;
    if(kind===3){mat.map=canopy;mat.alphaTest=.42}
    if(kind===23){mat.emissive.setHex(0x197d95);mat.transparent=true;mat.opacity=.86}
    scene.add(new T.Mesh(geo,mat))
 }
 const views=[[[.14,2.94,4.3],[0,1.44,-3]],[[2.13,1.25,-1.66],[0,1.1,0]],[[0,4.2,-18],[0,3,-37]],[[0,9,-31],[0,12,-55]]];
 function view(i){
   cam.position.fromArray(views[i][0]);orbit.target.fromArray(views[i][1]);orbit.update();
   document.querySelectorAll('button').forEach((b,k)=>b.setAttribute('aria-pressed',String(k===i)));
   draw()
 }
 document.querySelectorAll('button').forEach((b,i)=>b.onclick=()=>view(i));
 addEventListener('resize',size);orbit.addEventListener('change',draw);
 size();view(0);read('status').textContent=(renderer.backend.isWebGPUBackend?'WebGPU':'WebGL 2')+'  /  Drag to orbit · Pinch to zoom';
}
start().catch(e=>read('status').textContent='Viewer error · '+e.message);
