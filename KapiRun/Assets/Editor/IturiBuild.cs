using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEditor.Build.Reporting;
using UnityEngine;
using System.IO;

public static class IturiBuild
{
    const string ScenePath = "Assets/Ituri.unity";

    [MenuItem("Congolingo/Build Practice for both apps")]
    public static void Export()
    {
        if(EditorApplication.isPlaying || EditorApplication.isCompiling) return;
        IturiPreview.Render();
        if(!File.Exists(ScenePath)) {
            var scene=UnityEngine.SceneManagement.SceneManager.GetActiveScene();
            if(string.IsNullOrEmpty(scene.path)) {
                if(!EditorSceneManager.SaveScene(scene,ScenePath)) return;
            } else {
                scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Additive);
                if(!EditorSceneManager.SaveScene(scene,ScenePath))return;
                EditorSceneManager.CloseScene(scene,true);
            }
        }
        EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(ScenePath,true)};
        PlayerSettings.companyName="Congolingo";
        PlayerSettings.productName="Kapi Run";
        PlayerSettings.WebGL.compressionFormat=WebGLCompressionFormat.Disabled;
        PlayerSettings.WebGL.dataCaching=false;
        PlayerSettings.WebGL.initialMemorySize=64;
        PlayerSettings.WebGL.maximumMemorySize=512;
        PlayerSettings.defaultInterfaceOrientation=UIOrientation.Portrait;
        AssetDatabase.SaveAssets();
        var report=BuildPipeline.BuildPlayer(new BuildPlayerOptions {
            scenes=new[]{ScenePath}, target=BuildTarget.WebGL,
            locationPathName="Build/Ituri", options=BuildOptions.None });
        Debug.Log("Kapi Run Web export: "+report.summary.result);
        if(report.summary.result!=BuildResult.Succeeded) throw new System.Exception("Ituri export failed");
    }
}
