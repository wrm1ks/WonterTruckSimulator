#if UNITY_EDITOR
using UnityEditor;

public static class GenerateAndBuild
{
    public static void Run()
    {
        PrototypeSceneBuilder.CreateScene();
        AssetDatabase.Refresh();
        AndroidBuild.Build();
    }
}
#endif
