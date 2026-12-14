Shader "Ituri/Shafts" {
 // Soft beams of sun slanting through gaps in the canopy. Additive, no depth write,
 // faded out close to the camera so they never cover the screen on a phone.
 SubShader {
  Tags { "Queue"="Transparent" "RenderType"="Transparent" "IgnoreProjector"="True" }
  Pass {
   Tags { "LightMode"="ForwardBase" }
   Blend One One
   ColorMask RGB
   ZWrite Off
   Cull Off
   CGPROGRAM
   #pragma target 3.0
   #pragma vertex vert
   #pragma fragment frag
   #include "UnityCG.cginc"
   #include "UnityLightingCommon.cginc"
   #include "Ituri.cginc"
   struct v2f { float4 pos:SV_POSITION; float3 uv:TEXCOORD0; float3 world:TEXCOORD1; };
   v2f vert(appdata_full v){
     v2f o;
     o.pos=UnityObjectToClipPos(v.vertex);
     o.world=mul(unity_ObjectToWorld,v.vertex).xyz;
     o.uv=v.texcoord.xyz;
     return o;
   }
   half4 frag(v2f i):SV_Target {
     float u=i.uv.x, t=i.uv.y;
     half across=pow(sin(3.1416*saturate(u)),2.);
     half along=smoothstep(0.,.25,t)*(1.-smoothstep(.7,1.,t));
     half streak=tex2D(_Weave,float2(u*1.7+i.uv.z*.37,t*.25-_Time.y*.015)).g;
     half3 view=normalize(_WorldSpaceCameraPos.xyz-i.world);
     float d=distance(i.world,_WorldSpaceCameraPos.xyz);
     half near=smoothstep(4.,10.,d)*(1.-smoothstep(30.,50.,d));
     half toward=.45+.55*pow(saturate(dot(-view,SunDir())),2.);
     half k=across*along*near*toward*(.55+.9*streak)*_Haze.y*_Haze.w;
     return half4(_SunTint.rgb*k*.28,1);
   }
   ENDCG
  }
 }
}
