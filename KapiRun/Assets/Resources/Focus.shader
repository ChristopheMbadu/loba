Shader "Ituri/Focus" {
 Properties { _MainTex ("Scene",2D)="white"{} }
 SubShader { Cull Off ZWrite Off ZTest Always
 CGINCLUDE
 #include "UnityCG.cginc"
 float4 _Weather; float _RiverTime;sampler2D _Weave;
 sampler2D _MainTex,_Halation;
 float4 _MainTex_TexelSize;
 half4 isolate(v2f_img i):SV_Target{
    half3 light=tex2D(_MainTex,i.uv).rgb;
    return half4(light*smoothstep(.63,1.,max(light.r,max(light.g,light.b))),1);
 }
 half4 spread(v2f_img i):SV_Target{
    float2 d=_MainTex_TexelSize.xy*1.48;
    half3 c=tex2D(_MainTex,i.uv).rgb*2;
    c+=tex2D(_MainTex,i.uv+d).rgb+tex2D(_MainTex,i.uv-d).rgb;
    d.x=-d.x;
    c+=tex2D(_MainTex,i.uv+d).rgb+tex2D(_MainTex,i.uv-d).rgb;
    return half4(c/6.,1);
 }
 half4 frag(v2f_img i):SV_Target {
    half4 center=tex2D(_MainTex,i.uv);
    half radius=center.a;
    half3 col=center.rgb;
    if(radius>.025){
        float2 d=abs(_MainTex_TexelSize.xy)*radius*min(6.,.004*_ScreenParams.y);
        [unroll] for(int k=0;k<8;k++){
            float a=k*2.399963;
            float2 q=i.uv+d*sqrt((k+.5)*.125)*float2(cos(a),sin(a));
            half4 sampleColor=tex2Dlod(_MainTex,float4(q,0,0));
            col+=lerp(center.rgb,sampleColor.rgb,saturate(sampleColor.a*8));
        }
        col/=9.;
    }
    half3 bloom=tex2D(_Halation,i.uv).rgb;
    col+=bloom*.54*(1.-col*.62);
    if(_Weather.x>0.){
        float2 uv=i.uv;
        #if UNITY_UV_STARTS_AT_TOP
        if(_MainTex_TexelSize.y<0.)uv.y=1.-uv.y;
        #endif
        float u=(uv.x-.19)/(1.64-uv.y);
        half shaft=.45+.18*sin(27.*u+_RiverTime*.43)+.085*cos(u*47.-_RiverTime*.61);
        shaft+=.095*sin(71.*u+_RiverTime*.36)+.05*cos(u*114.-_RiverTime*.49);
        half rays=smoothstep(.28,.89,shaft)*smoothstep(.05,1.,uv.y);
        half submerged=smoothstep(.35,.58,_Weather.x);
        col=lerp(col,col*half3(.78,1.01,1.06)+half3(.105,.206,.21)*rays,submerged);
    }
    if(_Weather.y>.5){
        float2 p=i.uv*float2(69.,7.);
        p.x+=p.y*1.7; p.y+=_Time.y*7.;
        float seed=frac(sin(dot(floor(p),float2(12.19,46.1)))*1395.);
        float rain=(1.-smoothstep(.01,.072,abs(frac(p.x)-.47)))*smoothstep(.76,1.,seed)*sin(frac(p.y)*3.14);
        col=col*half3(.84,.91,1.)+rain*.35;
    }
    return half4(col,1);
 }
 ENDCG
 Pass {
 CGPROGRAM
 #pragma target 3.0
 #pragma vertex vert_img
 #pragma fragment isolate
 ENDCG
 }
 Pass {
 CGPROGRAM
 #pragma target 3.0
 #pragma vertex vert_img
 #pragma fragment spread
 ENDCG
 }
 Pass {
 CGPROGRAM
 #pragma target 3.0
 #pragma vertex vert_img
 #pragma fragment frag
 ENDCG
 }
 }
}
