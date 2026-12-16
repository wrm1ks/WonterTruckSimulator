#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;
using WinterTruck;

public static class PrototypeSceneBuilder
{
    [MenuItem("Winter Truck/Create Winter Prototype Scene")]
    public static void CreateScene()
    {
        Scene scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

        Material snow = MakeMaterial("Snow", new Color(0.82f, 0.9f, 0.96f));
        Material road = MakeMaterial("Packed Snow Road", new Color(0.28f, 0.34f, 0.39f));
        Material pine = MakeMaterial("Pine", new Color(0.07f, 0.2f, 0.13f));
        Material truckPaint = MakeMaterial("Truck Blue", new Color(0.12f, 0.28f, 0.58f));
        Material dark = MakeMaterial("Rubber and Details", new Color(0.07f, 0.08f, 0.09f));
        Material basePaint = MakeMaterial("Base Building", new Color(0.55f, 0.58f, 0.62f));

        GameObject ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
        ground.name = "Snow Ground";
        ground.transform.localScale = new Vector3(20f, 1f, 20f);
        ground.GetComponent<Renderer>().sharedMaterial = snow;

        CreateBlock("Winter Road", new Vector3(0f, 0.03f, 0f), new Vector3(9f, 0.12f, 400f), road);

        for (int i = 0; i < 80; i++)
        {
            float z = -190f + i * 4.8f;
            CreateTreeLine(-8f, z, pine);
            CreateTreeLine(8f, z + 2.1f, pine);
        }

        CreateBlock("Main Base", new Vector3(-15f, 1.5f, -12f), new Vector3(12f, 3f, 10f), basePaint);
        CreateBlock("Delivery Depot", new Vector3(0f, 1.5f, 155f), new Vector3(14f, 3f, 12f), basePaint);

        GameObject truck = new GameObject("Prototype Truck");
        truck.transform.position = new Vector3(0f, 1.2f, -25f);
        truck.AddComponent<Rigidbody>();
        truck.AddComponent<TruckMarker>();
        truck.AddComponent<TruckFuelSystem>();
        truck.AddComponent<TruckPrototypeController>();

        GameObject chassis = CreateBlock("Truck Chassis", Vector3.zero, new Vector3(2.5f, 0.65f, 5.2f), dark);
        chassis.transform.SetParent(truck.transform, false);
        chassis.transform.localPosition = new Vector3(0f, 0.65f, 0f);

        GameObject cab = CreateBlock("Cab", Vector3.zero, new Vector3(2.35f, 2.1f, 1.8f), truckPaint);
        cab.transform.SetParent(truck.transform, false);
        cab.transform.localPosition = new Vector3(0f, 1.9f, 1.45f);

        for (int side = -1; side <= 1; side += 2)
        {
            for (int axle = -1; axle <= 1; axle++)
            {
                GameObject wheel = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
                wheel.name = "Placeholder Wheel";
                wheel.transform.SetParent(truck.transform, false);
                wheel.transform.localPosition = new Vector3(side * 1.35f, 0.55f, axle * 1.7f);
                wheel.transform.localRotation = Quaternion.Euler(0f, 0f, 90f);
                wheel.transform.localScale = new Vector3(0.75f, 0.28f, 0.75f);
                wheel.GetComponent<Renderer>().sharedMaterial = dark;
            }
        }

        GameObject delivery = new GameObject("Delivery Point - Forest Depot");
        delivery.transform.position = new Vector3(0f, 1f, 155f);
        BoxCollider trigger = delivery.AddComponent<BoxCollider>();
        trigger.isTrigger = true;
        trigger.size = new Vector3(18f, 5f, 18f);
        delivery.AddComponent<DeliveryPoint>();

        GameObject session = new GameObject("Game Session");
        session.AddComponent<GameSession>();

        GameObject cameraObject = new GameObject("Main Camera");
        Camera camera = cameraObject.AddComponent<Camera>();
        camera.tag = "MainCamera";
        camera.fieldOfView = 65f;
        TruckCameraFollow follow = cameraObject.AddComponent<TruckCameraFollow>();
        follow.SetTarget(truck.transform);
        cameraObject.transform.position = truck.transform.position + new Vector3(0f, 5f, -9f);

        GameObject lightObject = new GameObject("Winter Sun");
        Light sun = lightObject.AddComponent<Light>();
        sun.type = LightType.Directional;
        sun.intensity = 1.1f;
        lightObject.transform.rotation = Quaternion.Euler(35f, -30f, 0f);

        RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Flat;
        RenderSettings.ambientLight = new Color(0.55f, 0.62f, 0.72f);
        RenderSettings.fog = true;
        RenderSettings.fogColor = new Color(0.72f, 0.81f, 0.9f);
        RenderSettings.fogMode = FogMode.Exponential;
        RenderSettings.fogDensity = 0.0025f;

        EditorSceneManager.SaveScene(scene, "Assets/Scenes/WinterPrototype.unity");
        AssetDatabase.SaveAssets();
        Debug.Log("Winter prototype scene created at Assets/Scenes/WinterPrototype.unity");
    }

    private static void CreateTreeLine(float x, float z, Material material)
    {
        float jitter = Mathf.Sin(z * 0.37f) * 2.2f;
        GameObject trunk = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        trunk.name = "Pine Trunk";
        trunk.transform.position = new Vector3(x + jitter, 1.2f, z);
        trunk.transform.localScale = new Vector3(0.35f, 1.2f, 0.35f);
        trunk.GetComponent<Renderer>().sharedMaterial = material;

        GameObject crown = GameObject.CreatePrimitive(PrimitiveType.Sphere);
        crown.name = "Pine Crown";
        crown.transform.position = new Vector3(x + jitter, 3.2f, z);
        crown.transform.localScale = new Vector3(2.5f, 4.5f, 2.5f);
        crown.GetComponent<Renderer>().sharedMaterial = material;
    }

    private static GameObject CreateBlock(string name, Vector3 position, Vector3 scale, Material material)
    {
        GameObject block = GameObject.CreatePrimitive(PrimitiveType.Cube);
        block.name = name;
        block.transform.position = position;
        block.transform.localScale = scale;
        block.GetComponent<Renderer>().sharedMaterial = material;
        return block;
    }

    private static Material MakeMaterial(string name, Color color)
    {
        Shader shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null)
            shader = Shader.Find("Standard");

        Material material = new Material(shader);
        material.name = name;
        material.color = color;
        return material;
    }
}
#endif
