#ifndef UCG
#define UCG
#define fixed half
#define fixed2 half2
#define fixed3 half3
#define fixed4 half4
float4x4 unity_ObjectToWorld; float4x4 unity_WorldToObject; float4x4 UNITY_MATRIX_VP;
float4 _WorldSpaceLightPos0; float4 _Time; float4 _ProjectionParams; float3 _WorldSpaceCameraPos;
struct appdata_full { float4 vertex:POSITION; float4 tangent:TANGENT; float3 normal:NORMAL; float4 texcoord:TEXCOORD0; float4 texcoord1:TEXCOORD1; float4 color:COLOR; };
struct appdata_base { float4 vertex:POSITION; float3 normal:NORMAL; float4 texcoord:TEXCOORD0; };
float4 UnityObjectToClipPos(float4 v){return mul(UNITY_MATRIX_VP,mul(unity_ObjectToWorld,v));}
float4 UnityObjectToClipPos(float3 v){return mul(UNITY_MATRIX_VP,mul(unity_ObjectToWorld,float4(v,1)));}
float3 UnityObjectToWorldNormal(float3 n){return normalize(mul(n,(float3x3)unity_WorldToObject));}
float3 UnityObjectToWorldDir(float3 d){return normalize(mul((float3x3)unity_ObjectToWorld,d));}
float4 ComputeScreenPos(float4 p){float4 o=p*0.5f;o.xy=float2(o.x,o.y*_ProjectionParams.x)+o.w;o.zw=p.zw;return o;}
#define V2F_SHADOW_CASTER float4 pos : SV_POSITION
#define TRANSFER_SHADOW_CASTER_NORMALOFFSET(o) o.pos = UnityObjectToClipPos(v.vertex + float4(v.normal,0)*0.01);
#define SHADOW_CASTER_FRAGMENT(i) return 0;
#endif
