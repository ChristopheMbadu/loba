#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.Media;
using UnityEngine;
using Congolingo.Ituri;

public static class RouteReel {
    [MenuItem("Congolingo/Render ten routes")]
    static void Record()=>Record(false);
    [MenuItem("Congolingo/Render Katanga")]
    static void Katanga()=>Record(false,true);
    [MenuItem("Congolingo/Render highlands")]
    static void Mountains()=>Record(true);
    [MenuItem("Congolingo/Render Congo river")]
    static void River()=>Record(false,false,true);
    [MenuItem("Congolingo/Render Kivu")]
    static void Lake()=>Record(false,false,false,true);
    [MenuItem("Congolingo/Render Matadi")]
    static void Port()=>Record(false,false,false,false,true);
    [MenuItem("Congolingo/Render Kundelungu")]
    static void Plains()=>Record(false,savanna:true);
    [MenuItem("Congolingo/Render Kongo")]
    static void Kongo()=>Record(false,kongo:true);
    [MenuItem("Congolingo/Render Ituri")]
    static void ForestRun()=>Record(false,ituri:true);
    static void Record(bool mountains,bool mine=false,bool river=false,bool lake=false,bool port=false,bool savanna=false,bool kongo=false,bool ituri=false){
        const int width=640,height=1200,fps=30;
        var obj=new GameObject("Journey preview"){hideFlags=HideFlags.HideAndDontSave};
        var old=RenderTexture.active;
        var rt=RenderTexture.GetTemporary(width,height,24,RenderTextureFormat.ARGB32,RenderTextureReadWrite.Default,4);
        var frame=new Texture2D(width,height,TextureFormat.RGBA32,false);
        var forest=new Forest(obj.transform);
        var cam=forest.lens;
        try{
            var course=JsonUtility.FromJson<Course>(Resources.Load<TextAsset>("ln").text);
            cam.targetTexture=rt;
            var settings=new VideoTrackAttributes{width=width,height=height,frameRate=new MediaRational(fps),includeAlpha=false,bitRateMode=VideoBitrateMode.High};
            using(var movie=new MediaEncoder(ituri?"Build/Ituri.mp4":kongo?"Build/Kongo.mp4":savanna?"Build/Kundelungu.mp4":port?"Build/Matadi.mp4":lake?"Build/Kivu.mp4":river?"Build/CongoRiver.mp4":mine?"Build/Katanga.mp4":mountains?"Build/Highlands.mp4":"Build/CongoJourney.mp4",settings)){
                void Write(){
                    Tile.Capture(obj,cam);
                    RenderTexture.active=rt;frame.ReadPixels(new Rect(0,0,width,height),0,0);
                    frame.Apply();
                    if(!movie.AddFrame(frame))throw new System.IO.IOException("Frame encoding failed");
                }
                for(int w=0;w<10;w++){
                    if(ituri && w!=1)continue;
                    if(kongo && w!=9)continue;
                    if(savanna && w!=8)continue;
                    if(port && w!=7)continue;
                    if(lake && w!=6)continue;
                    if(river && w!=3)continue;
                    if(mine && w!=5)continue;
                    if(mountains && w!=2 && w!=4)continue;
                    var run=new Trail(course,new Passport{cleared=20*w+(river?1:0),style=mountains?0:w%5},14+w);
                    if(w==0)for(int j=0;j<50;j++){forest.Draw(run,1f/fps,false);Write();}
                    run.StartRun();
                    if(ituri){
                        run.Pause(true);run.Camp();run.Scout(1);
                        forest.Stage(run);
                        for(int j=0;j<235;j++){
                            run.Explore(1f/fps,1);
                            forest.Draw(run,1f/fps,false);Write();
                        }
                        run.Pause(true);run.Camp();run.StartRun();
                    }
                    if(savanna||kongo){
                        forest.Stage(run);
                        for(int j=0;j<75 && run.Distance<18;j++){
                            var hazard=run.markers.Find(m=>m.type!=Item.Gem&&!m.passed);
                            if(hazard!=null&&run.SecondsToContact(hazard)<.45f)break;
                            run.Step(1f/fps);forest.Draw(run,1f/fps,false);Write();
                        }
                    }
                    if(river){
                        forest.Stage(run);forest.Draw(run,1,false);
                        bool jumped=false;
                        for(int j=0;j<119;j++){
                            var log=run.markers.Find(m=>m.type==Item.Log && !m.passed);
                            if(!jumped && log!=null && run.SecondsToContact(log)<.43f){
                                run.Move(0,1);jumped=true;
                            }
                            run.Step(1f/fps);
                            forest.Draw(run,1f/fps,false);Write();
                        }
                    }
                    run.Distance=29;if(run.Fork)run.Turn(1);
                    run.ChallengeDone=true;
                    run.Distance=run.Length-(lake||port||savanna?55:kongo||ituri?50:47);run.markers.RemoveAll(m=>m.z<run.Distance);
                    forest.Stage(run);forest.Draw(run,1,false);
                    for(int i=0;i<(lake?291:kongo||ituri?196:port||savanna?179:110);i++){
                        if(run.InCrossing&&!run.AutoRide&&!run.Traversing)run.Move(0,run.Descend?-1:1);
                        var gem=run.markers.Find(m=>m.type==Item.Gem&&!m.passed);
                        if(gem!=null&&gem.lane!=run.Lane)run.Move(gem.lane-run.Lane,0);
                        run.Step(1f/fps);
                        forest.Draw(run,1f/fps,false);
                        Write();
                    }
                }
            }
            Debug.Log("Congo Journey reel complete");
        }finally{
            RenderTexture.active=old;cam.targetTexture=null;
            Object.DestroyImmediate(obj);Object.DestroyImmediate(frame);
            RenderTexture.ReleaseTemporary(rt);
        }
    }
}
#endif
