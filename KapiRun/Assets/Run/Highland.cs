using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;
namespace Congolingo.Ituri {
    // The distant cone is stable in world space. Only the foreground follows the bends.
    internal sealed class Highland {
        readonly Transform parent;
        readonly Transform[,] ridges=new Transform[2,2];
        Transform current;
        Texture2D surface;
        public Highland(Transform root){parent=root;}
        Transform Relief(int index,int stride){
            var key=index==0?"Caldera":"Massif";
            var src=Resources.Load<TextAsset>(key+"Height").bytes;
            var heights=new short[src.Length/2];
            System.Buffer.BlockCopy(src,0,heights,0,src.Length);
            var stone=new Material(Resources.Load<Shader>("Highland"));
            stone.mainTexture=Resources.Load<Texture2D>(key);
            stone.mainTexture.wrapMode=TextureWrapMode.Clamp;
            stone.mainTexture.anisoLevel=4;
            var s=new Sculpt();
            // Keep the first slope behind the 49 m obstacle draw distance even at the finale.
            s.Sheet(256/stride,192/stride,(u,v)=>new Vector3(168*u-84,
                heights[RoundToInt(v*192)*257+RoundToInt(u*256)]/512f,Mathf.Max(56+60*v,31+114*v)),(u,v)=>0xffffff);
            var obj=s.Finish(parent,key,stone);
            var renderer=obj.GetComponent<Renderer>();
            renderer.shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            renderer.receiveShadows=false;
            return obj;
        }
        public void Draw(Trail run,bool detailed){
            int w=run.World;
            Shader.SetGlobalFloat("_SummitDetail",detailed?1:0);
            Transform next=null;
            if(w==2||w==4||w==3||w==6||w==8||w==5||w==7||w==9||w==1){
                if(!surface){
                    surface=Resources.Load<Texture2D>("RidgeSurface");
                    surface.anisoLevel=8;
                    Shader.SetGlobalTexture("_RidgeSurface",surface);
                }
            }
            if(w==2||w==4||w==3||w==6){
                int i=w==2?0:1, tier=detailed?0:1;
                if(!ridges[i,tier])ridges[i,tier]=Relief(i,tier+1);
                next=ridges[i,tier];
                float d=run.Distance;
                float variation=(run.Local-1)%5;
                next.localPosition=new Vector3(2.3f*Sin(.017f*d)+variation*2.2f-run.X*.18f,w==2||w==4?0:-14,4-.023f*d);
                Shader.SetGlobalFloat("_PeakX",next.localPosition.x/98f);
            }
            if(current==next)return;
            if(current)current.gameObject.SetActive(false);
            if(next)next.gameObject.SetActive(true);
            current=next;
        }
    }
}
