Shader "Ituri/Mascot" {
 SubShader {
  Tags { "RenderType"="Opaque" "Queue"="Geometry" }
  Pass {
   Tags { "LightMode"="ForwardBase" }
   CGPROGRAM
   #pragma target 3.0
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_fwdbase nolightmap nodirlightmap nodynlightmap novertexlight
   #include "UnityCG.cginc"
   #include "AutoLight.cginc"
   #include "UnityLightingCommon.cginc"
   #include "Ituri.cginc"
   struct v2f { float4 pos:SV_POSITION; half4 color:COLOR0; float3 world:TEXCOORD0; half3 n:TEXCOORD1; float4 screen:TEXCOORD2; float3 bind:TEXCOORD4; SHADOW_COORDS(3) };
   v2f vert(appdata_full v){
     v2f o;
     o.pos=UnityObjectToClipPos(v.vertex);
     o.world=mul(unity_ObjectToWorld,v.vertex).xyz;
     o.n=UnityObjectToWorldNormal(v.normal);
     o.color=v.color;o.bind=v.texcoord.xyz;
     o.screen=ComputeScreenPos(o.pos);
     TRANSFER_SHADOW(o);
     return o;
   }
   half4 frag(v2f i):SV_Target{
     half3 n=normalize(i.n),eye=normalize(_WorldSpaceCameraPos.xyz-i.world);
     half3 sun=SunDir(), key=normalize(half3(-.48,.71,-.56));
     half m=round(i.color.a*255);
     half glossy=(m==22 || m==23 || m==12 || m==21)?1:0;
     half rim=pow(1-saturate(dot(n,eye)),3);
     half sunlit=Flecks(i.world,sun)*SHADOW_ATTENUATION(i)*saturate(dot(n,sun)+.28);
     half fill=saturate(.56+.44*dot(n,key));
     half3 baseCol=i.color.rgb;
     half3 col=baseCol*(half3(.32,.275,.29)+fill*half3(.68,.68,.66)+sunlit*.39*_SunTint.rgb);
     col+=rim*(baseCol*.35+half3(.12,.086,.066))*(.75+.4*n.y);
     col+=pow(saturate(dot(normalize(key+eye),n)),lerp(22.,78.,glossy))*lerp(.048,.26,glossy);
     col+=half3(.47,.29,.095)*rim*saturate(dot(n,sun)+.56);
     if(m==4)col=1;
     // Short directional nap, anchored to the undeformed Blender mesh.
     if(m<21 && m!=4 && m!=12){
        float2 uv=float2(i.bind.x+i.bind.z*.71,i.bind.y+.19*i.bind.z);
        half fibre=tex2D(_Weave,uv*float2(1.9,.48)).r;
        half velvet=pow(1.-saturate(dot(n,eye)),2.);
        // Short guard hairs catch grazing light above a darker undercoat.
        float2 nap=uv*float2(4.8,.89);
        nap.x+=.08*(fibre-.5)+.16*sin(uv.y*5.+i.bind.z);
        half hairs=tex2D(_Weave,nap).g-.5;
        half sheen=pow(saturate(1.-abs(dot(n,eye))),3.);
        half light=saturate(.55+.45*dot(n,key));
        col*=.87+.23*fibre+.22*hairs;
        col*=.81+.19*light;
        col+=sheen*(.13+.21*hairs)*lerp(half3(.3,.69,.95),half3(1.,.47,.31),saturate(n.x+.5));
        col+=half3(.26,.18,.105)*velvet*(.36+.64*saturate(dot(n,sun)));
        col*=lerp(.72,1.,smoothstep(.025,.48,i.world.y));
     }
     half edge=pow(saturate(1.-dot(n,eye)),2.4);
     half3 cityLight=lerp(half3(.014,.61,.94),half3(.94,.034,.35),smoothstep(-.4,.4,n.x));
     col+=cityLight*(.07+.38*edge)*abs(n.x)*(.68+.32*sin(_TrailOffset*1.256+i.world.y));
     col=col/(1.+max(col-.76,0.)*.84);
     return half4(col,1-_FocusPass);
   }
   ENDCG
  }
  Pass {
   Tags { "LightMode"="ShadowCaster" }
   CGPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_shadowcaster
   #include "UnityCG.cginc"
   struct v2f { V2F_SHADOW_CASTER; };
   v2f vert(appdata_base v){ v2f o; TRANSFER_SHADOW_CASTER_NORMALOFFSET(o) return o; }
   float4 frag(v2f i):SV_Target { SHADOW_CASTER_FRAGMENT(i) }
   ENDCG
  }
 }
}
