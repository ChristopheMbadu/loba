#define SHADOW_COORDS(idx1) float4 _ShadowCoord : TEXCOORD##idx1;
#define TRANSFER_SHADOW(a) a._ShadowCoord = mul(unity_ObjectToWorld, v.vertex);
#define SHADOW_ATTENUATION(a) (a._ShadowCoord.w*0+1)
