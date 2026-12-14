// Shared lighting for the Ituri shaders: one warm sun (the scene's directional light with
// real-time shadows), sun flecks breaking through the canopy, a two-tone sky/ground fill,
// humid distance mist with forward scattering, and a gentle filmic grade.
// Globals are set from Atmos.cs so every mission can shift the time of day.
#ifndef ITURI_INCLUDED
#define ITURI_INCLUDED

sampler2D _Weave;
float4 _RoadTurn;
float3 Road(float3 p){
    float z=clamp(p.z,0.,30.);
    p.xy+=z*z*_RoadTurn.xy*(1.-smoothstep(40.,80.,p.z));
    return p;
}
float _TrailOffset, _FocusPass;
float4 _SkyFill, _GroundFill, _SunTint, _MistNear, _MistFar, _Haze, _Grade;

half3 SunDir() { return normalize(_WorldSpaceLightPos0.xyz); }

// Light reaching the forest floor through several canopy layers. The pattern is projected
// along the sun so flecks slide over the okapi's back exactly as they do over the trail.
half Flecks(float3 p, half3 sun)
{
    float2 q = p.xz - sun.xz / max(sun.y, .25) * p.y;
    q.y += _TrailOffset;
    half broad = tex2D(_Weave, q * float2(.061, .043)).b;
    half mid = tex2D(_Weave, q * float2(.17, .13) + .37).g;
    half fleck = smoothstep(.47, .66, broad * .72 + mid * .34);
    // Bright pin holes of direct sun inside the broad gaps.
    half pin = smoothstep(.62, .74, tex2D(_Weave, q * .41 + .11).g) * fleck;
    return saturate(fleck * .82 + pin * .5) * _Haze.y + _Haze.z;
}

half3 Fill(half3 n, half ao)
{
    half up = saturate(n.y * .5 + .5);
    return lerp(_GroundFill.rgb, _SkyFill.rgb, up) * ao;
}

// Distance mist: green-grey in the shade, warm gold where we look toward the sun.
half3 Atmosphere(half3 col, float3 p, half3 view, half3 sun)
{
    float d = distance(p, _WorldSpaceCameraPos.xyz);
    half f = saturate((d - _MistNear.w) / _MistFar.w);
    f = f * (1.14 - .14 * f) * lerp(1.,.63,smoothstep(2.,12.,p.y));
    half toward = pow(saturate(dot(-view, normalize(half3(sun.x * .5, sun.y * .45, 1)))), 10);
    half3 mist = lerp(_MistNear.rgb, _MistFar.rgb, saturate(f * .78 + toward * .32));
    // Low mist hugging the ground far away.
    half low = saturate(1 - p.y * .35) * smoothstep(12, 40, d) * _Haze.x;
    col += toward * _SunTint.rgb * .14 * smoothstep(0, .25, f);
    return lerp(col, mist, saturate(f + low * .35));
}

// Gamma-space filmic shoulder, slight split toning and a soft vignette.
half3 Grade(half3 col, float4 screen)
{
    col = max(col, 0);
    half3 c = col * (1 + col * _Grade.x) / (1 + col);
    c = lerp(c, col, .35);
    half l = dot(c, half3(.3, .59, .11));
    c = lerp(c, c * half3(.93, 1.0, 1.05), (1 - l) * .35);
    c = lerp(c, c * half3(1.05, 1.0, .92), l * l * .3);
    c = lerp(half3(l, l, l), c, _Grade.y);
    float2 s = screen.xy / max(screen.w, .0001) - .5;
    c *= 1 - _Grade.z * dot(s, s) * 1.6;
    return c;
}
#endif
