Shader "Ituri/Highland" {
 Properties { _MainTex("Relief",2D)="white"{} }
 SubShader {
 Tags {"Queue"="Geometry+5" "RenderType"="Opaque"}
 Pass {
 Cull Off
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #pragma target 3.0
 #include "UnityCG.cginc"
 #include "UnityLightingCommon.cginc"
 #include "Ituri.cginc"
 sampler2D _MainTex;
 float _RiverTime, _SummitDetail;
 struct vf {float4 pos:SV_POSITION; float2 uv:TEXCOORD0;float3 world:TEXCOORD1;float4 screen:TEXCOORD2;};
 vf vert(appdata_full v){
   vf o;o.pos=UnityObjectToClipPos(v.vertex);o.world=mul(unity_ObjectToWorld,v.vertex).xyz;
   o.screen=ComputeScreenPos(o.pos);o.uv=v.texcoord.xy;return o;
 }
 half4 frag(vf i):SV_Target{
   float3 p=i.world;
   half3 color=tex2D(_MainTex,i.uv).rgb;
   bool hot=_RoadTurn.z==2.;
   float2 q=float2(p.x*.018+_RiverTime*.0016,p.y*.063+p.z*.008);
   half veil=tex2D(_Weave,q).g;
   if(_SummitDetail>.5){
      half detail=tex2D(_Weave,q*2.8-float2(0,_RiverTime*.003)).r;
      veil+=.34*(detail-.5);
      color*=.89+.22*tex2D(_Weave,p.xy*.38+p.z*.037).r;
   }
   half f=(1.-smoothstep(4.,20.,p.y))*smoothstep(.26,.78,veil);
   color=lerp(color,hot?half3(.84,.42,.32):half3(.78,.89,.88),f*.66);
   if(_RoadTurn.z==6.)color=lerp(color,half3(.55,.68,.77),.17+.69*(1.-smoothstep(0.,16.,p.y)));
   if(_RoadTurn.z==3.)color=lerp(color,half3(.48,.68,.69),.21+.75*(1.-smoothstep(0.,17.,p.y)));
   return half4(Grade(color,i.screen),.04);
 }
 ENDCG
 }
 }
}
