Shader "Kin/Delta" {
 SubShader {
 Tags {"RenderType"="Opaque"}
 Pass {
 Cull Off
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #pragma target 3.0
 #include "UnityCG.cginc"
 #include "Ituri.cginc"
 float _RiverTime;
 struct data {float4 clip:SV_POSITION; float3 p:TEXCOORD0; half3 n:TEXCOORD1; float3 local:TEXCOORD2; half4 color:COLOR;};
 data vert(appdata_full v){
   data o;
   float kind=round(v.color.a*255);
   if(kind==3.){
      float fall=sqrt(max(0.,9.1-v.vertex.y));
      v.vertex.z+=.058*sin(fall*8.-_RiverTime*5.+v.vertex.x*5.)*saturate(fall);
   }
   if(kind==6.) v.vertex.x+=.045*sin(_RiverTime*2.+v.vertex.y*2.+v.vertex.z);
   o.clip=UnityWorldToClipPos(Road(mul(unity_ObjectToWorld,v.vertex).xyz));
   o.p=mul(unity_ObjectToWorld,v.vertex).xyz;
   o.n=UnityObjectToWorldNormal(v.normal);
   o.local=v.vertex.xyz;o.color=v.color;return o;
 }
 half hash(float2 p){
    float3 v=frac(float3(p.xyx)*float3(.1031,.103,.0973));
    v+=dot(v,v.yzx+33.33);return frac((v.x+v.y)*v.z);
 }
 half4 frag(data i):SV_Target{
   float3 p=i.p,q=i.local;
   float dist=distance(_WorldSpaceCameraPos,p);
   float mode=round(255*i.color.a);
   float3 v=normalize(_WorldSpaceCameraPos-p),n=normalize(i.n);
   if(dot(n,v)<0)n=-n;
   float3 l=normalize(float3(.42,.56,.72)),h=normalize(l+v);
   float2 uv=float2(abs(n.x)>.6?q.z:q.x,q.y);
   float3 c=i.color.rgb;
   if(mode>5.5){
     c*=.55+.55*abs(dot(n,l))+.32*tex2D(_Weave,q.xy*.65).r;
     c+=half3(.18,.24,.05)*pow(saturate(dot(-l,v)),4.);
   }else if(mode>4.5){
     c*=.7+.37*tex2D(_Weave,uv*.17).g+.31*max(n.y,0.);
   }else if(mode>2.5){
     float t=_RiverTime;
     // Equal intervals in flight time stretch as the falling water accelerates.
     float fall=sqrt(max(.05,9.35-q.y));
     float2 a=float2(q.x+.053*q.z+.035*sin(7.*fall-4.*t+q.x*4.),-4.7*fall);
     half r=tex2D(_Weave,a*float2(.88,.084)+float2(0,t*.53)).g;
     half f=tex2D(_Weave,a*float2(2.13,.16)+float2(0,t*.81)).b;
     float mist=saturate(1.-q.y*.64);
     if(mode>3.5){
       f=tex2D(_Weave,q.xz*.68+t*.33).r;
       c=lerp(half3(.26,.63,.69),half3(.91,1,.97),f*.88+n.y*.36);
     }else{
       half veil=tex2D(_Weave,a*float2(.32,.085)+float2(.33,t*.36)).r;
       clip(r+f*.36+.37*veil-.52);
       r*=.57+.82*veil;
       c=lerp(float3(.045,.28,.4),float3(.73,.99,1.),smoothstep(.31,.92,r+.31*f+.32*mist));
       c+=.25*smoothstep(.64,.78,f);
       c=lerp(c,half3(.81,.94,.99),mist*(.45+.43*f));
     }
   } else if(mode>1.5){
     c*=1.12;
   } else {
     // GGX distribution, Smith masking, Schlick Fresnel and a sky reflection.
     half grain=tex2D(_Weave,uv*.41).r;
     half rough=.29+.22*grain;
     half a2=rough*rough*rough*rough;
     half nv=saturate(dot(n,v)),nl=saturate(dot(n,l)),nh=saturate(dot(n,h));
     half d=nh*nh*(a2-1)+1;
     half k=(rough+1)*(rough+1)*.125;
     half3 F=lerp(.048,c,.57); F+=(1-F)*pow(1.-saturate(dot(v,h)),5.);
     half3 spec=a2*F/(12.566*d*d*(nl*(1-k)+k)*(nv*(1-k)+k)+.00001);
     c=c*(.46+nl*.48+.15*grain)+spec*nl+(.08+.34*pow(1.-nv,3.))*half3(.23,.58,.72);
     if(mode>.5 && abs(n.y)<.5){
       float2 grid=uv*float2(2.7,2.05);
       float2 cell=frac(grid);
       half lit=hash(floor(grid));
       half blinds=hash(float2(floor(grid.x*.25),floor(grid.y*.2)));
       c*=.72+.5*blinds;
       half panel=step(.09,cell.x)*step(.23,cell.y)*step(cell.y,.85);
       panel*=.42+.58*step(.54,cell.y);
       c+=half3(.04,.12,.17)*smoothstep(.14,.79,nv)*blinds;
       c+=panel*step(.58+.16*blinds,lit)*lerp(half3(.16,.81,.96),half3(1,.49,.2),step(.91,lit))*(.18+.48*lit);
       c+=.11*step(.935,cell.y);
     }
   }
   // Optical depth of an exponential layer of river fog along the eye ray.
   float dy=(p.y-_WorldSpaceCameraPos.y)*.19;
   float integral=abs(dy)<.001?1.:(1.-exp(-dy))/dy;
   half fog=1.-exp(-.012*dist*exp(-.19*(_WorldSpaceCameraPos.y-3.))*integral);
   fog=saturate(fog+.46*smoothstep(53.,126.,dist));
   half3 haze=lerp(half3(.12,.41,.53),half3(.73,.45,.62),smoothstep(48.,135.,dist));
   c=lerp(c,haze,fog*(mode==2?.64:.95));
   // Rolling district meshes vanish into mist before their section is recycled.
   if(abs(q.z)<20. && abs(p.z-q.z)>1. && mode!=4 && abs(p.x)>2.8)
       c=lerp(c,_MistFar.rgb,smoothstep(34.,53.,p.z));
   c+=half3(.035,.13,.19)*exp(-abs(p.y-4.)*.32)*smoothstep(4.,40.,dist);
   return half4(c,lerp(1.,.34*smoothstep(10.,50.,dist),_FocusPass));
 }
 ENDCG
 }
 }
}
