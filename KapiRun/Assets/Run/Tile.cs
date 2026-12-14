#if UNITY_EDITOR
using UnityEditor;
using UnityEngine;
using System.IO;
namespace Congolingo.Ituri {
    public static class Tile {
        // Render game artwork from the same model and jungle used in gameplay.
        // Camera.Render in Edit Mode does not run the normal animation skinning
        // update. Bake the current pose for the cover and for render checks.
        public static void Capture(GameObject obj, Camera camera) {
            var skin=obj.GetComponentInChildren<SkinnedMeshRenderer>();
            var mesh=new Mesh();
            skin.BakeMesh(mesh);skin.enabled=false;
            var temp=Sculpt.Node(skin.transform,"Preview hide").gameObject;
            temp.AddComponent<MeshFilter>().sharedMesh=mesh;
            temp.AddComponent<MeshRenderer>().sharedMaterials=skin.sharedMaterials;
            try{camera.Render();}
            finally{Object.DestroyImmediate(temp);Object.DestroyImmediate(mesh);skin.enabled=true;}
        }
        public static void Render() {
            var obj=new GameObject("Kapi art"){hideFlags=HideFlags.HideAndDontSave};
            var old=RenderTexture.active;
            var rt=RenderTexture.GetTemporary(960,528,24,RenderTextureFormat.ARGB32,RenderTextureReadWrite.Default,4);
            var png=new Texture2D(960,528,TextureFormat.RGB24,false);
            try {
                var forest=new Forest(obj.transform);
                var course=JsonUtility.FromJson<Course>(Resources.Load<TextAsset>("ln").text);
                forest.Draw(new Trail(course,null,0),1,false);
                var cam=forest.lens;
                cam.targetTexture=rt;
                cam.transform.position=new Vector3(0,1.30f,-2.93f);
                cam.transform.LookAt(new Vector3(0,1.12f,0));cam.fieldOfView=52;
                Capture(obj,cam);RenderTexture.active=rt;
                png.ReadPixels(new Rect(0,0,960,528),0,0);png.Apply();
                Directory.CreateDirectory("Build");
                File.WriteAllBytes("Build/practice_runner.png",png.EncodeToPNG());
            } finally {
                RenderTexture.active=old;
                var lens=obj.GetComponentInChildren<Camera>();if(lens) lens.targetTexture=null;
                Object.DestroyImmediate(obj);Object.DestroyImmediate(png);
                RenderTexture.ReleaseTemporary(rt);
            }
        }
    }
}
#endif
