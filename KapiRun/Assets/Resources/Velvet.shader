Shader "Ituri/Velvet" {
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
   struct v2f { float4 pos:SV_POSITION; float3 rest:TEXCOORD0; float3 world:TEXCOORD1; half3 n:TEXCOORD2; half4 tan:TEXCOORD3; float4 screen:TEXCOORD4; SHADOW_COORDS(5) };
   v2f vert(appdata_full v){
     v2f o;
     o.pos=UnityObjectToClipPos(v.vertex);
     o.world=mul(unity_ObjectToWorld,v.vertex).xyz;
     o.n=UnityObjectToWorldNormal(v.normal);
     o.tan=half4(UnityObjectToWorldDir(v.tangent.xyz),v.tangent.w);
     o.rest=v.texcoord.xyz;
     o.screen=ComputeScreenPos(o.pos);
     TRANSFER_SHADOW(o);
     return o;
   }
   // Pattern coordinates stay attached to the hide when the animal bends.
   float band(float t,float span) {
     float a=abs(frac(t+.5)-.5);
     float aa=clamp(fwidth(t)*.54,.022,.32);
     return 1-smoothstep(span-aa,span+aa,a);
   }
   // Kajiya-Kay strand highlight along the hair direction.
   half strand(half3 t,half3 h,half shift,half power) {
     half th=dot(t,h)+shift;
     half s=sqrt(max(0,1-th*th));
     return pow(s,power);
   }
   half4 frag(v2f i):SV_Target {
     float3 q=i.rest;
     float x=abs(q.x), y=q.y, z=q.z;
     float2 uv=float2(x*.85+z,y+.22*z);
     half3 grain=tex2D(_Weave,uv*float2(2.9,.86)).rgb-.5;
     half3 velvet=tex2D(_Weave,uv*float2(1.9,2.7)).rgb-.5;
     // Fine hair streaks run along the coat: along the body on the trunk, down the legs below the elbow.
     float legs=1-smoothstep(.78,1.0,y);
     float2 hairUV=lerp(float2(y*1.7+x*2.,z*.42),float2(x*3.1+z*3.1,y*.38),legs);
     half hair=tex2D(_Weave,hairUV*float2(9.,1.)).r-.5;
     float rear=1-smoothstep(-.37,-.11,z);
     half3 black=half3(.105,.072,.075);
     half3 milk=half3(.945,.88,.762);
     half3 col=lerp(half3(.174,.096,.077),half3(.43,.2,.118),smoothstep(.68,1.41,y-.38*z));
     col*=1-.38*smoothstep(1.24,1.56,y);
     col=lerp(col,black,.71*smoothstep(1.1,1.58,y+.41*z));
     float cowlick=sin(8*z+y*13)*.007+sin(22*z-17*y)*.003+velvet.y*.006;
     float flank=abs(z+.592);
     float arc=(x-.238)*(x-.238);
     float v=y+1.18*arc+.27*flank*flank+.042*sin(z*6.4+.44)+cowlick;
     float stripe=v*11.31+.30*sin(15*v)+.132*sin(37*v+3*z)+.064*sin(21*q.x+25*v);
     float width=.119+.071*sin(stripe*3.98)+.029*cos(47*z+stripe);
     float fade=smoothstep(-.412,-.316,z+.065*sin(19*y)-.47*(y-.88));
     float zone=(1-smoothstep(1.258,1.335,v+max(0.,z+.55)*.57))*(1-fade);
     float back=band(stripe,width+.095*(1-smoothstep(.66,.98,y))+.19*(1-smoothstep(.04,.16,x)));
     float inside=1-smoothstep(.038,.13,x+.014*sin(12*y)-.03);
     float b=band(11.8*(y-.25*z+.48*arc+cowlick),.17+.07*sin(y*30));
     float shoulders=smoothstep(.265,.394,z)*(1-smoothstep(.767,.922,y+.35*z-.15));
     float w=max(shoulders*b,zone*max(back,inside));
     col=lerp(col,black,max(zone,shoulders));
     col=lerp(col,milk,w);
     // Stockings with a dark tendon line, hock patch and coronet.
     float sock=1-smoothstep(.458,.474,y+(.034+.022*rear)*sin(20*x+14*z)+cowlick);
     float tendon=smoothstep(.034,.048,lerp(z-.48,z+.648,rear));
     col=lerp(col,lerp(milk,black,tendon),sock);
     col=lerp(black,col,smoothstep(.099,.126,y+cowlick));
     // Face: chestnut forehead and nasal bridge, cream cheeks and throat, dark velvet muzzle.
     float mask=smoothstep(1.70,1.82,y)*smoothstep(.769,.911,z+.124*abs(x)+cowlick);
     float head=max(mask,smoothstep(1.10,1.20,z));
     float cheek=smoothstep(1.02,1.16,z+.9*x-.42*(y-2.))*(1-smoothstep(.07,.11,abs(y-1.86+.3*(z-1.1))-x*.3));
     float throat=1-smoothstep(1.74,1.86,y-.12*(z-1.));
     float bridge=(1-smoothstep(.035,.075,x))*smoothstep(1.92,2.0,y+.28*(z-1.1));
     half3 face=lerp(half3(.46,.25,.17),milk*.9,saturate(cheek*.85+throat*.8));
     face=lerp(face,half3(.33,.16,.1),bridge*.85);
     face*=.62+.38*smoothstep(.027,.079,length(float2(y-2.013,z-1.062)));
     float muzzle=smoothstep(1.25,1.36,z-.45*(y-1.86));
     face=lerp(face,black*1.15,muzzle);
     // Comma-shaped nostrils and the line of the mouth.
     float2 nd=float2(x-.04,(y-1.806)*.6+(z-1.49)*.4);
     face*=1-.8*(1-smoothstep(.006,.014,length(nd*float2(1.,1.8))))*smoothstep(1.4,1.46,z);
     face*=1-.6*(1-smoothstep(.002,.009,abs(y-1.728+.22*(z-1.38))))*smoothstep(1.25,1.36,z);
     col=lerp(col,face,head);
     half3 n=normalize(i.n);
     half3 view=normalize(_WorldSpaceCameraPos.xyz-i.world);
     half3 sun=SunDir();
     half3 t=normalize(i.tan.xyz-n*dot(i.tan.xyz,n));
     col*=1+grain.r*.3+grain.g*.08+velvet.b*.13+hair*.22;
     n=normalize(n+(grain.gbr*.07+hair*.06)*(1-legs*.4));
     half ndv=saturate(dot(n,view));
     half ndl=dot(n,sun);
     half shadow=SHADOW_ATTENUATION(i);
     half fleck=Flecks(i.world,sun);
     half lit=shadow*fleck;
     // Wrapped diffuse gives the soft fall-off of a short dense coat.
     half wrap=saturate((ndl+.42)/1.42);
     half ao=lerp(.5,1.,saturate(n.y*.55+.62))*lerp(.72,1.,smoothstep(.05,.16,x)*legs+(1-legs));
     half3 diffuse=Fill(n,ao)+_LightColor0.rgb*wrap*wrap*lit;
     half3 result=col*diffuse;
     // Two strand lobes: a tight neutral highlight and a broader one tinted by the hair.
     half3 h=normalize(sun+view);
     half spec1=strand(t,h,.08+hair*.25,90.);
     half spec2=strand(t,h,-.14+hair*.3,18.);
     half sheenMask=saturate(ndl*2.5)*lit;
     result+=(_LightColor0.rgb*.09*spec1+col*_LightColor0.rgb*.55*spec2)*sheenMask*(.7+grain.g);
     // Velvet fuzz on the silhouette, brightest against the light.
     half fuzz=pow(1-ndv,3.2);
     half against=pow(saturate(dot(-view,sun)),3);
     result+=fuzz*(lerp(_SkyFill.rgb*.35,_LightColor0.rgb*.5,against*lit)+col*.25)*ao;
     result=Atmosphere(result,i.world,view,sun);
     return half4(Grade(result,i.screen),1);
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
