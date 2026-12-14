Shader "Ituri/Katanga" {
 SubShader {
 Tags { "RenderType"="Opaque" }
 Pass {
 Cull Off
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #pragma target 3.0
 #include "UnityCG.cginc"
 #include "UnityLightingCommon.cginc"
 #include "Ituri.cginc"
 sampler2D _RidgeSurface;
 float _RunnerX;
 struct vf { float4 pos:SV_POSITION; float3 p:TEXCOORD0; float3 norm:TEXCOORD1; float4 screen:TEXCOORD2; half4 tint:COLOR; float layer:TEXCOORD3; float3 local:TEXCOORD4; float2 uv:TEXCOORD5; };
 vf vert(appdata_full v){
    vf o;
    o.p=mul(unity_ObjectToWorld,v.vertex).xyz;
    o.pos=UnityWorldToClipPos(Road(o.p));
    o.screen=ComputeScreenPos(o.pos);
    o.norm=UnityObjectToWorldNormal(v.normal);
    o.local=v.vertex.xyz; o.uv=v.texcoord.xy; o.tint=v.color;o.layer=v.texcoord.z;
    return o;
 }
 half3 lamp(float3 p,float3 n,float3 eye,float3 offset,half gloss){
    float d2=dot(offset,offset);
    half3 dir=normalize(offset);
    half shine=pow(saturate(dot(n,normalize(dir+eye))),28)*gloss;
    return half3(1.,.51,.19)*((.54+.74*saturate(dot(n,dir))+shine*2.2)*10./(1.6+d2)+.33/(.08+d2));
 }
 half4 frag(vf i):SV_Target{
    float3 p=i.p;
    float3 q=p+float3(0,0,_TrailOffset);
    half3 eye=normalize(_WorldSpaceCameraPos-p);
    half3 n=normalize(i.norm);
    if(dot(n,eye)<0)n=-n;
    float z=frac((q.z+5.)/15.)*15.-7.5;
    float dz=z-(z>0?7.5:-7.5);
    half3 albedo=i.tint.rgb;
    half gloss=.22;
    if(i.layer>.5 && i.layer<1.5){
       float2 uv=float2(q.z+.38*q.x,q.y+.42*q.x+.25*sin(q.z*1.6));
       half3 a=tex2D(_RidgeSurface,uv*float2(.24,.53)).rgb;
       half3 b=tex2D(_Weave,uv*.096).rgb;
       half vein=smoothstep(.46,.73,b.g+.24*(a.b-.5)+a.g*.32);
       albedo=lerp(albedo,half3(.048,.45,.42),vein*.86)*(.21+1.13*a.r+.18*a.b);
       n=normalize(n+half3(a.b-.5,a.r-.5,b.g-.5)*.88);
       gloss=.38+vein*.61;
    }else if(i.layer>1.5 && i.layer<2.5){
       half3 a=tex2D(_RidgeSurface,q.xz*1.2).rgb;
       half sleeper=abs(frac(q.z/.6)-.5);
       half shade=.45+.55*smoothstep(.17,.32,sleeper);
       albedo*=shade*(.13+.78*a.r+.18*a.b);
       n=normalize(n+half3(a.r-.5,0,a.b-.5)*1.8);
    }else if(i.layer>2.5 && i.layer<3.5){
       gloss=1.;
       half lip=smoothstep(.01,.17,min(i.uv.x,1.-i.uv.x));
       half stripe=tex2D(_Weave,q.xz*float2(6.5,.32)).r;
       albedo=lerp(half3(.23,.133,.074),half3(.51,.53,.56),lip)*(.7+.42*stripe);
       n.x+=(i.uv.x-.5)*.64;
       n=normalize(n);
    }else if(i.layer>3.5){
       return half4(Grade(half3(2.,1.47,.63),i.screen),0);
    }else{
       float2 wood=float2(i.local.x+i.local.y,i.local.z+i.local.y*abs(n.z));
       albedo*=.46+.73*tex2D(_RidgeSurface,wood*.35).b;
    }
    half3 light=lamp(p,n,eye,float3(3.07-p.x,2.72-p.y,-z),gloss)
               +lamp(p,n,eye,float3(-3.07-p.x,2.72-p.y,-dz),gloss);
    float2 delta=p.xz-float2(_RunnerX,0);
    half head=1./(1.+.32*delta.x*delta.x+.094*(p.z-3.)*(p.z-3.));
    light+=half3(.22,.39,.54)*(.64+.58*max(0.,n.y)) + half3(.93,.84,.68)*head;
    half3 col=albedo*light;
    if(i.layer>2.5)col+=half3(.21,.31,.39)*pow(1.-saturate(n.y*eye.y),2.);
    if(p.y<.015)col*=1.-.81*exp(-dot(delta,delta)*1.36);
    half haze=smoothstep(3.,40.,p.z);
    col=lerp(col,half3(.096,.225,.254),haze);
    return half4(Grade(col,i.screen),haze*.18);
 }
 ENDCG
 }
 }
}
