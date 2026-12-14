Shader "Ituri/Kivu" {
 Properties { _KivuLight ("Refracted light", 2D)="black"{} }
 SubShader {
 Tags { "Queue"="Geometry+14" "RenderType"="Opaque" }
 Pass {
 Cull Off
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #pragma target 3.5
 #include "UnityCG.cginc"
 #include "UnityLightingCommon.cginc"
 #include "Ituri.cginc"
 sampler2D _RidgeSurface,_KivuLight;
 float _RiverTime,_RunnerX;
 struct vf {float4 pos:SV_POSITION;float4 screen:TEXCOORD0;float3 world:TEXCOORD1;float3 norm:TEXCOORD2;half3 tint:COLOR;float layer:TEXCOORD3;};
 vf vert(appdata_full v){
    vf o;
    float3 p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float m=v.texcoord.z,t=_RiverTime;
    if(m>1.5 && m<2.5)p.x+=.25*v.texcoord.y*v.texcoord.y*sin(1.8*t+p.x+(p.z+_TrailOffset)*.72+v.texcoord.y);
    if(m>2.5 && m<4.5){
       p.y+=.061*sin(4.*t+v.vertex.z*3.);
       p.z+=.065*sin(t*2.+v.vertex.x);
       if(m>3.5)p.z+=.125*sin(t*12.+v.vertex.z*5.)*v.texcoord.y;
    }
    if(m>4.5 && m<5.5){
       float centre=frac((v.texcoord.x+t*1.15)/6.)*6.-6.25;
       p.y+=centre-v.texcoord.x;
       p.x+=.126*sin(2.*t+v.texcoord.y*6.+centre);
    }
    o.pos=UnityWorldToClipPos(Road(p));o.world=p;o.screen=ComputeScreenPos(o.pos);
    o.layer=m;o.tint=v.color.rgb;o.norm=UnityObjectToWorldNormal(v.normal);return o;
 }
 half4 frag(vf i):SV_Target{
    float3 p=i.world;
    float3 delta=_WorldSpaceCameraPos-p;
    float d=length(delta);
    float3 eye=normalize(delta);
    float3 n=normalize(i.norm);
    if(dot(n,eye)<0.)n=-n;
    float2 st=float2(p.x,p.z+_TrailOffset);
    float t=_RiverTime;
    float2 w=st*.123+p.y*float2(.047,.083);
    half3 noise=tex2D(_Weave,w+float2(.012,-.016)*t).rgb;
    float2 caustic=w*.83+noise.rg*.046+float2(.009*t,.007*t);
    half ridges=tex2D(_KivuLight,caustic).r;
    half secondary=tex2D(_KivuLight,caustic.yx*1.37-float2(.022*t,.01*t)).r;
    half light=.11+(.48*ridges+.28*secondary)*(.45+.81*noise.r)+noise.g*.26;
    half3 tint=i.tint;
    if(i.layer<1.5){
       half3 stone=tex2D(_RidgeSurface,st*.46+p.y*.18).rgb;
       half lines=sin(21.*st.y+st.x*4.+noise.g*6.);
       if(i.layer<.5)tint*=.79+.065*lines+stone.r*.45;
       else tint*=(.28+.9*stone.r+.27*noise.r)*lerp(half3(1,1,1),half3(.62,1.,.54),saturate(n.y));
       n=normalize(n+float3(stone.r-.5,0,stone.b-.5)*.68);
    }
    half sun=saturate(dot(n,normalize(half3(-.41,.85,.24))));
    half3 col=tint*(half3(.19,.48,.56)+half3(.62,.91,.87)*sun)*(.54+light);
    if(i.layer>2.5&&i.layer<4.5)col+=tint*.36+half3(.24,.45,.62)*pow(1.-saturate(dot(n,eye)),3.);
    if(i.layer>4.5&&i.layer<5.5){
        half edge=1.-saturate(dot(eye,n));
        clip(edge-.24);
        col=half3(.07,.49,.61)+edge*edge+pow(saturate(dot(n,normalize(half3(-.3,.7,-.6)))),24.);
    }
    if(i.layer<1.5)col*=1.-.51*exp(-dot((p.xz-float2(_RunnerX,0))*float2(1.1,.73),(p.xz-float2(_RunnerX,0))*float2(1.1,.73)));
    half3 haze=lerp(half3(.015,.13,.27),half3(.04,.48,.64),smoothstep(-.47,.19,-eye.y));
    col=lerp(col,haze,saturate(1.-exp(-.083*max(0.,d-3.))+.24*smoothstep(12.,32.,d)));
    return half4(Grade(col,i.screen),.04);
 }
 ENDCG
 }
 }
}
