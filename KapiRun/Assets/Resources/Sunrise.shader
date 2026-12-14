Shader "Ituri/Sunrise" {
 Properties { _Fabric ("Scarf",Color) = (0,0,0,0) }
 // Vertex-painted forest. uv.z selects the surface:
 //  0 painted   1 trail      2 frond       3 leaf card   4 planks    5 litter
 //  6 cut disc  7 bark       8 broad leaf  9 bank        10 water    11 rock
 //  12 sky      13 ground cover
 SubShader {
  Tags { "RenderType"="Opaque" "Queue"="Geometry" }
  Pass {
   Tags { "LightMode"="ForwardBase" }
   Cull Off
   CGPROGRAM
   #pragma target 3.0
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_fwdbase nolightmap nodirlightmap nodynlightmap novertexlight
   #include "UnityCG.cginc"
   #include "AutoLight.cginc"
   #include "UnityLightingCommon.cginc"
   #include "Ituri.cginc"
   #include "Sway.cginc"
   sampler2D _Bough; float _CampFocus;
   float4 _Weather; float _PeakX; sampler2D _RidgeSurface;
   float4 _Fabric;
   float4 _HoofTracks[4];
   float4 _Hooves,_Print0,_Print1,_Print2,_Print3;
   struct v2f { float4 pos:SV_POSITION; half4 tint:COLOR; float3 world:TEXCOORD0; half3 n:TEXCOORD1; float3 uv:TEXCOORD2; float3 local:TEXCOORD3; float4 screen:TEXCOORD4; SHADOW_COORDS(5) };
   v2f vert(appdata_full v){
     v2f o;
     float3 w=mul(unity_ObjectToWorld,v.vertex).xyz;
     w+=Sway(w,v.texcoord.z,v.color.a);
     v.vertex.xyz=mul(unity_WorldToObject,float4(w,1)).xyz;
     o.pos=UnityWorldToClipPos(v.texcoord.z==12.?w:Road(w));
     o.world=w;
     o.local=v.vertex.xyz;
     o.n=UnityObjectToWorldNormal(v.normal);
     o.tint=v.color;
     o.uv=v.texcoord.xyz;
     o.screen=ComputeScreenPos(o.pos);
     TRANSFER_SHADOW(o);
     return o;
   }
   half contact(float2 p,float4 pt){
      float2 d=(p-pt.xy)*float2(6.8,5.15);
      return (1-smoothstep(0.,1.,dot(d,d)))*pt.z;
   }
   half4 frag(v2f i):SV_Target{
     float3 p=i.world; float3 q=i.local;
     half3 view=normalize(_WorldSpaceCameraPos.xyz-p);
     half3 sun=SunDir();
     float m=i.uv.z;
     half3 tint=lerp(i.tint.rgb,_Fabric.rgb,_Fabric.a);
     half3 n=normalize(i.n);
     if(m>11.5 && m<12.5){
       // Sky seen through the canopy: warm haze at the horizon, a hot glow around the sun.
       half up=saturate(view.y*-1.2+.15);
       half glow=pow(saturate(dot(-view,sun)),24);
       half3 sky=lerp(half3(.97,.47,.39),half3(.085,.13,.33),smoothstep(.13,.74,up));
       if(_Weather.w==2.||_Weather.w==4.||_Weather.w==6.||_Weather.w==7.||_Weather.w==8.||_Weather.w==9.||_Weather.w==1.){
          bool hot=_Weather.w==2.;
          float2 ray=view.xy/min(-.25,view.z);
          float2 uv=ray*float2(.7,1.5)+float2(.002*_RiverTime,0);
          half noise=tex2D(_Weave,uv).g+.34*tex2D(_Weave,uv*2.75).r+.13*tex2D(_Weave,uv*8.).b;
          sky=lerp(hot?half3(1.3,.63,.31):half3(1.12,1.04,.83),hot?half3(.15,.115,.23):half3(.11,.45,.76),smoothstep(.12,.58,ray.y));
          sky=lerp(sky,hot?half3(.37,.23,.29):half3(.96,.95,.95),.68*smoothstep(.56,.92,noise));
          float2 delta=ray-float2(-.175,.331);
          sky+=half3(1.,.67,.32)*((hot?.6:.26)*exp(-36.*dot(delta,delta))+1.-smoothstep(.019,.023,length(delta)));
          if(_Weather.w==6.||_Weather.w==7.||_Weather.w==8.||_Weather.w==9.||_Weather.w==1.){
            sky=lerp(half3(1.05,.74,.58),half3(.14,.49,.77),smoothstep(.05,.49,ray.y));
            sky+=half3(.51,.36,.23)*smoothstep(.68,1.,noise);
            sky+=half3(1.,.68,.34)*(.43*exp(-35.*dot(delta,delta))+1.-smoothstep(.024,.026,length(delta)));
          }
          if(hot){
            float h=ray.y-.31;
            half billow=tex2D(_Weave,ray*2.4-float2(0,_RiverTime*.014)).g;
            float dx=abs(ray.x-_PeakX-.37*h+.12*(billow-.5));
            half smoke=(1.-smoothstep(.012,.102+max(0.,h)*.48,dx))*smoothstep(-.09,.02,h);
            sky=lerp(sky,half3(.16,.12,.17)+half3(.8,.21,.03)*exp(-10.*max(0.,h)),saturate(smoke*(.47+noise*.62)));
          }
          return half4(Grade(sky,i.screen),.05);
       }
       if(_Weather.w==5.)return half4(Grade(half3(.096,.225,.254),i.screen),0);

       else if(_Weather.z==1.||_Weather.w==3.||_Weather.w==8.)sky=lerp(half3(.89,.84,.62),half3(.08,.57,.93),up);
       else if(_Weather.z==2.||_Weather.w==6.)sky=lerp(half3(.23,.33,.54),half3(.014,.021,.13),up);
       float2 cloud=-view.xy*float2(.72,1.93);
       half haze=tex2D(_Weave,cloud).g+.31*tex2D(_Weave,cloud*3.).r;
       sky+=half3(.47,.18,.23)*smoothstep(.46,.92,haze);
       sky+=half3(1.,.68,.34)*pow(saturate(dot(-view,normalize(float3(.036,.29,1)))),125.);
       sky+=glow*.46;
       return half4(Grade(sky,i.screen),1);
     }
     bool thin=(m>1.5&&m<3.5)||(m>7.5&&m<8.5)||m>12.5;
     if(thin && dot(n,view)<0) n=-n;
     float2 st=float2(p.x+p.y*.72,p.z+_TrailOffset-p.y*.37);
     half patches=tex2D(_Weave,st*.32).g;
     half ao=1, gloss=0, power=24, trans=0, wrap=.15;
     if(m>12.5){
       // Low ground cover: selaginella and seedlings, darker toward the roots.
       tint*=.75+.5*saturate(i.uv.y);
       ao=.55+.45*saturate(i.uv.y);
       trans=.6;wrap=.5;
     }else if(m>10.5){
       // Weathered granite with moss on the upper faces and a damp base.
       half4 a=tex2D(_Weave,q.xy*.9), b=tex2D(_Weave,q.zy*.9+.3), c=tex2D(_Weave,q.xz*2.6);
       half rock=lerp(a.g,b.g,abs(n.x))*.7+c.r*.3;
       tint*=.62+.62*rock;
       half moss=smoothstep(.25,.7,n.y+.35*(a.b-.5))*smoothstep(.15,.5,c.b+.15);
       if(_Weather.w==2.)moss=0.;
       if(_Weather.w==2.||_Weather.w==4.){
         n=normalize(n+half3(a.g-.5,b.b-.5,c.r-.5)*.45);
         half mineral=tex2D(_RidgeSurface,float2(q.x+q.z*.83,q.y+q.z*.21)*.27).r;
         tint*=(.61+.82*rock)*(.45+mineral);
         if(_Weather.w==2.)tint*=half3(1.4,.89,.76);
       }
       tint=lerp(tint,half3(.22,.33,.12)*(.8+.4*c.g),moss);
       ao=lerp(.45,1.,saturate(q.y*1.4+.1));
       gloss=.06*(1-moss);
     }else if(m>9.5){
       // Slow brown-green forest river: dark tea water, rippled reflection of the sunlit haze.
       float2 w=p.xz*float2(.5,.21)+float2(0,_TrailOffset*.21+_RiverTime*.03);
       half4 r1=tex2D(_Weave,w), r2=tex2D(_Weave,w*2.3+float2(_RiverTime*.05,.2));
       n=normalize(half3((r1.g-.5)*.22+(r2.r-.5)*.08,1,(r1.b-.5)*.22+(r2.g-.5)*.08));
       half fres=.04+.96*pow(1-saturate(dot(n,view)),5);
       if(_RoadTurn.z==2.){
          float plate=tex2D(_Weave,w*.61+.23*r2.gb).g;
          half flow=1.-smoothstep(.012,.144,abs(plate-.5+.16*(r1.g-.5)));
          half3 melt=lerp(half3(.22,.057,.039),half3(1.9,.39,.013),flow);
          melt+=half3(.57,.58,.17)*pow(flow,5.)*r2.g;
          return half4(Grade(Atmosphere(melt,p,view,sun),i.screen),1);
       }
       half3 deep=half3(.02,.19,.235)+tint*.08;
       float3 mirrorRay=reflect(-view,n);
       half3 refl=lerp(float3(.03,.14,.18),float3(.48,.55,.7),saturate(mirrorRay.y*1.4));
       refl+=lerp(half3(.08,.71,1),half3(.86,.1,.41),step(0.,p.x))*pow(saturate(1.-abs(mirrorRay.x-.18)),7.);
       half3 h=normalize(sun+view);
       half glint=pow(saturate(dot(n,h)),180)*SHADOW_ATTENUATION(i)*Flecks(p,sun);
       half3 col=lerp(deep,refl,.19+fres*.77)+_LightColor0.rgb*glint*2.5;
       float2 splash=float2(abs(q.x)-5.6,q.z-7.45);
       float radial=length(splash);
       half foam=saturate((2.4-radial)*.65+.26*sin(12*radial-_RiverTime*6.)+.35*(r1.g-.5));
       col=lerp(col,half3(.56,.93,.96),foam);
       col=Atmosphere(col,p,view,sun);
       return half4(Grade(col,i.screen),1.-_FocusPass);
     }else if(m>8.5){
       // Raised banks: leaf litter over red laterite, moss creeping over the damp slopes.
       half4 g=tex2D(_Weave,p.xz*float2(.19,.19)+float2(0,_TrailOffset*.19));
       half4 d=tex2D(_Weave,p.xz*1.7+float2(0,_TrailOffset*1.7));
       half leaf=smoothstep(.45,.75,d.r*.7+g.g*.4);
       half3 litter=lerp(half3(.3,.17,.08),half3(.56,.33,.13),d.g)*lerp(.75,1.1,leaf);
       half moss=smoothstep(.45,.8,g.b+.25*(1-n.y))*smoothstep(-.2,.4,p.y);
       tint=lerp(tint*litter*1.75,half3(.19,.3,.1)*(.75+.5*d.b),moss*.85);
       ao=.6+.4*saturate(n.y);
       wrap=.25;
     }else if(m>7.5){
       // Broad marantaceae leaf: glossy upper face, pale midrib, curving side veins, yellowing edge.
       float u=i.uv.x, t=i.uv.y; float a=abs(u);
       half rib=1-smoothstep(.015,.05,a);
       half veins=smoothstep(.75,.95,sin((t*26.-a*7.)*3.1416)*.5+.5)*(1-rib)*.5;
       half edge=smoothstep(.75,1.,a/max(.05,sin(3.1416*t)));
       tint*=.8+.28*veins+.4*rib*half3(.9,1.1,.6)+.1*(tex2D(_Weave,float2(u*.6,t*2.)).r-.5);
       tint=lerp(tint,tint*half3(1.35,1.15,.55),edge*.45);
       gloss=.35;power=48;trans=.8;wrap=.35;
       ao=.55+.45*saturate(t*1.5);
     }else if(m>6.5){
       // Bark: vertical fissures, lichen spots, moss climbing the shaded side, darker roots.
       float2 b=float2(i.uv.x*5.,q.y*.42+i.uv.y*.6);
       half4 f=tex2D(_Weave,b*float2(1.,.5));
       half4 l=tex2D(_Weave,b*float2(2.3,1.1)+.3);
       half fiss=smoothstep(.35,.62,f.a);
       tint*=.58+.48*fiss+.32*(f.g-.5);
       n=normalize(n+half3(l.r-.5,.11*(f.g-.5),f.b-.5)*.38);
       tint=lerp(tint,half3(.62,.63,.52),smoothstep(.72,.8,l.g)*.55);
       half moss=smoothstep(.3,.75,l.b+.35*(1-saturate(p.y*.25))-.15*n.y)*smoothstep(-.3,.3,-dot(n,sun)+.2);
       tint=lerp(tint,half3(.16,.28,.08)*(.8+.4*l.r),moss*.85);
       ao=lerp(.45,1.,saturate((p.y+.4)*.45))*(.75+.25*fiss);
       wrap=.2;
     }else if(m>5.5) {
       float2 d=(i.uv.xy-.5)*2;
       if(abs(q.x)>1.28 || abs(q.z)<.625 && abs(d.x)<.92)d.x*=.6;
       clip(.96-dot(d,d)+.16*(patches-.5));
       tint*=.65+dot(d,d)*.84;
       ao=.6;
     }else if(m>4.5) {
       if(n.y<0)n=-n; tint*=.88;
       half4 c=tex2D(_Weave,q.xz*3.1);
       tint*=.8+.4*c.r;
     }else if(m>3.5){
       half4 wood=tex2D(_Weave,q.zx*float2(.405,.132));
       half4 rings=tex2D(_Weave,q.zx*float2(1.19,.32));
       tint*=.58+.36*wood.a+.33*rings.a+.2*wood.g;
       tint*=.76+.24*smoothstep(0.,.08,min(i.uv.y,1.-i.uv.y));
       half wet=smoothstep(.55,.8,rings.b);
       if(_Weather.w==4.){
          half grain=tex2D(_RidgeSurface,q.xz*float2(.16,.4)+float2(.015*wood.r,.009*rings.g)).b;
          tint*=.37+1.19*grain;
          n=normalize(n+half3(0,0,grain-.5)*.6);
       }
       tint*=1-.25*wet;gloss=.05+.25*wet;power=60;
     }else if(m>2.5){
       half4 leaves=tex2D(_Bough,i.uv.xy);
       clip(leaves.a-.41);
       tint*=leaves.rgb*half3(.93,.99,1.18);
       trans=.7;wrap=.45;gloss=.12;power=30;
       ao=.6+.4*saturate(n.y*.5+.5);
     } else if(m>1.5){
       float2 uv=i.uv.xy; float v=abs(uv.x);
       half ridges=abs(frac(uv.y*18.-v*1.72+.14*sin(uv.y*18.))-.5);
       half groove=smoothstep(.39,.49,ridges);
       tint*=.67+.52*uv.y+.12*groove+.09*sin(uv.y*113.-v*10.);
       tint+=half3(.25,.23,.065)*(1.-smoothstep(.012,.038,v));
       trans=.75;wrap=.4;gloss=.2;power=36;
       ao=.6+.4*uv.y;
     } else if(m>.5){
       half4 grain=tex2D(_Weave,q.xz*float2(.16,.105));
       half4 detail=tex2D(_Weave,q.xz*1.54);
       half4 pebble=tex2D(_Weave,q.xz*4.1);
       float bank=smoothstep(1.28,3.31,abs(p.x)+.72*(grain.g-.5));
       half pebbles=smoothstep(.68,.76,pebble.g);
       tint=lerp(half3(.36,.26,.235),half3(.15,.128,.14),bank*.9);
       tint*=.57+.55*grain.g+.37*detail.g+.22*(grain.r-.5)+.11*(pebble.r-.5);
       tint+=pebbles*.081-.082*smoothstep(.59,.78,detail.b);
       // Damp hollows along the worn centre line hold a little sheen.
       half printMask=0, waveLight=0;
       [unroll] for(int j=0;j<4;j++){
           float2 h=p.xz+float2(0,_TrailOffset)-_HoofTracks[j].xy;
           float age=_HoofTracks[j].w;
           float wave=length(h)-(.055+age*.87);
           half pulse=saturate(1.-abs(wave)*26.)+.47*saturate(1.-abs(wave+.09)*37.);
           waveLight+=pulse*_HoofTracks[j].z*saturate(1.-age*1.72);
           h.x=abs(h.x)-.064;
           h*=float2(15.,6.6);
           printMask+=_HoofTracks[j].z*(1.-smoothstep(.58,1.24,dot(h,h)));
       }
       tint*=1.-.34*saturate(printMask);
       half damp=smoothstep(.42,.67,grain.b+.07*(detail.g-.5))*(1-bank*.74);
       tint*=1-.33*damp;
       tint+=waveLight*half3(.29,.62,.76)*(.43+.57*damp);gloss=.62*damp;power=54;
       float edgeLight=abs(p.x)-2.75+.35*(detail.g-.5)+.55*(grain.g-.5);
       half3 neon=lerp(half3(.015,.73,1.),half3(1.,.048,.35),step(0.,p.x));
       if(_RoadTurn.z<.5)tint+=neon*(.4+.64*damp)*exp(-abs(edgeLight)*1.54);
       half2 seam=abs(frac(q.xz*float2(.55,.666667)+float2(.5,0))-.5);
       if(_RoadTurn.z<.5)tint*=.61+.39*smoothstep(.002,.012,min(seam.x,seam.y));
       tint+=half3(.15,.48,.65)*damp*pow(1.-saturate(view.y),2.);
       half reflection=pow(1.-saturate(view.y),3.);
       tint=lerp(tint,lerp(_MistNear.rgb,_MistFar.rgb,grain.g),damp*(.10+.56*reflection));
       if(_RoadTurn.z>.5){
          tint=i.tint.rgb*(.52+.54*detail.g+.4*grain.g+.12*pebble.g);
          tint=lerp(tint,half3(.13,.20,.08),bank*(_RoadTurn.z==1.?.82:.2));
          gloss=.11*damp;
          if(_Weather.w==2.){
             half3 slab=tex2D(_RidgeSurface,q.xz*float2(.183,.2)).rgb;
             half soot=saturate(.52+grain.g*.36+.25*detail.r);
             tint=half3(.32,.28,.31)*soot*(.32+1.23*slab.r);
             gloss=.18*slab.r;
             n=normalize(n+half3(slab.r-.5,0,slab.g)*.58);
          }
       }
       n=normalize(n+half3(detail.g-.5,0,detail.r-.5)*.35);
     } else {
       ao=lerp(.6,1.,saturate(p.y*2.+.4));
       gloss=.08;
     }
     if(thin)tint*=half3(.69,1.04,1.27);
     half shadow=SHADOW_ATTENUATION(i);
     half fleck=Flecks(p,sun);
     half lit=shadow*fleck;
     half ndl=dot(n,sun);
     half direct=saturate((ndl+wrap)/(1+wrap))*lit;
     half3 col=tint*(Fill(n,ao)+_LightColor0.rgb*direct);
     // Sun through thin leaves.
     half back=pow(saturate(dot(-view,sun)),2.)*.7+.3*saturate(-ndl);
     col+=tint*half3(.83,.92,.37)*_LightColor0.rgb*trans*back*lit;
     half3 h=normalize(sun+view);
     col+=_LightColor0.rgb*gloss*pow(saturate(dot(n,h)),power)*lit;
     col+=pow(1.-saturate(abs(dot(n,view))),3.)*_SkyFill.rgb*.18*ao;
     if(m<.5 && tint.r>.86 && tint.g>.42) col=max(col,tint*1.18);
     if (p.y<.045 && p.y>-.3){
       float2 e=(p.xz-_Hooves.xy)*lerp(float2(1.43,.76),float2(.86,1.27),_Hooves.w);
       float2 cast=e-float2(.61,-.27);
       half shade=.65*smoothstep(0.,1.,1.-dot(e,e)*.7)+.31*smoothstep(0.,1.,1.-dot(cast,cast)*.51);
       half under=contact(p.xz,_Print0)+contact(p.xz,_Print1)+contact(p.xz,_Print2)+contact(p.xz,_Print3);
       // With real-time shadows on, only a soft occlusion pool remains under the animal.
       col*=max(.17,1.-shade*_Hooves.z*lerp(1.,.76,_Haze.w)-.45*under);
     }
     if(_RoadTurn.z<.5)col+=lerp(half3(.01,.41,.65),half3(.78,.02,.16),step(0.,p.x))*exp(-1.03*abs(abs(p.x)-3.)-max(0.,p.y)*.74)*(.54+.46*patches);
     if(_Weather.w==2. && m>.5 && m<1.5){
       half fissure=tex2D(_RidgeSurface,q.xz*float2(.183,.2)).g;
       col+=half3(1.53,.22,.015)*fissure*smoothstep(1.1,3.2,abs(q.x)+patches*.56);
     }
     if(_Weather.w==2.)col+=half3(1.,.18,.018)*(.37+.49*patches)*exp(-abs(abs(q.x)-3.42)*1.62-abs(q.y)*.92);
     if(_Weather.w==5.)col=lerp(col,half3(.096,.225,.254),smoothstep(9.,39.,p.z));
     else col=Atmosphere(col,p,view,sun);
     // Keep the road, gates and all close obstacles sharp.
     float distanceZ=distance(p,_WorldSpaceCameraPos.xyz);
     half background=smoothstep(8.,28.,distanceZ)*(_Weather.w==3.?.26:.61);
     half focus=lerp(background,smoothstep(3.6,11.,distanceZ),_CampFocus);
     if(m<.5 || (m>10.5 && m<11.5))focus=0;
     if(thin) focus=max(focus,.55*(1.-smoothstep(1.,4.,distanceZ)));
     return half4(Grade(col,i.screen),lerp(1.,focus,_FocusPass));
   }
   ENDCG
  }
  Pass {
   Tags { "LightMode"="ShadowCaster" }
   Cull Off
   CGPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_shadowcaster
   #include "UnityCG.cginc"
   #include "Sway.cginc"
   sampler2D _Bough; float _CampFocus;
   struct v2f { V2F_SHADOW_CASTER; float3 uv:TEXCOORD1; };
   v2f vert(appdata_full v){
     v2f o;
     float3 w=mul(unity_ObjectToWorld,v.vertex).xyz;
     w+=Sway(w,v.texcoord.z,v.color.a);
     v.vertex.xyz=mul(unity_WorldToObject,float4(w,1)).xyz;
     o.uv=v.texcoord.xyz;
     TRANSFER_SHADOW_CASTER_NORMALOFFSET(o)
     return o;
   }
   float4 frag(v2f i):SV_Target {
     float m=i.uv.z;
     if(m>2.5 && m<3.5) clip(tex2D(_Bough,i.uv.xy).a-.41);
     if(m>5.5 && m<6.5) clip(-1);
     SHADOW_CASTER_FRAGMENT(i)
   }
   ENDCG
  }
 }
}
