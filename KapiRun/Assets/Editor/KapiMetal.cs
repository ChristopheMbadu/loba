using UnityEditor;
using UnityEngine;
using UnityEditor.Build.Reporting;

public static class KapiMetal {
    const string Pending = "Congolingo.ExportMetal";
    [MenuItem("Congolingo/Export native iPhone")]
    public static void StartExport() {
        if (EditorApplication.isPlaying || EditorApplication.isCompiling) return;
        if (EditorUserBuildSettings.activeBuildTarget == BuildTarget.iOS) { Export(); return; }
        SessionState.SetBool(Pending,true);
        if(!EditorUserBuildSettings.SwitchActiveBuildTargetAsync(BuildTargetGroup.iOS, BuildTarget.iOS)) {
            SessionState.EraseBool(Pending);
            Debug.LogError("Could not switch to iOS");
        }
    }
    [InitializeOnLoadMethod]
    static void Resume(){
        if(SessionState.GetBool(Pending,false))EditorApplication.delayCall += WaitForImport;
    }
    static void WaitForImport(){
        if(EditorApplication.isCompiling || EditorApplication.isUpdating) {EditorApplication.delayCall+=WaitForImport;return;}
        SessionState.EraseBool(Pending);
        if(EditorUserBuildSettings.activeBuildTarget==BuildTarget.iOS)Export();
    }
    static void Export(){
        PlayerSettings.SplashScreen.showUnityLogo=false;
        PlayerSettings.SplashScreen.show=false;
        PlayerSettings.iOS.microphoneUsageDescription="Record and replay your voice locally during an optional Kapi Run challenge.";
        PlayerSettings.defaultInterfaceOrientation=UIOrientation.Portrait;
        PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.iOS,false);
        PlayerSettings.SetGraphicsAPIs(BuildTarget.iOS,new[]{UnityEngine.Rendering.GraphicsDeviceType.Metal});
        PlayerSettings.iOS.sdkVersion=iOSSdkVersion.DeviceSDK;
        PlayerSettings.iOS.targetOSVersionString="17.0";
        var report=BuildPipeline.BuildPlayer(new BuildPlayerOptions{
            scenes=new[]{"Assets/Ituri.unity"},target=BuildTarget.iOS,
            locationPathName="Build/Metal",options=BuildOptions.None});
        Debug.Log("Kapi Metal export: "+report.summary.result);
    }
}
