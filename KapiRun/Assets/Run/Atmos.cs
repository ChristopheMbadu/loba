using UnityEngine;
using UnityEngine.Rendering;
using static UnityEngine.Mathf;

namespace Congolingo.Ituri
{
    // Sun, shadows and the colour of the air. The ten missions move from a cool misty morning
    // through bright midday to a low golden afternoon. Everything is pushed to the shaders as
    // globals, so there is no post-processing pass and no extra render target on mobile.
    internal sealed class Atmos
    {
        struct Light4 { public Vector3 toSun; public Color sun, sky, ground, mistNear, mistFar; public float flecks, shade; }
        static readonly Light4[] Day = {
            new Light4{ toSun=new Vector3(-.66f,.62f,.42f), sun=Hex(0xffb278,1.02f), sky=Hex(0x7699b8,.9f), ground=Hex(0x425274,.7f), mistNear=Hex(0x38778c), mistFar=Hex(0x618697), flecks=.78f, shade=.24f },
            new Light4{ toSun=new Vector3(-.48f,.84f,.25f), sun=Hex(0xfff0d2,1.08f), sky=Hex(0x9cb4bd,.92f), ground=Hex(0x5e6040,.68f), mistNear=Hex(0x6a8e7c), mistFar=Hex(0x82adb1), flecks=.8f, shade=.22f },
            new Light4{ toSun=new Vector3(-.58f,.47f,.66f), sun=Hex(0xffbf78,1.1f), sky=Hex(0x96a3a6,.84f), ground=Hex(0x635335,.68f), mistNear=Hex(0x6f7d63), mistFar=Hex(0xbe8698), flecks=.82f, shade=.2f },
        };
        static Color Hex(int rgb,float k=1){var c=(Color)Sculpt.Paint(rgb);return new Color(c.r*k,c.g*k,c.b*k,1);}
        static readonly int SkyFill=Shader.PropertyToID("_SkyFill"), GroundFill=Shader.PropertyToID("_GroundFill"), SunTint=Shader.PropertyToID("_SunTint"),
            MistNear=Shader.PropertyToID("_MistNear"), MistFar=Shader.PropertyToID("_MistFar"), Haze=Shader.PropertyToID("_Haze"), Grading=Shader.PropertyToID("_Grade");
        public readonly Light sun;
        readonly Camera lens;
        int tier=-1,steady;
        readonly bool premium=Application.isEditor||(SystemInfo.systemMemorySize>=5500 && SystemInfo.graphicsShaderLevel>=45);
        public bool FullQuality=>tier==0;
        float slow, sampleTime, mood=-1;
        int frames;
        public Color Horizon { get; private set; }

        public Atmos(Transform root,Camera lens) {
            this.lens=lens;
            sun=Sculpt.Node(root,"Sun through the canopy").gameObject.AddComponent<Light>();
            sun.type=LightType.Directional;
            sun.shadowStrength=.8f;
            sun.shadowBias=.035f;sun.shadowNormalBias=.35f;sun.shadowNearPlane=.2f;
            RenderSettings.fog=false;
            RenderSettings.ambientMode=AmbientMode.Flat;
            RenderSettings.ambientLight=Color.black;
            RenderSettings.sun=sun;
            // Start on the full look unless the device is clearly small. Measured frame times refine it.
            bool small=SystemInfo.systemMemorySize>0 && SystemInfo.systemMemorySize<3000;
            Tier(small?1:0);
            Mission(1,true);
        }
        // 0: soft shadows with 4x MSAA on premium devices. 1: hard 512 shadows, no MSAA. 2: no real-time shadows;
        // the shaders fall back to the painted contact shadow that shipped before.
        void Tier(int t){
            if(t==tier)return;
            tier=t;
            sun.shadows=t==0?LightShadows.Soft:t==1?LightShadows.Hard:LightShadows.None;
            sun.shadowResolution=t==0?(premium?LightShadowResolution.High:LightShadowResolution.Medium):LightShadowResolution.Low;
            Shader.SetGlobalVector(Haze,new Vector4(.55f,Day[0].flecks,Day[0].shade,t<2?1:0));
            mood=-1;
            // Edit-mode preview renders must not rewrite the project's quality levels.
            if(!Application.isPlaying)return;
            QualitySettings.shadowProjection=ShadowProjection.StableFit;
            QualitySettings.shadowCascades=1;
            QualitySettings.shadowDistance=t==0?24:18;
            QualitySettings.shadowResolution=t==0?(premium?ShadowResolution.High:ShadowResolution.Medium):ShadowResolution.Low;
            QualitySettings.shadows=t==0?ShadowQuality.All:t==1?ShadowQuality.HardOnly:ShadowQuality.Disable;
            QualitySettings.antiAliasing=t==0?(premium?4:2):0;
            QualitySettings.pixelLightCount=1;
        }
        // Call every frame while running. Drops a tier after two seconds averaging under ~40 fps.
        public void Watch(float dt,bool running) {
            if(!running || dt<=0){frames=0;sampleTime=0;return;}
            frames++;sampleTime+=dt;
            if(sampleTime<2)return;
            slow=sampleTime/frames;
            frames=0;sampleTime=0;
            if(slow>1/38f && tier<2){steady=0;Tier(tier+1);}
            else if(slow<1/55f && tier>0 && premium){
                if(++steady>=6){steady=0;Tier(tier-1);}
            }else steady=0;
        }
        public void Mission(int level,bool force=false) {
            float k=Clamp01((level-1)/9f)*2;
            if(!force && Abs(k-mood)<.001f)return;
            mood=k;
            int a=Min(1,FloorToInt(k));float f=SmoothStep(0,1,k-a);
            var A=Day[a];var B=Day[a+1];
            var toSun=Vector3.Lerp(A.toSun,B.toSun,f).normalized;
            sun.transform.rotation=Quaternion.LookRotation(-toSun,Vector3.up);
            sun.color=Color.Lerp(A.sun,B.sun,f);sun.intensity=1;
            var mistFar=Color.Lerp(A.mistFar,B.mistFar,f);
            Shader.SetGlobalVector(SkyFill,(Vector4)Color.Lerp(A.sky,B.sky,f));
            Shader.SetGlobalVector(GroundFill,(Vector4)Color.Lerp(A.ground,B.ground,f));
            Shader.SetGlobalVector(SunTint,(Vector4)Color.Lerp(A.sun,B.sun,f));
            var near=Color.Lerp(A.mistNear,B.mistNear,f);near.a=6;
            mistFar.a=43;
            Shader.SetGlobalVector(MistNear,(Vector4)near);
            Shader.SetGlobalVector(MistFar,(Vector4)mistFar);
            Shader.SetGlobalVector(Haze,new Vector4(.55f,Lerp(A.flecks,B.flecks,f),Lerp(A.shade,B.shade,f),tier<2?1:0));
            Shader.SetGlobalVector(Grading,new Vector4(.78f,1.06f,.32f,0));
            Horizon=mistFar;
            if(lens)lens.backgroundColor=mistFar;
        }
    }
}
