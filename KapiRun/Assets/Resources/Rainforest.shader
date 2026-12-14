Shader "Ituri/Rainforest" {
 SubShader {
 Tags {"RenderType"="Opaque"}
 CGINCLUDE
 #include "UnityCG.cginc"
 #include "UnityLightingCommon.cginc"
 #include "Ituri.cginc"
 sampler2D _Bough;
 float4 _Glade;
 float3 junglePos(appdata_full v){
    float3 p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float k=v.texcoord.z;
    float phase=(p.z+_TrailOffset)*.51+p.x*.72+_Glade.w*1.81;
    if(k==3.||k==4.)p.x+=sin(phase)*.102*v.texcoord.y;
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
 struct vf{float4 pos:SV_POSITION;float3 p:TEXCOORD0;float3 n:TEXCOORD1;float3 uv:TEXCOORD2;float4 screen:TEXCOORD3;float3 local:TEXCOORD5;half3 tint:COLOR;SHADOW_COORDS(4)};
 vf vert(appdata_full v){
    vf o;
    o.local=v.vertex.xyz;
    o.p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float3 w=junglePos(v);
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
    float t=_Glade.w;
    half3 n=normalize(i.n);
    float3 eye=normalize(_WorldSpaceCameraPos-p);
    if(dot(n,eye)<0.)n=-n;
    half3 c=i.tint;
    half shadow=SHADOW_ATTENUATION(i);
    half3 sun=normalize(half3(-.48,.82,.27));
    float2 uv=i.uv.xy;
    float2 st=float2(p.x+.72*q.y,p.y);
    half spec=0,wrap=.16;
    if(k==1.){
        half3 grit=tex2D(_Weave,q*1.73).rgb;
        half3 clay=tex2D(_RidgeSurface,q*.37).rgb;
        half3 broad=tex2D(_Weave,q*.164).rgb;
        half edge=smoothstep(2.48,3.79,abs(p.x)+.69*broad.b+.26*grit.g);
        c=lerp(half3(.57,.293,.143),half3(.86,.561,.331),saturate(broad.g+.35*clay.r));
        c*=.34+.63*clay.r+.41*grit.g+.25*broad.b;
        c=lerp(c,c*half3(.44,.84,.45),edge);
        half wet=smoothstep(.57,.68,broad.g+.18*clay.g+.095*grit.b);
        c*=1.-.41*wet;
        n=normalize(n+half3(grit.r-.5,0,grit.g-.5)*(.52-.45*wet));
        float2 a=(p.xz-float2(-4.09,_Glade.x))*float2(.81,1.6);
        float2 b=(p.xz-float2(5.09,_Glade.y))*float2(.58,.95);
        float2 e=(p.xz-float2(3.94,_Glade.z))*float2(1.1,1.63);
        c*=1.-.64*max(exp(-dot(a,a)),max(exp(-dot(b,b)),exp(-dot(e,e))));
        c+=wet*half3(.14,.21,.22)*pow(1.-saturate(dot(eye,n)),3.);
        spec=.08+.55*wet;
    }else if(k==2.){
        half4 bark=tex2D(_Weave,st*float2(.61,.18));
        half moss=tex2D(_Weave,st*.25).g;
        half crack=tex2D(_Weave,st*float2(.16,.04)).a;
        c*=.37+.63*bark.a+.51*crack+.28*bark.r;
        c=lerp(c,half3(.21,.35,.088)*(.51+.94*bark.b),smoothstep(.51,.73,moss+.23*bark.g-.036*p.y));
        c*=.58+.42*smoothstep(0.,1.36,p.y);
        n=normalize(n+.49*half3(bark.a-.5,bark.g-.5,crack-.5));
    }else if(k==3.){
        half4 leaf=tex2D(_Bough,uv);
        clip(leaf.a-.32);
        c*=leaf.rgb*half3(1.16,1.29,1.42)*(.73+.65*uv.y);
        n=normalize(half3(n.x*.55,.69,n.z*.55));
        wrap=.57;
    }else if(k==4.){
        float x=abs(uv.x*2.-1.);
        half veins=pow(abs(cos((uv.y-.23*x)*63.)),12.);
        c*=.48+.53*uv.y+.27*x+.16*veins;
        c+=half3(.36,.37,.12)*(1.-smoothstep(.009,.048,x));
        wrap=.48;spec=.31;
    }else if(k==5.){
        float2 flow=q*float2(.11,.28);
        half a=tex2D(_Weave,flow+float2(t*.12,t*.022)).g;
        half b=tex2D(_Weave,flow*2.7-float2(t*.21,t*.034)).b;
        n=normalize(half3(.42*(a-.5),1.,.61*(b-.5)));
        half3 r=reflect(-eye,n);
        half canopy=tex2D(_Weave,r.xz*1.1).g;
        c=lerp(half3(.028,.235,.22),lerp(half3(.11,.33,.23),half3(.73,.89,.96),smoothstep(.43,.66,canopy)),.26+.73*pow(1.-saturate(dot(n,eye)),2.));
        c+=.47*pow(saturate(dot(r,normalize(half3(-.28,.26,1)))),80.);
        wrap=.65;
    }else if(k==6.){
        half4 wood=tex2D(_Weave,q.yx*float2(1.83,.14));
        c*=.3+.7*wood.a+.62*wood.g;
        c*=.61+.39*smoothstep(0.,.13,min(uv.y,1.-uv.y));spec=.22;
    }else if(k==10.||k==11.){
        float3 animal=i.local;
        float y=animal.y+.035*sin(animal.z*19)+.018*sin(animal.x*28);
        float stripe=sin(56*y+3.6*sin(4*animal.z+animal.y*3)+1.3*animal.x);
        float rump=1.-smoothstep(-.61,-.33,animal.z);
        half mask=1.-smoothstep(.99+.44*rump,1.025+.44*rump,animal.y);
        if(k==10.)mask*=rump;
        c=lerp(c,half3(.11,.075,.067),mask);
        c=lerp(c,half3(.91,.85,.71),mask*smoothstep(.05,.38,stripe));
        if(k==11.&&animal.y<.61)c=animal.y<.135?half3(.086,.068,.052):half3(.86,.794,.674);
        c*=.9+.22*tex2D(_Weave,st*5.).r;spec=.11;
    }else if(k==8.||k==9.){
        c*=.41+tex2D(_Weave,st*.37).g;
    }
    if(k==1.||k==6.){
        float2 d=(p.xz-_Hooves.xy)*float2(1.36,.94);
        c*=1.-.74*exp(-dot(d,d))*saturate(_Hooves.z);
    }
    half light=saturate((dot(n,sun)+wrap)/(1.+wrap));
    float2 ray=q+float2(.57,-.33)*p.y;
    half gap=smoothstep(.41,.62,tex2D(_Weave,ray*.116+float2(.009*t,0)).g);
    half sunlit=(.2+.8*gap)*(.26+.74*shadow);
    c*=half3(.54,.652,.69)+half3(1.24,.99,.62)*light*sunlit;
    c+=half3(1.,.93,.74)*spec*pow(saturate(dot(n,normalize(eye+sun))),41.)*sunlit;
    float range=distance(_WorldSpaceCameraPos,p);
    half fog=1.-exp(-max(0.,range-7.)*.024);
    half3 mist=lerp(half3(.27,.48,.48),half3(.82,.9,.76),smoothstep(0.,25.,p.y));
    mist+=half3(.37,.29,.13)*pow(saturate(dot(-eye,normalize(float3(-.21,.33,1)))),22.);
    return half4(Grade(lerp(c,mist,fog),i.screen),.025);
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
    v.vertex.xyz=mul(unity_WorldToObject,float4(junglePos(v),1));
    TRANSFER_SHADOW_CASTER_NORMALOFFSET(o)
    return o;
 }
 float4 frag(vf i):SV_Target{
    if(i.uv.z==3.)clip(tex2D(_Bough,i.uv.xy).a-.34);
    SHADOW_CASTER_FRAGMENT(i)
 }
 ENDCG
 }
 }
}
