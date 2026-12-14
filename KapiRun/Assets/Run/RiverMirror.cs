using UnityEngine;
namespace Congolingo.Ituri {
    [ExecuteAlways]
    internal sealed class RiverMirror : MonoBehaviour {
        Camera mirror;
        RenderTexture map;
        Renderer water;
        public void Draw(Camera lens,bool full){
            if(!gameObject.activeInHierarchy)return;
            if(!water)water=GetComponent<Renderer>();
            Shader.SetGlobalFloat("_RiverDetail",full?1:0);
            if(!full)return;
            if(!mirror){
                mirror=Sculpt.Node(transform,"River reflection").gameObject.AddComponent<Camera>();
                mirror.enabled=false;
            }
            if(!map){
                map=new RenderTexture(320,512,16,RenderTextureFormat.ARGB32){hideFlags=HideFlags.HideAndDontSave,wrapMode=TextureWrapMode.Clamp};
                map.Create();
            }
            mirror.CopyFrom(lens);mirror.enabled=false;mirror.targetTexture=map;
            mirror.aspect=lens.aspect;
            float level=transform.position.y-.14f;
            var flip=Matrix4x4.Scale(new Vector3(1,-1,1));flip.m13=level*2;
            mirror.transform.position=flip.MultiplyPoint(lens.transform.position);
            var view=lens.worldToCameraMatrix*flip;
            mirror.worldToCameraMatrix=view;
            Vector3 point=view.MultiplyPoint(new Vector3(0,level,0));
            Vector3 normal=view.MultiplyVector(Vector3.up).normalized;
            mirror.projectionMatrix=mirror.CalculateObliqueMatrix(new Vector4(normal.x,normal.y,normal.z,-Vector3.Dot(point,normal)));
            var old=GL.invertCulling;
            try{
                water.enabled=false;GL.invertCulling=!old;
                mirror.Render();
            }finally{GL.invertCulling=old;water.enabled=true;}
            Shader.SetGlobalTexture("_RiverMirror",map);
        }
        void OnDisable(){
            if(mirror)mirror.targetTexture=null;
            if(!map)return;
            map.Release();
            if(Application.isPlaying)Destroy(map);else DestroyImmediate(map);
            map=null;
        }
    }
}
