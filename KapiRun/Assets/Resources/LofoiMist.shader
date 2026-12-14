Shader "Ituri/LofoiMist" {
 SubShader {
 Tags {"Queue"="Transparent" "RenderType"="Transparent"}
 Pass {
 Blend SrcAlpha OneMinusSrcAlpha
 Cull Off ZWrite Off ColorMask RGB
 CGPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #include "UnityCG.cginc"
 float _Gust,_SeasonTime;
 sampler2D _Weave;
 struct vf {float4 pos:SV_POSITION;float3 uv:TEXCOORD0;half3 tint:COLOR;float seed:TEXCOORD1;};
 vf vert(appdata_full v){
    vf o;
    float seed=v.vertex.z;
    float3 p=v.vertex.xyz;
    p.x+=sin(seed*17+_SeasonTime*1.48)*.43;
    p.y+=.28*sin(seed*8+_SeasonTime*2.9);
    o.pos=UnityObjectToClipPos(p);
    o.seed=seed;o.uv=v.texcoord.xyz;o.tint=v.color.rgb;return o;
 }
 half4 frag(vf i):SV_Target{
    float2 d=i.uv.xy*2.-1.;
    float2 flow=i.uv.xy*.71+float2(i.seed,_SeasonTime*-.23);
    half a=tex2D(_Weave,flow).r+.51*tex2D(_Weave,flow*2.7).b;
    half opacity=saturate(1.-dot(d,d))*smoothstep(.45,1.,a);
    return half4(i.tint*(.76+.32*a),opacity*(i.uv.z>1.5?.21*_Gust:.21));
 }
 ENDCG
 }
 }
}
