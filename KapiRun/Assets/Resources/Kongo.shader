Shader "Ituri/Kongo" {
 SubShader {
 Tags {"RenderType"="Opaque"}
 CGINCLUDE
 #include "UnityCG.cginc"
 #include "UnityLightingCommon.cginc"
 #include "Ituri.cginc"
 sampler2D _Bough;
 float _VillageTime;
 float3 villagePos(appdata_full v){
    float3 p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float k=v.texcoord.z;
    float phase=(p.z+_TrailOffset)*.51+p.x*.72+_VillageTime*1.81;
    if(k==3.||k==4.)p.x+=sin(phase)*.102*v.texcoord.y;
    if(k==7.||k==8.)p.z+=v.texcoord.y*v.texcoord.y*(.112*sin(phase)+.046*cos(p.x*10+_VillageTime*3.1));
    return k==9.?p:Road(p);
 }
 ENDCG
 Pass {
 Tags {"LightMode"="ForwardBase"}
 Cull Off
 CGPROGRAM
 #pragma target 3.5
 #pragma vertex vert
 #pragma fragment frag
 #pragma multi_compile_fwdbase nolightmap nodirlightmap nodynlightmap novertexlight
 #include "AutoLight.cginc"
 sampler2D _RidgeSurface;
 float4 _Hooves;
 struct vf{float4 pos:SV_POSITION;float3 p:TEXCOORD0;float3 n:TEXCOORD1;float3 uv:TEXCOORD2;float4 screen:TEXCOORD3;half3 tint:COLOR;SHADOW_COORDS(4)};
 vf vert(appdata_full v){
    vf o;
    o.p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float3 w=villagePos(v);
    v.vertex.xyz=mul(unity_WorldToObject,float4(w,1)).xyz;
    o.pos=UnityWorldToClipPos(w);
    o.n=UnityObjectToWorldNormal(v.normal);
    o.uv=v.texcoord.xyz;o.screen=ComputeScreenPos(o.pos);o.tint=v.color.rgb;
    TRANSFER_SHADOW(o);return o;
 }
 half4 frag(vf i):SV_Target{
    float k=i.uv.z;
    float3 p=i.p;
    float2 q=p.xz+float2(0,_TrailOffset);
    half3 n=normalize(i.n);
    if(dot(n,_WorldSpaceCameraPos-p)<0.)n=-n;
    half3 c=i.tint;
    half shadow=SHADOW_ATTENUATION(i);
    half3 sun=normalize(half3(-.59,.76,-.38));
    float2 uv=i.uv.xy;
    float2 st=float2(p.x+.81*q.y,p.y);
    half wrap=.13;
    if(k==1.){
        half3 grit=tex2D(_Weave,q*1.82).rgb;
        half3 earth=tex2D(_RidgeSurface,q*.258).rgb;
        half3 noise=tex2D(_Weave,q*.117).rgb;
        half margin=smoothstep(2.99,3.83,abs(p.x)+noise.b*.69+grit.g*.17);
        c=lerp(half3(.52,.219,.109),half3(.928,.595,.327),saturate(noise.r+.23*earth.r));
        c*=.34+.54*earth.r+.41*grit.g+.32*noise.b;
        c=lerp(c,c*half3(.58,.84,.47),margin);
        c*=1.-.14*smoothstep(.54,.64,noise.g+.16*earth.r);
        c*=.7+.3*smoothstep(0.,.84,4.1-abs(p.x));
        float2 d=(p.xz-_Hooves.xy)*float2(1.36,.94);
        c*=1.-.73*exp(-dot(d,d))*saturate(_Hooves.z);
        n=normalize(n+half3(grit.r-.5,0,grit.g-.5)*.51);
    }else if(k==2.){
        half r=tex2D(_Weave,st*float2(.93,.15)).a;
        c*=.58+.83*r+.16*sin(p.y*37.+r*2.);
    }else if(k==3.){
        c*=.62+.6*uv.y+.11*cos(uv.x*37.);
        c+=half3(.16,.11,.015)*smoothstep(.84,1.,uv.y);
        wrap=.48;
    }else if(k==4.){
        half4 leaves=tex2D(_Bough,uv);
        clip(leaves.a-.34);
        c*=leaves.rgb*half3(1.42,1.29,1.21)*(.81+.43*uv.y);
        n=normalize(half3(n.x*.42,.66,n.z*.42));
        wrap=.44;
    }else if(k==5.){
        float2 straw=uv*float2(6.8,.58);
        half grain=tex2D(_Weave,straw).a;
        half shade=tex2D(_Weave,uv*float2(2.7,1.8)).g;
        half row=frac(uv.y*6.+.36*shade);
        c*=.39+.72*grain+.5*shade+.28*row;
        c*=.68+.32*smoothstep(.005,.084,uv.y);
    }else if(k==6.){
        half ring=frac(uv.y*17);
        c*=.62+.41*ring+.27*sin(uv.x*172.+3.14*floor(uv.y*17.));
    }else if(k==7.||k==8.){
        float2 tile=abs(frac(uv*float2(3,4))-.5);
        float d=tile.x+tile.y;
        half motif=k==7.?step(.5,frac(d*3.+.22)):step(.5,frac(max(tile.x,tile.y)*3.6+d*.72));
        half hem=step(.431,abs(uv.x-.5));
        c=lerp(c,half3(.98,.77,.42),abs(motif-hem));
        if(abs(uv.y-.5)>.434)c=lerp(half3(.171,.095,.05),half3(.93,.67,.25),step(.5,frac(uv.x*15.)));
        c*=.89+.24*tex2D(_Weave,uv*3.).r;
    }else if(k==9.){
        half a=tex2Dlod(_Weave,float4(p.xy*.083,0,1)).b;
        half b=tex2Dlod(_Weave,float4(p.xz*.13,0,1)).r;
        c*=.33+.84*a+.52*b;
    }else{
        half grain=tex2D(_Weave,st*.58).g;
        half stain=tex2D(_Weave,st*float2(.214,.095)).b;
        c*=.67+.46*grain+.28*stain;
        c*=.63+.37*smoothstep(.08,.72,p.y);
    }
    half light=saturate((dot(n,sun)+wrap)/(1.+wrap));
    c*=half3(.52,.59,.69)+half3(1.05,.84,.55)*light;
    c*=.56+.44*shadow;
    float range=distance(_WorldSpaceCameraPos,p);
    float mist=k==9.?.34+.49*smoothstep(60.,126.,range):.61*smoothstep(7.,56.,range);
    c=lerp(c,half3(.78,.823,.788),mist);
    return half4(Grade(c,i.screen),.034);
 }
 ENDCG
 }
 Pass {
 Tags {"LightMode"="ShadowCaster"}
 Cull Off
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #pragma multi_compile_shadowcaster
 struct vf { V2F_SHADOW_CASTER; float3 uv:TEXCOORD1; };
 vf vert(appdata_full v){
    vf o;o.uv=v.texcoord.xyz;
    v.vertex.xyz=mul(unity_WorldToObject,float4(villagePos(v),1));
    TRANSFER_SHADOW_CASTER_NORMALOFFSET(o)
    return o;
 }
 float4 frag(vf i):SV_Target{
    if(i.uv.z==4.)clip(tex2D(_Bough,i.uv.xy).a-.34);
    SHADOW_CASTER_FRAGMENT(i)
 }
 ENDCG
 }
 }
}
