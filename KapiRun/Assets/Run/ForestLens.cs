using UnityEngine;
namespace Congolingo.Ituri {
    // Forest materials store defocus in the camera target alpha channel.
    // No depth prepass. All interactive objects stay in focus.
    [ExecuteAlways,RequireComponent(typeof(Camera))]
    public sealed class ForestLens : MonoBehaviour {
        Material lens;
        void OnEnable(){
            var shader=Resources.Load<Shader>("Focus");
            if(shader && shader.isSupported)lens=new Material(shader){hideFlags=HideFlags.HideAndDontSave};
        }
        void OnDisable(){
            if(!lens)return;
            if(Application.isPlaying)Destroy(lens);else DestroyImmediate(lens);
        }
        void OnRenderImage(RenderTexture src,RenderTexture dst){
            if(!lens){Graphics.Blit(src,dst);return;}
            int w=Mathf.Max(1,src.width/4),h=Mathf.Max(1,src.height/4);
            var a=RenderTexture.GetTemporary(w,h,0);
            var b=RenderTexture.GetTemporary(w,h,0);
            try {
                a.filterMode=b.filterMode=FilterMode.Bilinear;
                Graphics.Blit(src,a,lens,0);
                Graphics.Blit(a,b,lens,1);
                Graphics.Blit(b,a,lens,1);
                lens.SetTexture("_Halation",a);
                Graphics.Blit(src,dst,lens,2);
            } finally {
                RenderTexture.ReleaseTemporary(a);
                RenderTexture.ReleaseTemporary(b);
            }
        }
    }
}
