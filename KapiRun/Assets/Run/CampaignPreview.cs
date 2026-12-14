#if UNITY_EDITOR
using UnityEditor;
using UnityEngine;
using System.Collections;
using System.IO;

namespace Congolingo.Ituri {
    public sealed partial class KapiRun {
        const string CheckKey="Kapi.CheckJourney";
        [MenuItem("Congolingo/Check campaign in Play Mode")]
        static void CheckGame(){
            if(EditorApplication.isPlaying)return;
            SessionState.SetBool(CheckKey,true);
            EditorApplication.isPlaying=true;
        }
        IEnumerator CaptureUI(string key){
            yield return null;
            yield return new WaitForEndOfFrame();
            var image=new Texture2D(Screen.width,Screen.height,TextureFormat.RGB24,false);image.ReadPixels(new Rect(0,0,Screen.width,Screen.height),0,0);image.Apply();
            File.WriteAllBytes("Build/UI-"+key+".png",image.EncodeToPNG());
            Destroy(image);
        }
        IEnumerator Journey(){
            yield return CaptureUI("Camp");
            panel=Panel.Map;region=1;
            yield return CaptureUI("Map");
            panel=Panel.Pack;
            yield return CaptureUI("Kit");
            panel=Panel.Journal;
            yield return CaptureUI("Book");
            panel=Panel.Home;
            for(int i=0;i<8;i++){
                trail.Select(i+1);Run();
                if(i==1){
                    trail.Distance=28.99f;
                    yield return CaptureUI("ContinuousRun");
                    if(trail.Branch==0 || trail.Distance<=29)throw new System.Exception("Run stalled at fork");
                }
                trail.Branch=1;trail.Distance=trail.Length-46;
                yield return CaptureUI("Study"+i);
                if(i==6){
                    var fixedList=shopping;
                    reveal=false;
                    yield return CaptureUI("MarketPick");
                    if(reveal || fixedList!=shopping)throw new System.Exception("Market reshuffled after start");
                    PickMarketItem(3);
                    if(cursor!=0 || bad!=3)throw new System.Exception("Wrong item accepted");
                    PickMarketItem(0);
                    reveal=true;
                    yield return CaptureUI("MarketReview");
                    reveal=false;
                    yield return CaptureUI("MarketSecond");
                    if(cursor!=1 || !used[0] || fixedList!=shopping || reveal)throw new System.Exception("Shopping progress reset");
                    PickMarketItem(1);PickMarketItem(2);
                    if(trail.Study || !trail.ChallengeDone)throw new System.Exception("Market did not resume run");
                    Debug.Log("Market list play test passed");
                }else ContinueRun();
                resumeAt=0;
                trail.markers.Clear();trail.Distance=trail.Length-.01f;
                trail.Step(.1f);
                if(i==0)yield return CaptureUI("Gate");
                if(!trail.Answer(trail.Choices.IndexOf(trail.Target)))throw new System.Exception("Gate did not open");
                if(i==0)yield return CaptureUI("Reward");
                trail.Camp();
            }
            region=4;trail.Scout(4);forest.Stage(trail);
            yield return CaptureUI("Explore");
            Debug.Log("Kapi campaign UI check complete");
            EditorApplication.isPlaying=false;
        }
    }
}
#endif
