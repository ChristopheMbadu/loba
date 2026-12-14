Shader "Kin/Puddle" {
 SubShader {
  Tags { "Queue"="Transparent-10" "RenderType"="Transparent" }
  Pass {
   // Only the first visible surface contributes to a wet pixel.
   Stencil { Ref 1 ReadMask 1 WriteMask 1 Comp NotEqual Pass Replace }
   Cull Front ZWrite Off ColorMask RGB
   Blend SrcAlpha OneMinusSrcAlpha
   CGPROGRAM
   #pragma target 3.0
   #pragma vertex vert
   #pragma fragment frag
   #include "UnityCG.cginc"
   sampler2D _Weave;
   float _TrailOffset;
   struct data {float4 pos:SV_POSITION; float3 world:TEXCOORD0; half3 color:COLOR;};
   data vert(appdata_full v){
     data o;
     float3 w=mul(unity_ObjectToWorld,v.vertex).xyz;
     half3 n=UnityObjectToWorldNormal(v.normal);
     o.color=v.color.rgb*(.56+.24*saturate(-n.z))+.08*half3(.18,.55,.69);
     w.y=-abs(w.y);
     o.world=w;
     // Project the virtual image onto the trail, retaining perspective interpolation.
     o.pos=UnityWorldToClipPos(w);
     float3 p=lerp(w,_WorldSpaceCameraPos, (.003-w.y)/(_WorldSpaceCameraPos.y-w.y));
     float4 plane=UnityWorldToClipPos(p);
     o.pos.z=plane.z*o.pos.w/plane.w;
     return o;
   }
   half4 frag(data i):SV_Target {
     float3 eye=_WorldSpaceCameraPos;
     float2 p=lerp(i.world.xz,eye.xz,-i.world.y/(eye.y-i.world.y));
     float z=p.y+_TrailOffset;
     clip(abs(frac(z/75.)*75.-37.5)-7.5);
     float2 q=float2(p.x,frac(z/15.)*15.);
     half4 grain=tex2D(_Weave,q*float2(.16,.105));
     half detail=tex2D(_Weave,q*1.54).g;
     half wet=smoothstep(.42,.67,grain.b+.07*(detail-.5));
     float2 seam=abs(frac(q*float2(.55,.666667)+float2(.5,0))-.5);
     half strength=(.12+.62*wet)*smoothstep(.001,.013,min(seam.x,seam.y));
     return half4(i.color,strength*saturate(1.+.32*i.world.y));
   }
   ENDCG
  }
 }
}
