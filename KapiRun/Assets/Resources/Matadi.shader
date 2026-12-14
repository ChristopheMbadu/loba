Shader "Ituri/Matadi" {
 SubShader {
 Tags {"RenderType"="Opaque"}
 Pass {
 Tags { "LightMode"="ForwardBase" }
 Cull Off
 CGPROGRAM
 #pragma target 3.5
 #pragma vertex vert
 #pragma fragment frag
 #pragma multi_compile_fwdbase nolightmap nodirlightmap nodynlightmap novertexlight
 #include "UnityCG.cginc"
 #include "AutoLight.cginc"
 #include "UnityLightingCommon.cginc"
 #include "Ituri.cginc"
 sampler2D _RidgeSurface;
 float4 _Hooves;
 float _RunnerX;
 struct vf {float4 pos:SV_POSITION;float4 screen:TEXCOORD0;float3 p:TEXCOORD1;float3 norm:TEXCOORD2;float3 local:TEXCOORD3;float layer:TEXCOORD4;half3 tint:COLOR;SHADOW_COORDS(5)};
 vf vert(appdata_full v){
    vf o;
    o.p=mul(unity_ObjectToWorld,v.vertex).xyz;
    o.pos=UnityWorldToClipPos(o.p);o.screen=ComputeScreenPos(o.pos);
    o.norm=UnityObjectToWorldNormal(v.normal);o.local=v.vertex.xyz;
    o.tint=v.color.rgb;o.layer=v.texcoord.z;TRANSFER_SHADOW(o);return o;
 }
 half4 frag(vf i):SV_Target{
    float3 p=i.p;
    float3 v=normalize(_WorldSpaceCameraPos-p);
    float3 n=normalize(i.norm);
    if(dot(v,n)<0.)n=-n;
    half3 color=i.tint;
    float2 uv=float2(i.local.x+i.local.z*.81,i.local.y+i.local.z*.38);
    half rough=.56;
    if(i.layer>.5&&i.layer<1.5){
        float2 q=p.xz+float2(0,_TrailOffset);
        half3 stone=tex2D(_RidgeSurface,q*.31).rgb;
        half3 grit=tex2D(_Weave,q*1.76).rgb;
        half3 wear=tex2D(_Weave,q*.137).rgb;
        float2 seam=abs(frac(q/float2(3.2,3.)+.5)-.5);
        seam.x=abs(frac(q.x/3.2)-.5);
        float edge=min(seam.x,seam.y);
        color*=.48+.45*stone.r+.32*grit.g+.16*wear.r;
        half stripe=abs(abs(p.x)-2.71);
        half scuff=smoothstep(.19,.49,stone.r+.32*(grit.b-.5)-stone.g*.33);
        half yellow=(1.-smoothstep(.051,.071,stripe))*scuff;
        color=lerp(color,half3(.98,.66,.113),yellow);
        if(p.x< -2.97)color=lerp(color,lerp(half3(.14,.135,.13),half3(.99,.64,.09),step(.5,frac((q.y+q.x)*1.6))),.88*scuff);
        color*=.46+.54*smoothstep(.001,.006,edge);
        half damp=smoothstep(.49,.65,wear.g+.17*(grit.g-.5)+.12*stone.g);
        color*=1.-.4*damp;
        rough=.67-.54*damp;
        n=normalize(n+half3(grit.g-.5,0,grit.r-.5)*(.31-.26*damp));
        float trail=abs(abs(q.x)-1.08+sin(q.y*.25)*.12);
        color*=1.-.19*(1.-smoothstep(.11,.24,trail))*(.44+.74*grit.r);
        float shadow=abs(frac((q.y+p.x*.57-1.76)/15.+.5)-.5)*15.;
        color*=.68+.32*smoothstep(.04,.19,shadow);
        color*=.65+.35*smoothstep(0.,1.17,3.5-p.x);
        float2 d=p.xz-float2(_RunnerX,0);
        color*=1.-.71*exp(-dot(d*float2(1.3,.92),d*float2(1.3,.92)))*saturate(_Hooves.z);
    } else if(i.layer>2.5){
        half a=tex2D(_Weave,uv*.061).g;
        color*=.47+.98*a;
    }else{
        half3 chipped=tex2D(_Weave,uv*.69).rgb;
        half stain=tex2D(_Weave,uv*float2(1.45,.067)).g;
        color*=.75+.34*chipped.g+.19*(stain-.5);
        color=lerp(color,half3(.32,.147,.078),.49*smoothstep(.71,.96,stain*.64+.5*chipped.b));
        if(i.layer<.5 && abs(p.x)>3.85)color*=.66+.34*smoothstep(.01,.56,p.y);
        rough=.42;
    }
    half3 sun=normalize(half3(-.66,.61,-.41));
    half nl=saturate(dot(n,sun));
    half3 lit=color*(half3(.49,.57,.65)+half3(1.02,.79,.53)*nl);
    half shine=pow(saturate(dot(normalize(sun+v),n)),lerp(110.,9.,rough));
    lit+=half3(.87,.73,.49)*shine*(1.-rough)*.58;
    float3 r=reflect(-v,n);
    half f=pow(1.-saturate(dot(n,v)),3.);
    lit+=half3(.59,.76,.89)*f*(1.-rough)*.55;
    if(i.layer>.5&&i.layer<1.5)lit+=half3(1.,.79,.42)*pow(saturate(dot(r,normalize(float3(-.17,.32,1)))),56.)*(1.-rough);
    lit*=.56+.44*SHADOW_ATTENUATION(i);
    float range=distance(p,_WorldSpaceCameraPos);
    half haze=(1.-exp(-max(0.,range-8.)*.0082))*lerp(1.,.71,smoothstep(0.,13.,p.y));
    lit=lerp(lit,half3(.68,.74,.78),haze);
    return half4(Grade(lit,i.screen),.018);
 }
 ENDCG
 }
 UsePass "Legacy Shaders/VertexLit/SHADOWCASTER"
 }
}
