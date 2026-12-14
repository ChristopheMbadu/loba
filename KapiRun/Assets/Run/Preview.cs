#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.Media;
using System.IO;
using UnityEngine;
using Congolingo.Ituri;
public static class IturiPreview {
    [MenuItem("Congolingo/Render portrait checks")]
    public static void Render() {
        Welcome();
        Tile.Render();
        Inspect();
        UnityEngine.Debug.Log("Ituri preview rendered");
    }
    // Keep the launch still separate from the small QA snapshots.
    [MenuItem("Congolingo/Render welcome artwork")]
    public static void Welcome(){
        const int width=1625,height=3120;
        var obj=new GameObject("Welcome"){hideFlags=HideFlags.HideAndDontSave};
        var old=RenderTexture.active;
        var rt=RenderTexture.GetTemporary(width,height,24,RenderTextureFormat.ARGB32,RenderTextureReadWrite.Default,4);
        var png=new Texture2D(width,height,TextureFormat.RGB24,false);
        try{
            var forest=new Forest(obj.transform);
            var course=JsonUtility.FromJson<Course>(Resources.Load<TextAsset>("ln").text);
            forest.lens.targetTexture=rt;
            forest.Draw(new Trail(course,null,1),1,false);
            Tile.Capture(obj,forest.lens);
            RenderTexture.active=rt;
            png.ReadPixels(new Rect(0,0,width,height),0,0,false);
            Directory.CreateDirectory("Build");
            File.WriteAllBytes("Build/KapiWelcome.png",png.EncodeToPNG());
            Debug.Log("Welcome artwork rendered");
        }finally{
            RenderTexture.active=old;
            Object.DestroyImmediate(obj);
            Object.DestroyImmediate(png);
            RenderTexture.ReleaseTemporary(rt);
        }
    }
    [MenuItem("Congolingo/Render motion check")]
    public static void Motion(){
        const int width=640,height=1120,fps=30;
        var obj=new GameObject("Motion preview"){hideFlags=HideFlags.HideAndDontSave};
        var old=RenderTexture.active;
        var rt=RenderTexture.GetTemporary(width,height,24,RenderTextureFormat.ARGB32,RenderTextureReadWrite.Default,4);
        var frame=new Texture2D(width,height,TextureFormat.RGBA32,false);
        var forest=new Forest(obj.transform);
        var cam=forest.lens;
        try{
            var course=JsonUtility.FromJson<Course>(Resources.Load<TextAsset>("ln").text);
            var run=new Trail(course,null,1);
            cam.targetTexture=rt;
            var settings=new VideoTrackAttributes{width=width,height=height,frameRate=new MediaRational(fps),includeAlpha=false,bitRateMode=VideoBitrateMode.High};
            Directory.CreateDirectory("Build");
            using(var movie=new MediaEncoder("Build/KapiRun.mp4",settings)){
                forest.Draw(run,1,false);
                for(int i=0;i<fps*12;i++){
                    if(i==fps*3){run.StartRun();forest.Stage(run);}
                    if(run.Fork)run.Turn(1);if(run.Study)run.ChallengeDone=true;
                    if(run.mode==Mode.Running){
                        var next=run.markers.Find(m=>!m.passed);
                        if(next!=null && next.type==Item.Gem && next.lane!=run.Lane)run.Move(next.lane-run.Lane,0);
                        if(next!=null && (next.z-run.Distance)/run.Speed<.48f){
                            if(next.type==Item.Rock && next.lane==run.Lane)run.Move(next.lane==1?-1:1,0);
                            if(next.type==Item.Log && run.Jump==0)run.Move(0,1);
                            if(next.type==Item.Vine && run.Duck==0)run.Move(0,-1);
                        }
                        run.Step(1f/fps);
                    }
                    forest.Draw(run,1f/fps,false);
                    if(i<fps*3){
                        float t=Mathf.SmoothStep(0,1,i/(3f*fps));
                        cam.transform.position+=new Vector3(-.155f+.21f*t,.07f*t,.36f*t);
                        cam.transform.LookAt(new Vector3(.04f,1.19f,0));
                    }
                    Tile.Capture(obj,cam);
                    RenderTexture.active=rt;frame.ReadPixels(new Rect(0,0,width,height),0,0);
                    frame.Apply();
                    if(!movie.AddFrame(frame))throw new IOException("Could not write frame "+i);
                }
            }
            Debug.Log("Motion check complete");
        }finally{
            RenderTexture.active=old;cam.targetTexture=null;
            Object.DestroyImmediate(obj);Object.DestroyImmediate(frame);RenderTexture.ReleaseTemporary(rt);
        }
    }
    static void Inspect(){
        var obj=new GameObject("Preview"){hideFlags=HideFlags.HideAndDontSave};
        var old=RenderTexture.active;
        var rt=RenderTexture.GetTemporary(500,960,24,RenderTextureFormat.ARGB32,RenderTextureReadWrite.Default,4);
        var png=new Texture2D(500,960,TextureFormat.RGB24,false);
        var forest=new Forest(obj.transform);
        var cam=forest.lens;
        try {
            var course=JsonUtility.FromJson<Course>(Resources.Load<TextAsset>("ln").text);
            var run=new Trail(course,null,1);
            cam.targetTexture=rt;
            void Snap(string name) {
                Tile.Capture(obj,cam);RenderTexture.active=rt;
                png.ReadPixels(new Rect(0,0,500,960),0,0);png.Apply();
                File.WriteAllBytes("Build/"+name+".png",png.EncodeToPNG());
            }
            forest.Draw(run,1,false); Snap("standing");
            run.StartRun();forest.Stage(run);
            var sheet=new Texture2D(960,480,TextureFormat.RGB24,false);
            int pose=0;
            for(int i=0;i<375;i++){
                run.Step(1/60f);forest.Draw(run,1/60f,false);
                if(i==31){ Snap("running");CitySnapshot.Save(obj); }
                if(i==53)Snap("stride");
                if(i==332)Snap("river");
                if(i==374){
                    run.markers.Clear();forest.Stage(run);
                    foreach(int metres in new[]{10,16,22,32,40,55,68}){
                        run.Distance=metres;
                        forest.Draw(run,.1f,false);Snap("Kin"+metres);
                    }
                }
                if(i>=30 && i<54 && (i-30)%3==0){
                    cam.transform.position=new Vector3(2.44f,1.05f,0);
                    cam.transform.LookAt(new Vector3(0,1.05f,0));
                    cam.fieldOfView=92;
                    Tile.Capture(obj,cam);RenderTexture.active=rt;
                    // Sample the centre square at half resolution.
                    png.ReadPixels(new Rect(0,0,500,960),0,0);png.Apply();
                    var pixels=png.GetPixels32();
                    for(int y=0;y<240;y++)for(int x=0;x<240;x++)
                        sheet.SetPixel(240*(pose%4)+x,240*(1-pose/4)+y,pixels[(240+y*2)*500+10+x*2]);
                    pose++;
                }
            }
            sheet.Apply();File.WriteAllBytes("Build/footfall.png",sheet.EncodeToPNG());
            Object.DestroyImmediate(sheet);
            for(int w=0;w<10;w++){
                var demo=new Trail(course,new Passport{cleared=w*20},42);demo.StartRun();forest.Stage(demo);
                demo.Distance=21;forest.Draw(demo,1,false);Snap("World"+w);
                var thumb=new Texture2D(500,254,TextureFormat.RGB24,false);
                thumb.ReadPixels(new Rect(0,(w==2||w==4)?651:511,500,254),0,0);thumb.Apply();
                File.WriteAllBytes("Assets/Resources/Route"+w+".jpg",thumb.EncodeToJPG(90));
                Object.DestroyImmediate(thumb);
                demo.Distance=29;if(demo.Fork)demo.Turn(1);forest.Stage(demo);
                demo.ChallengeDone=true;demo.Distance=demo.Length-31;demo.Traversing=!demo.AutoRide;
                if(w==0)demo.X=1;
                forest.Draw(demo,1,false);Snap("Crossing"+w);
            }
            foreach(var item in new[]{Item.Rock,Item.Log,Item.Vine}) {
                var test=new Trail(course,null,1);test.StartRun();
                test.markers.Clear();test.markers.Add(new Marker{type=item,z=18});
                forest.Stage(test);
                void Frame(){test.Step(1/60f);forest.Draw(test,1/60f,false);}
                for(int n=0;n<200;n++)Frame();
                Snap(item+"-stop");
                void Side(string label){
                    cam.transform.position=new Vector3(4,1.25f,-.6f);
                    cam.transform.LookAt(new Vector3(0,1.1f,.6f));
                    Snap(item+label);
                }
                Side("-contact");
                test.Move(item==Item.Rock?1:0,item==Item.Log?1:item==Item.Vine?-1:0);
                for(int n=0;n<100 && test.Distance<18;n++)Frame();
                Snap(item+"-clear");
                Side("-crossing");
            }
        } finally {
            RenderTexture.active=old;cam.targetTexture=null;
            Object.DestroyImmediate(obj);Object.DestroyImmediate(png);
            RenderTexture.ReleaseTemporary(rt);
        }
    }
}
#endif
