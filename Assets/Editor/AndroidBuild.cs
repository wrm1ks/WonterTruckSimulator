#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;

public static class AndroidBuild
{
    public static void Build()
    {
        const string output = "Build/Android/WinterTruckSimulator.apk";
        Directory.CreateDirectory(Path.GetDirectoryName(output));

        string[] scenes = { "Assets/Scenes/WinterPrototype.unity" };
        BuildPlayerOptions options = new BuildPlayerOptions
        {
            scenes = scenes,
            locationPathName = output,
            target = BuildTarget.Android,
            options = BuildOptions.None
        };

        EditorUserBuildSettings.buildAppBundle = false;
        EditorUserBuildSettings.androidBuildSystem = AndroidBuildSystem.Gradle;

        BuildReport report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
        {
            Debug.LogError($"Android build failed: {report.summary.result}");
            throw new System.Exception("Android APK build failed.");
        }

        Debug.Log($"Android APK created: {output}");
    }
}
#endif
