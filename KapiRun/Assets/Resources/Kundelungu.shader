Shader "Ituri/Kundelungu" {
 SubShader {
 Tags {"RenderType"="Opaque"}
 CGINCLUDE
 #include "UnityCG.cginc"
 #include "UnityLightingCommon.cginc"
 #include "Ituri.cginc"
 sampler2D _Bough;
 float _SeasonTime, _HerdZ;
 float3 landscape(appdata_full v){
    float3 p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float k=v.texcoord.z;
    if(k>=8.&&k<=12.){
        float t=_SeasonTime+(unity_ObjectToWorld._m11<.8?2.7:0.);
        float3 q=v.vertex.xyz;
        float3 delta=float3(0,0,0);
        if(k==9.){
            float bend=smoothstep(0.,1.78,1.93-q.y);
            delta.x+=bend*(.31*sin(1.38*t)+.086*cos(4.1*q.y+t));
            delta.z+=bend*.17*sin(t*1.38+q.y);
            delta.y+=bend*bend*(.125+.121*sin(t*1.38));
        }
        if(k==10.){
            float flex=smoothstep(.51,1.61,abs(q.x));
            delta.z+=flex*(.23*sin(t*2.27+q.y*.84+q.x*.23)+.12*sin(t*.93));
            delta.x-=sign(q.x)*flex*.067*cos(t*2.27+q.y*.84);
        }
        if(k==12.)delta.x+=.41*sin(2.5*t+q.y)*saturate(2.-q.y);
        delta.y+=.023*sin(1.76*t)*smoothstep(.97,2.3,q.y);
        p+=mul((float3x3)unity_ObjectToWorld,delta);
        return Road(p);
    }
    if(k==2.||k==4.){
        float a=p.z+_TrailOffset;
        float gust=sin(p.x*.57+a*.54-_SeasonTime*2.9);
        p.x+=(.11*gust+.053*sin(a*2.1+_SeasonTime*4.))*(k==2.?v.texcoord.y:.46);
    }
    return k<4.5?Road(p):p;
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
    float3 w=landscape(v);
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
    half3 c=i.tint;
    half shadow=SHADOW_ATTENUATION(i);
    half3 sun=normalize(half3(-.65,.79,-.23));
    if(k>=8.&&k<=12.){
        float2 uv=float2(p.x+.62*q.y,p.y+.19*q.y);
        half4 skin=tex2D(_Weave,uv*.93);
        half a=tex2D(_Weave,uv*.28).g;
        if(k!=11.){
            c*=.66+.34*skin.g+.16*skin.a+.19*a;
            c*=.68+.32*smoothstep(0.,.95,p.y);
            n=normalize(n+half3(skin.a-.5,skin.r-.5,skin.b-.5)*.33);
            if(k==9.)c*=1.-.16*smoothstep(.67,.98,sin(420*i.uv.y+skin.g*4.))*smoothstep(.37,.6,i.uv.y);
            if(k==10.){
            c*=.78+.23*i.uv.y+.032*sin(i.uv.x*52.+skin.g*3.);
            n=normalize(lerp(n,normalize(mul((float3x3)unity_ObjectToWorld,float3(0,0,1))),.69));
        }
        }
        if(dot(n,_WorldSpaceCameraPos-p)<0)n=-n;
        half light=saturate(dot(n,sun));
        half rim=pow(1.-saturate(dot(n,normalize(_WorldSpaceCameraPos-p))),3.);
        c*=half3(.56,.61,.68)+half3(.93,.79,.63)*light;
        c+=half3(.24,.18,.11)*rim;
        c*=.7+.3*shadow;
        return half4(Grade(lerp(c,half3(.76,.78,.76),smoothstep(18.,55.,p.z)*.63),i.screen),.033);
    }else if(k==4.||k==13.){
        half4 leaves=tex2D(_Bough,i.uv.xy);
        clip(leaves.a-.34);
        c*=leaves.rgb*half3(1.34,1.23,1.16)*(.71+.46*i.uv.y);
        n=normalize(half3(n.x*.4,.75,n.z*.4));
    }else if(k==1.){
        half3 sand=tex2D(_Weave,q*1.84).rgb;
        half3 soil=tex2D(_RidgeSurface,q*.39).rgb;
        half3 noise=tex2D(_Weave,q*.19).rgb;
        half edge=abs(p.x)+noise.g*.85+sand.b*.18;
        half grass=smoothstep(3.03,3.79,edge);
        c=lerp(half3(.59,.318,.161),half3(.86,.597,.341),saturate(noise.r+.46*soil.r));
        c=lerp(c,half3(.51,.47,.18),grass);
        c*=.34+.68*soil.r+.44*sand.g+.18*noise.b;
        float2 cow=(p.xz-float2(5.61,_HerdZ+6.9))*float2(.54,.83);
        float2 calf=(p.xz-float2(3.89,_HerdZ+11.72))*float2(1.26,1.49);
        c*=1.-.69*exp(-dot(cow,cow))-.54*exp(-dot(calf,calf));
        float d=abs(abs(p.x)-1.23+.061*sin(q.y*1.8));
        c*=.83+.17*smoothstep(.13,.42,d);
        c*=1.-.64*exp(-dot((p.xz-_Hooves.xy)*float2(1.4,.94),(p.xz-_Hooves.xy)*float2(1.4,.94)))*saturate(_Hooves.z);
        n=normalize(n+half3(sand.r-.5,0,sand.g-.5)*.57);
    }else if(k==2.){
        c*=.38+.91*i.uv.y;
        c+=half3(.19,.115,.018)*pow(i.uv.y,4.);
        n=normalize(half3(n.x*.35,1.,n.z*.35));
    }else if(k==6.){
        float2 flow=float2(p.x*.91+.054*sin(p.y*1.17+_SeasonTime*9.),p.y*.081+_SeasonTime*.91);
        half a=tex2Dlod(_Weave,float4(flow*.25,0,1)).r;
        half b=tex2Dlod(_Weave,float4(flow*float2(.61,.16)+_SeasonTime*.19,0,1)).b;
        clip(a+b-.35*i.uv.y-.43);
        c=lerp(half3(.24,.46,.51),half3(1.,1.03,1.03),saturate((a+b-.58)*1.18));
        return half4(Grade(c,i.screen),.04);
    }else{
        float2 uv=float2(p.x+(k<4.5?q.y:p.z)*.76,p.y);
        half a=tex2D(_Weave,uv*.72).r;
        half b=tex2D(_RidgeSurface,uv*.29).r;
        if(k==7.){
            half leaf=tex2Dlod(_Weave,float4(uv*.27,0,1)).g;
            clip(.36*a+.64*leaf-.38);
            c*=.24+1.22*leaf+.32*n.y;
        }else if(k==5.){
            half strata=tex2Dlod(_Weave,float4(uv*float2(.079,.25),0,1)).g;
            a=tex2Dlod(_RidgeSurface,float4(uv*.112,0,1)).r;
            b=tex2Dlod(_Weave,float4(uv*float2(.12,.054),0,2)).g;
            c*=half3(.86,.91,.97);
            c=lerp(c,half3(.23,.35,.15),smoothstep(.5,.74,i.uv.y+.8*b+.44*strata-.71));
            c*=.08+.89*a+.69*b+.31*strata;
        }else c*=.44+.45*a+.68*b;
    }
    c*=half3(.54,.57,.58)+half3(.86,.68,.42)*abs(dot(n,sun));
    c*=.57+.43*shadow;
    float range=distance(_WorldSpaceCameraPos,p);
    float fog=k>4.5?.17+.48*smoothstep(82.,137.,range):.48*smoothstep(9.,55.,range);
    c=lerp(c,half3(.77,.79,.75),fog);
    return half4(Grade(c,i.screen),.033);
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
    vf o;
    v.vertex.xyz=mul(unity_WorldToObject,float4(landscape(v),1)).xyz;
    TRANSFER_SHADOW_CASTER_NORMALOFFSET(o)
    return o;
 }
 float4 frag(vf i):SV_Target{ if(i.uv.z==4.||i.uv.z==13.)clip(tex2D(_Bough,i.uv.xy).a-.34); SHADOW_CASTER_FRAGMENT(i) }
 ENDCG
 }
 }
}
