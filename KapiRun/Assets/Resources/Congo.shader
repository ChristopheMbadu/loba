Shader "Ituri/Congo" {
 SubShader {
 Tags { "Queue"="Geometry+12" "RenderType"="Opaque" }
 Pass {
 Cull Off
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #pragma target 3.5
 #include "UnityCG.cginc"
 #include "UnityLightingCommon.cginc"
 #include "Ituri.cginc"
 float4 _Weather;float4 _Pirogue,_Blade,_RiverPath[16];
 float _RiverTime,_RiverDetail;
 sampler2D _RiverMirror;
 struct vf {float4 pos:SV_POSITION;float4 screen:TEXCOORD0;float3 world:TEXCOORD1;};
 vf vert(appdata_full v){
    vf o;
    float3 p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float t=_RiverTime;
    p.y+=.022*sin(3.*p.x+1.7*(p.z+_TrailOffset)+t)+.016*sin(p.x*2.4-p.z*3.3+t*3.);
    o.pos=UnityWorldToClipPos(Road(p));o.world=p;o.screen=ComputeScreenPos(o.pos);return o;
 }
 half4 frag(vf i):SV_Target{
    float3 p=i.world;
    float t=_RiverTime;
    float2 uv=float2(p.x,p.z+_TrailOffset)*float2(.118,.21);
    half3 a=tex2D(_Weave,uv+float2(.021,-.074)*t).rgb;
    half3 b=tex2D(_Weave,uv*float2(2.7,3.9)+a.rg*.14+float2(-.034,.07)*t).rgb;
    half3 c=tex2D(_Weave,uv*float2(5.,10.)+b.gb*.18-float2(0,t*.23)).rgb;
    float2 ripples=(a.gb-.5)*.24+(b.rg-.5)*.15+(c.gb-.5)*.086;
    if(_Weather.w==6. && _WorldSpaceCameraPos.y<-.14){
        float3 ray=normalize(p-_WorldSpaceCameraPos);
        half window=smoothstep(.22,.79,ray.y+ripples.x);
        half glint=pow(saturate(dot(ray,normalize(float3(-.21,.42,1)))+ripples.y*.65),32.);
        half3 ceiling=lerp(half3(.021,.37,.51),half3(.57,.93,.97),saturate(window+.23*a.r+ripples.y));
        ceiling=ceiling*.78+half3(.53,.47,.37)*glint;
        half3 horizon=lerp(half3(.015,.13,.27),half3(.04,.48,.64),smoothstep(-.47,.19,ray.y));
        ceiling=lerp(ceiling,horizon,smoothstep(7.,23.,p.z));
        return half4(Grade(ceiling,i.screen),.01);
    }
    if(_Weather.w==7.){
        half3 eye=normalize(_WorldSpaceCameraPos-p);
        half3 normal=normalize(float3(ripples.x,1.,ripples.y));
        half3 reflected=half3(.49,.66,.71);
        if(_RiverDetail>.5)reflected=tex2D(_RiverMirror,i.screen.xy/i.screen.w+ripples*float2(.12,.22)).rgb;
        half3 col=lerp(half3(.053,.24,.222)*(.69+.53*a.r),reflected,.36+.53*pow(1.-saturate(dot(eye,normal)),3.));
        col+=half3(1.,.78,.42)*pow(saturate(dot(reflect(-eye,normal),normalize(float3(-.17,.32,1)))),130.);
        return half4(Grade(lerp(col,half3(.6,.69,.72),smoothstep(15.,91.,p.z)),i.screen),.025);
    }
    float k=clamp((-p.z-_Pirogue.y)/.38,0.,14.99);
    int j=(int)k;
    float trail=lerp(_RiverPath[j].x,_RiverPath[j+1].x,frac(k));
    float x=p.x-lerp(_Pirogue.x,trail,smoothstep(.4,1.9,-p.z));
    float z=2.-p.z;
    float dist=abs(x)-(.24+.29*z)+.51*(a.g-.5)+.28*(b.r-.5)+.16*(c.g-.5);
    half fan=smoothstep(.18,1.45,z)*_Pirogue.z;
    float ring=distance(p.xz,_Blade.xy);
    float pulse=sin(25.*ring-t*15.)*exp(-ring*2.5)*_Blade.z;
    ripples.x+=fan*.19*sin(19.*dist)*exp(-abs(dist)*2.)*sign(x)+pulse*.22;
    half3 n=normalize(half3(ripples.x,1.,ripples.y));
    half3 eye=normalize(_WorldSpaceCameraPos-p);
    half fres=.095+.86*pow(1.-saturate(dot(n,eye)),3.);
    float2 screen=i.screen.xy/i.screen.w;
    half3 reflected=lerp(half3(.68,.85,.92),half3(.09,.26,.18),smoothstep(.08,.46,abs(screen.x-.5)+ripples.x));
    if(_RiverDetail>.5)reflected=tex2D(_RiverMirror,screen+ripples*float2(.17,.36)).rgb;
    half3 depth=lerp(half3(.033,.205,.202),half3(.23,.42,.31),a.r*.68+.16*b.b);
    bool lake=_Weather.w==6.;
    if(lake)depth=lerp(half3(.016,.162,.29),half3(.03,.53,.57),.19+.48*a.g+.17*b.g);
    half3 col=lerp(depth,reflected,(lake?.23:.29)+.68*fres);
    half3 ray=reflect(-eye,n);
    half spec=pow(saturate(dot(ray,normalize(half3(lake?-.18:.06,lake?.315:.42,1)))),190.);
    col+=half3(1.,.84,.49)*spec*1.26;
    col*=1.-.62*_Pirogue.z*exp(-x*x*1.46-p.z*p.z*.24);
    half crest=exp(-abs(dist)*5.4)+.44*exp(-abs(dist-.32)*9.);
    half stern=smoothstep(3.25,4.29,z)*exp(-x*x*1.72);
    half spray=fan*(crest+.73*stern)+_Blade.z*exp(-ring*3.)+(lake?0.:_Pirogue.w*.31);
    half fleck=tex2D(_Weave,uv*float2(11.,19.)-float2(0,t*.32)).b;
    half foam=smoothstep(.54,.99,.36*spray+.39*b.g+.42*c.r+.41*(fleck-.5))*saturate(spray*2.);
    foam+=.11*spray;
    col=lerp(col,half3(.83,1.,.94),saturate(foam));
    col=lerp(col,half3(.48,.68,.69),smoothstep(14.,50.,p.z)*.86);
    return half4(Grade(col,i.screen),.01);
 }
 ENDCG
 }
 }
}
