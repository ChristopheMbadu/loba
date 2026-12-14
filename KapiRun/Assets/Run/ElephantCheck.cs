#if UNITY_EDITOR
using UnityEngine;
using UnityEditor;
using Congolingo.Ituri;
public static class ElephantCheck {
    [MenuItem("Congolingo/Wildlife check")]
    static void Render(){
        var obj=new GameObject("Wildlife preview"){hideFlags=HideFlags.HideAndDontSave};
        var rt=RenderTexture.GetTemporary(540,1080,24,RenderTextureFormat.ARGB32,RenderTextureReadWrite.Default,4);
        var frame=new Texture2D(540,1080,TextureFormat.RGB24,false);
        var old=RenderTexture.active;
        try{
            var forest=new Forest(obj.transform);
            var cam=forest.lens;
            cam.targetTexture=rt;
            var run=new Trail(JsonUtility.FromJson<Course>(Resources.Load<TextAsset>("ln").text),new Passport{cleared=160},22);
            run.StartRun();run.markers.Clear();forest.Stage(run);
            for(int i=0;i<3;i++){
                run.Distance=9+i*3;
                forest.Draw(run,1,false);
                if(i==2){
                    cam.transform.position=new Vector3(.8f,1.54f,.1f);
                    cam.transform.LookAt(new Vector3(4.9f,1.44f,7.55f));
                    cam.fieldOfView=56;
                }
                Tile.Capture(obj,cam);
                RenderTexture.active=rt;frame.ReadPixels(new Rect(0,0,540,1080),0,0);frame.Apply();
                System.IO.File.WriteAllBytes("Build/Elephant"+i+".png",frame.EncodeToPNG());
            }
        }finally{
            RenderTexture.active=old;Object.DestroyImmediate(obj);Object.DestroyImmediate(frame);RenderTexture.ReleaseTemporary(rt);
        }
    }
}
#endif
